#!/bin/bash
# 口语流利度分析（声学层 + 借转写算语速）— German speaking practice。
# 用 ffmpeg silencedetect 从波形抽停顿，算流利度指标；词数优先复用已有转录，没有再调 whisper（--language de）。
#
# 发声占比 / 含停顿语速以「开口→收声」有效窗口为分母（剔除录音首尾的非说话空白）；
# 「开口延迟 onset」（点录音→开第一句）单独报，作为 procedural 启动信号。
#
# 用法:
#   bash scripts/analyze-fluency.sh                       # 扫 recordings/ 下的录音
#   bash scripts/analyze-fluency.sh <文件|目录> [更多...]  # 分析指定文件/目录
#   --noise XdB   静音判定阈值（默认 -30dB，越接近 0 越严）
#   --min S       最短停顿秒数（默认 0.3）
#   --words N     手动指定词数（跳过 whisper；只在传单个文件时有意义）
#   --no-speed    不算语速（跳过 whisper，只出声学指标）
#   --no-prosody  不算韵律（跳过 prosody.py 的 F0 分析）
#
# 韵律层（F0 语调）来自 prosody.py，跑在独立 venv（默认 ~/.venvs/fluency）。
#   只把干净信号 F0 跨度/std 进主表；PVI/句末调仍是噪声，留 prosody.py 单跑观察，不进表。
#
# 产出:
#   终端：本批文件的对比表
#   文件：<音频目录>/fluency/<名>.md（每文件一份详表，可贴进 OutputPractice 笔记）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DEFAULT_SCAN="${RECORDINGS_DIR:-$REPO_DIR/recordings}"
WHISPER_MODEL="${WHISPER_MODEL:-turbo}"

NOISE="-30dB"; MIND="0.3"; WORDS_OVERRIDE=""; NO_SPEED=0; NO_PROSODY=0
declare -a TARGETS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --noise) shift; NOISE="$1" ;;
    --min) shift; MIND="$1" ;;
    --words) shift; WORDS_OVERRIDE="$1" ;;
    --no-speed) NO_SPEED=1 ;;
    --no-prosody) NO_PROSODY=1 ;;
    *) TARGETS+=("$1") ;;
  esac
  shift
done

fail(){ echo "✗ $1" >&2; exit 1; }
command -v ffmpeg  >/dev/null || fail "找不到 ffmpeg (brew install ffmpeg)"
command -v ffprobe >/dev/null || fail "找不到 ffprobe (brew install ffmpeg)"

