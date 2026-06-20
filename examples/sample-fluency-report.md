> **Synthetic example — not a real recording.** This is the per-file report
> `analyze-fluency.sh` writes to `recordings/fluency/<name>.md`. Numbers here are
> illustrative. Labels are emitted in the tool's working language (German/Chinese).

---

# 流利度分析 · 2026-06-20-cold-topic

- 录音时长: 62.4s ｜ 有效说话窗口: 58.1s ｜ 开口延迟: 3.1s ｜ 词数: 84
- 阈值: noise=-30dB d=0.3s

| 指标 | 值 | 流利二语者参考 |
| --- | --- | --- |
| 发声占比 (phonation, 分母=有效窗口) | 54% | 60–75% |
| 平均连续词数 (MLR) | 2.6 词 | 4–7 |
| 停顿数 (>0.3s) | 17（犹豫 11 / 卡顿 6） | — |
| 最长停顿 | 2.4s @ 38.7s | — |
| 开口延迟 (onset) | 3.1s | — |
| 含停顿语速 (speech rate, 分母=有效窗口) | 87 wpm | 100–130（德语） |
| 去停顿语速 (articulation) | 142 wpm | 130–170（德语） |

**韵律（F0 语调）**

| 指标 | 值 | 读法 |
| --- | --- | --- |
| F0 中位 | 196 Hz | 基准音高 |
| F0 跨度 (p95−p5) | 5.8 半音 | **窄=单调/压平**；对标母语同句比差值 |
| F0 std | 1.9 半音 | 同向佐证音高起伏 |
| ⚠ 句末方向 | →平 | 整段尾 300ms，多句时噪声大，仅参考 |
| ⚠ 音节 PVI proxy | 48.3 | 间隔级，被停顿污染，未对齐前别信 |

> 犹豫=0.3–1s；卡顿=>1s。发声占比/语速以「开口→收声」窗口为分母（已剔除录音首尾空白）。
> F0 跨度/std 是干净的「单调」信号；句末方向/PVI 标 ⚠ 仍是噪声。
> 德语 wpm 天然比英语低——绝对值参考性弱，重点看**自身多条录音趋势**（熟话题 vs 冷话题）。
> 去停顿语速接近正常、含停顿语速低 → 瓶颈在调取不在发声（procedural 没通的声学证据）。

---

### How a coach reads this

Articulation rate (142 wpm) is in the normal band, but speech rate (87 wpm) and
MLR (2.6 words) are low, and phonation is only 54%. The mechanics are fine — the
speaker can *say* German at speed — but they keep stopping to retrieve. That's the
**retrieval bottleneck**, not an articulation problem: the acoustic signature of
"knows it, can't produce it live." The narrow F0 span (5.8 st) is a secondary
"monotone-under-load" signal. Next step: compare against a *familiar* topic — if
that one jumps to MLR ~5, the gap is load-dependent and the drill target is
chunk automaticity under pressure, not vocabulary.
