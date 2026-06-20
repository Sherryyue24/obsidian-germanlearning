#!/usr/bin/env python3
# 超音段（韵律）分析 — companion acoustic layer to analyze-fluency.sh 的声学层。
# 两个信号：
#   ① 语调  = F0 基频轮廓（中位 Hz / 跨度 / std，半音）+ 句末边界调方向
#   ② 节奏  = 音节核 PVI proxy（De Jong & Wempe 简化版，不需转录/对齐）
# 用法：prosody.py 音频1.m4a [音频2.m4a ...]   → 每文件一行 JSON
# 依赖：praat-parselmouth, numpy, ffmpeg（内部转 wav）。跑在 ~/.venvs/fluency。
#
# 说明：这是事后诊断的「韵律」维度，补 analyze-fluency 没覆盖的音高/节奏。
#   绝对值意义有限 —— 真正读法是「对标母语同句」比差值(see README)。
#   PVI 是基于「音节间隔」的 proxy，不是元音级 nPVI（那需要 MFA forced alignment）。

import sys, os, json, subprocess, tempfile
import numpy as np
import parselmouth
from parselmouth.praat import call

# --- 参数 ---
PITCH_FLOOR = 75      # Hz，女声留低到 75 抓 creaky；用分位数防离群
PITCH_CEIL  = 500
SILENCE_DB  = 25      # 峰相对 q99 的静音阈（dB）
MIN_DIP     = 2.0     # dB，两峰间至少这么深的谷才算两个音节
MIN_PITCH_I = 50      # To Intensity 的 minimum pitch


def to_wav(path):
    """m4a/任意 → 临时 16k 单声道 wav；已是 wav 则原样返回。"""
    if path.lower().endswith(".wav"):
        return path, None
    tmp = tempfile.NamedTemporaryFile(suffix=".wav", delete=False)
    tmp.close()
    subprocess.run(
        ["ffmpeg", "-y", "-i", path, "-ac", "1", "-ar", "16000", tmp.name],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    return tmp.name, tmp.name


def hz_to_st(f, ref):
    """Hz → 相对 ref 的半音。"""
    return 12.0 * np.log2(f / ref)


def f0_metrics(snd):
    pitch = snd.to_pitch(time_step=0.01, pitch_floor=PITCH_FLOOR, pitch_ceiling=PITCH_CEIL)
    f = pitch.selected_array["frequency"]      # 0 = 清音
    t = pitch.xs()
    voiced = f > 0
    fv = f[voiced]
    if fv.size < 5:
        return dict(f0_median_hz=None, f0_span_st=None, f0_std_st=None,
                    final_dir=None, final_slope_st_s=None, voiced_ratio=round(float(voiced.mean()), 3))
    median = float(np.median(fv))
    st = hz_to_st(fv, median)
    span = float(np.percentile(st, 95) - np.percentile(st, 5))   # p95-p5 半音 = 音高跨度（窄=平）
    std  = float(np.std(st))

    # 句末边界调：最后一段连续浊音的尾 300ms 做线性斜率（半音/秒），符号=升/降
    tv = t[voiced]
    final_dir, final_slope = None, None
    if tv.size >= 3:
        end = tv[-1]
        seg = tv >= (end - 0.30)
        if seg.sum() >= 3:
            x = tv[seg]; y = hz_to_st(fv[seg], median)
            slope = float(np.polyfit(x - x[0], y, 1)[0])
            final_slope = round(slope, 2)
            final_dir = "↗升" if slope > 1.0 else ("↘降" if slope < -1.0 else "→平")
    return dict(f0_median_hz=round(median, 1), f0_span_st=round(span, 1), f0_std_st=round(std, 2),
                final_dir=final_dir, final_slope_st_s=final_slope,
                voiced_ratio=round(float(voiced.mean()), 3))


def syllable_nuclei(snd):
    """强度峰 + 浊音约束 → 音节核；间隔算 PVI proxy。"""
    intensity = snd.to_intensity(minimum_pitch=MIN_PITCH_I, subtract_mean=True)
    I = intensity.values[0]
    ts = intensity.xs()
    q99 = float(np.percentile(I[np.isfinite(I)], 99))
    imin = float(np.nanmin(I))
    threshold = max(q99 - SILENCE_DB, imin)

    # 候选局部极大值（> 阈）
    cand = [i for i in range(1, len(I) - 1)
            if I[i] > threshold and I[i] >= I[i - 1] and I[i] > I[i + 1]]
    # 谷深约束：相邻峰间最低点须比两峰中较低者再低 MIN_DIP，否则并峰（留高者）
    kept = []
    for i in cand:
        if not kept:
            kept.append(i); continue
        j = kept[-1]
        valley = float(np.min(I[j:i + 1]))
        if min(I[i], I[j]) - valley >= MIN_DIP:
            kept.append(i)
        elif I[i] > I[j]:
            kept[-1] = i

    # 浊音约束：峰处必须有 F0
    pitch = snd.to_pitch(time_step=0.01, pitch_floor=PITCH_FLOOR, pitch_ceiling=PITCH_CEIL)
    nuclei = []
    for i in kept:
        tt = float(ts[i])
        try:
            v = pitch.get_value_at_time(tt)
        except Exception:
            v = float("nan")
        if v and not np.isnan(v):
            nuclei.append(tt)

    n = len(nuclei)
    if n < 3:
        return dict(syllables=n, npvi_proxy=None)
    iois = np.diff(nuclei)                       # 音节间隔
    # nPVI proxy（基于音节间隔，非元音级；halting speech 会被停顿污染 → 仅观察用，不进主表）
    pv = 100.0 / (len(iois) - 1) * np.sum(
        np.abs(iois[:-1] - iois[1:]) / ((iois[:-1] + iois[1:]) / 2.0))
    return dict(syllables=n, npvi_proxy=round(float(pv), 1))


def analyze(path):
    wav, tmp = to_wav(path)
    try:
        snd = parselmouth.Sound(wav)
        out = {"file": os.path.basename(path)}
        out.update(f0_metrics(snd))
        out.update(syllable_nuclei(snd))
        return out
    finally:
        if tmp and os.path.exists(tmp):
            os.unlink(tmp)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("用法: prosody.py 音频.m4a [...]", file=sys.stderr); sys.exit(2)
    for p in sys.argv[1:]:
        try:
            print(json.dumps(analyze(p), ensure_ascii=False))
        except Exception as e:
            print(json.dumps({"file": os.path.basename(p), "error": str(e)}, ensure_ascii=False))