# --- 收集文件 ---
[ ${#TARGETS[@]} -gt 0 ] || TARGETS=("$DEFAULT_SCAN")
declare -a FILES=()
for t in "${TARGETS[@]}"; do
  if [ -f "$t" ]; then FILES+=("$t")
  elif [ -d "$t" ]; then
    shopt -s nullglob nocaseglob
    for f in "$t"/*.wav "$t"/*.mp3 "$t"/*.m4a; do FILES+=("$f"); done
    shopt -u nullglob nocaseglob
  else echo "⚠ 跳过不存在的路径: $t" >&2; fi
done
[ ${#FILES[@]} -gt 0 ] || fail "没找到音频文件 (wav/mp3/m4a)"

# whisper 可用性（算语速用，德语转录）
WHISPER="$(command -v whisper || echo /opt/homebrew/bin/whisper)"
WHISPER_OK=0
if [ $NO_SPEED -eq 0 ] && [ -z "$WORDS_OVERRIDE" ]; then
  [ -x "$WHISPER" ] && WHISPER_OK=1
fi

# 韵律可用性（F0）：独立 venv 的 python + prosody.py
PROSODY_VENV="${PROSODY_VENV:-$HOME/.venvs/fluency}"
PROSODY_PY="$SCRIPT_DIR/prosody.py"
PROSODY="$PROSODY_VENV/bin/python"
PROSODY_OK=0
if [ $NO_PROSODY -eq 0 ] && [ -x "$PROSODY" ] && [ -f "$PROSODY_PY" ]; then
  "$PROSODY" -c "import parselmouth" >/dev/null 2>&1 && PROSODY_OK=1
fi
[ $NO_PROSODY -eq 0 ] && [ $PROSODY_OK -eq 0 ] && \
  echo "⚠ 跳过韵律层（找不到 $PROSODY 或 parselmouth 未装；见 prosody.py 头注）" >&2

# 从 prosody.py 的 JSON 取一个数值字段，null/缺失 → 空
pros_get(){ printf '%s' "$1" | grep -oE "\"$2\": *(-?[0-9.]+|null)" | grep -oE '(-?[0-9.]+|null)$' | grep -v null || true; }

# 拿词数：--words > 已有转写 > 调 whisper 现转(de) > 空(N/A)
get_words(){
  local audio="$1" dir base txt
  dir="$(dirname "$audio")"; base="$(basename "$audio")"; base="${base%.*}"
  txt="$dir/transcripts/$base.txt"
  [ -n "$WORDS_OVERRIDE" ] && { echo "$WORDS_OVERRIDE"; return; }
  [ $NO_SPEED -eq 1 ] && { echo ""; return; }
  [ -f "$txt" ] && { wc -w < "$txt" | tr -d ' '; return; }
  if [ $WHISPER_OK -eq 1 ]; then
    set +e
    "$WHISPER" "$audio" --model "$WHISPER_MODEL" --language de \
      --output_format txt --output_dir "$dir/transcripts" --verbose False >/dev/null 2>&1
    set -e
    [ -f "$txt" ] && { wc -w < "$txt" | tr -d ' '; return; }
  fi
  echo ""
}

# 表头
printf "\n%-22s %6s %6s %6s %7s %6s %7s %12s %6s %6s %7s %6s\n" \
  "file" "dur" "onset" "words" "phon%" "MLR" "pauses" "longest" "SR" "AR" "F0span" "F0std"
printf '%.0s-' {1..114}; echo

for audio in "${FILES[@]}"; do
  [ -f "$audio" ] || continue
  base="$(basename "$audio")"; base="${base%.*}"
  dir="$(dirname "$audio")"
  total="$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$audio")"
  sil="$(ffmpeg -hide_banner -i "$audio" -af "silencedetect=noise=${NOISE}:d=${MIND}" -f null - 2>&1 | grep silence_ || true)"

  # --- 声学指标（awk）---
  # 发声占比分母用「有效窗口」= 总时长 - 开口前静音(onset) - 收尾静音(trailing)；停顿统计已排除首尾。
  read -r t_total t_window t_phon t_ratio t_pc t_hes t_stk t_maxd t_maxs t_onset < <(printf '%s\n' "$sil" | awk -v total="$total" '
    /silence_start:/ { starts[++n]=$NF }
    /silence_end:/   { for(i=1;i<=NF;i++){ if($i=="silence_end:")e=$(i+1); if($i=="silence_duration:")d=$(i+1) } ends[n]=e; durs[n]=d }
    END{
      allsum=0; for(i=1;i<=n;i++) allsum+=durs[i];
      lo=1; hi=n; onset=0; trailing=0;
      if(n>=1 && starts[1]<0.05)      { lo=2; onset=durs[1] }        # 开口前静音
      if(n>=1 && ends[n]>=total-0.05) { hi=n-1; trailing=durs[n] }   # 收尾静音
      pc=0;hes=0;stk=0;maxd=0;maxs=0;
      for(i=lo;i<=hi;i++){ pc++; if(durs[i]>=1.0)stk++; else hes++; if(durs[i]>maxd){maxd=durs[i];maxs=starts[i]} }
      phon=total-allsum;
      window=total-onset-trailing;
      ratio=(window>0)?phon/window*100:0;
      printf "%.3f %.3f %.3f %.1f %d %d %d %.2f %.2f %.3f\n", total, window, phon, ratio, pc, hes, stk, maxd, maxs, onset;
    }')

  # --- 语速（借词数；含停顿语速分母也用有效窗口）---
  words="$(get_words "$audio")"
  if [ -n "$words" ] && [[ "$words" =~ ^[0-9]+$ ]] && [ "$words" -gt 0 ]; then
    read -r sr ar mlr < <(awk -v w="$words" -v win="$t_window" -v p="$t_phon" -v pc="$t_pc" 'BEGIN{
      sr=(win>0)?w/win*60:0; ar=(p>0)?w/p*60:0; mlr=w/(pc+1);
      printf "%.0f %.0f %.1f\n", sr, ar, mlr }')
    words_disp="$words"
  else
    sr="-"; ar="-"; mlr="-"; words_disp="-"
  fi

  # --- 韵律（F0；干净信号进表，其余留 prosody.py 观察）---
  f0med="-"; f0span="-"; f0std="-"; f0fdir="-"; f0pvi="-"
  if [ $PROSODY_OK -eq 1 ]; then
    pj="$("$PROSODY" "$PROSODY_PY" "$audio" 2>/dev/null || true)"
    v="$(pros_get "$pj" f0_median_hz)"; [ -n "$v" ] && f0med="$v"
    v="$(pros_get "$pj" f0_span_st)";  [ -n "$v" ] && f0span="$v"
    v="$(pros_get "$pj" f0_std_st)";   [ -n "$v" ] && f0std="$v"
    f0fdir="$(printf '%s' "$pj" | grep -oE '"final_dir": *"[^"]*"' | sed -E 's/.*"final_dir": *"([^"]*)"/\1/')"; [ -z "$f0fdir" ] && f0fdir="-"
    v="$(pros_get "$pj" npvi_proxy)";  [ -n "$v" ] && f0pvi="$v"
  fi

  printf "%-22s %5.1fs %5.1fs %6s %5s%% %6s %7s %9.1fs@%-2.0f %6s %6s %7s %6s\n" \
    "$base" "$t_total" "$t_onset" "$words_disp" "$t_ratio" "$mlr" "$t_pc" "$t_maxd" "$t_maxs" "$sr" "$ar" "$f0span" "$f0std"

  # --- 写 md ---
  mkdir -p "$dir/fluency"
  md="$dir/fluency/$base.md"
  {
    echo "# 流利度分析 · $base"
    echo
    echo "- 录音时长: ${t_total}s ｜ 有效说话窗口: ${t_window}s ｜ 开口延迟: ${t_onset}s ｜ 词数: ${words_disp}"
    echo "- 阈值: noise=${NOISE} d=${MIND}s"
    echo
    echo "| 指标 | 值 | 流利二语者参考 |"
    echo "| --- | --- | --- |"
    echo "| 发声占比 (phonation, 分母=有效窗口) | ${t_ratio}% | 60–75% |"
    echo "| 平均连续词数 (MLR) | ${mlr} 词 | 4–7 |"
    echo "| 停顿数 (>${MIND}s) | ${t_pc}（犹豫 ${t_hes} / 卡顿 ${t_stk}） | — |"
    echo "| 最长停顿 | ${t_maxd}s @ ${t_maxs}s | — |"
    echo "| 开口延迟 (onset) | ${t_onset}s | — |"
    echo "| 含停顿语速 (speech rate, 分母=有效窗口) | ${sr} wpm | 100–130（德语） |"
    echo "| 去停顿语速 (articulation) | ${ar} wpm | 130–170（德语） |"
    if [ $PROSODY_OK -eq 1 ]; then
    echo
    echo "**韵律（F0 语调）**"
    echo
    echo "| 指标 | 值 | 读法 |"
    echo "| --- | --- | --- |"
    echo "| F0 中位 | ${f0med} Hz | 基准音高 |"
    echo "| F0 跨度 (p95−p5) | ${f0span} 半音 | **窄=单调/压平**；对标母语同句比差值 |"
    echo "| F0 std | ${f0std} 半音 | 同向佐证音高起伏 |"
    echo "| ⚠ 句末方向 | ${f0fdir} | 整段尾 300ms，多句时噪声大，仅参考 |"
    echo "| ⚠ 音节 PVI proxy | ${f0pvi} | 间隔级，被停顿污染，未对齐前别信 |"
    fi
    echo
    echo "> 犹豫=0.3–1s；卡顿=>1s。发声占比/语速以「开口→收声」窗口为分母（已剔除录音首尾空白）。"
    [ $PROSODY_OK -eq 1 ] && echo "> F0 跨度/std 是干净的「单调」信号；句末方向/PVI 标 ⚠ 仍是噪声，真读法见 prosody.py 头注（对标母语同句）。"
    echo "> 德语 wpm 天然比英语低（复合词长、词数少）——绝对值参考性弱，重点看**自身多条录音趋势**（熟话题 vs 冷话题）。"
    echo "> 去停顿语速接近正常、含停顿语速低 → 瓶颈在调取不在发声（procedural 没通的声学证据）。"
  } > "$md"
  echo "  ↳ $md" >&2
done
echo
echo "图例: onset=开口延迟  phon%=发声占比(分母=开口→收声)  MLR=平均连续词数  SR=含停顿语速  AR=去停顿语速(wpm)  longest=最长停顿@秒  F0span=音高跨度(半音,窄=单调)  F0std=音高起伏(半音)" >&2
