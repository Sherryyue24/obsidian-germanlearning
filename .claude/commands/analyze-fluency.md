---
description: Spoken-fluency analysis (acoustic pauses + speech rate) — runs scripts/analyze-fluency.sh (ffmpeg silencedetect for pauses; word count reused from an existing transcript or whisper --language de)
allowed-tools: Bash(bash scripts/analyze-fluency.sh:*)
---

Analyze the **fluency** of a spoken recording (this is acoustics, not transcription). Argument `$ARGUMENTS` may be empty, a single audio file, or a directory; it supports `--noise XdB` / `--min S` / `--words N` / `--no-speed` / `--no-prosody`.

- Default scans `recordings/`; you can also point it at a file or directory.
- What it measures: phonation ratio (denominator = the first-word→last-word window, so leading/trailing silence is excluded), mean length of run (MLR), pause count + grading (hesitation 0.3–1s / stall >1s), longest pause, onset delay, speech rate (with pauses), articulation rate (without pauses), and F0 intonation span (from `prosody.py`).
- Speech rate needs a word count → it prefers `recordings/transcripts/<name>.txt` (reuse an existing transcript); otherwise it calls whisper `--language de`. The first run on an un-transcribed file triggers whisper and can be slow — for many/long files run it in the background.

**Run**: `bash scripts/analyze-fluency.sh $ARGUMENTS`. It prints a comparison table and writes `recordings/fluency/<name>.md` per file. Relay the script output verbatim.

**After running, interpret like a coach — don't just paste numbers:**

1. **First decide whether accuracy and fluency have diverged.** A transcript that reads fine is not the same as fluent speech. A low phonation ratio plus a stop every 1–2 words means the *procedural* layer isn't automatic yet — even when the sentence is grammatically correct.
2. **Articulation rate (AR) near-normal but speech rate (SR) low → the bottleneck is retrieval, not articulation.** The speaker is searching for chunks *between* words. This is the acoustic signature of "knows the rule, can't produce it under time pressure" (declarative ≥ procedural).
3. **Primed / familiar topics give false positives** (inflated fluency). Look at cold topics under real load, and compare several recordings side by side rather than one. German wpm runs low (long compounds) — track the speaker's own trend, not absolute numbers.
4. **Onset delay** (time from hitting record to the first word) is separate from mid-utterance pausing — it reflects planning/startup cost.
5. **Don't conclude from a single recording.** Confirm a stable pattern across several similar takes before acting on it. Whisper transcription erases stalls and restarts (so the text looks fluent) — this tool restores that acoustic dimension, so read the acoustic metrics *together with* the transcript.
