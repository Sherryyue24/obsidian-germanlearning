# obsidian-germanlearning

A self-built, **Claude Code–driven harness** for deliberate German speaking/writing practice, run inside an Obsidian vault. It pairs an **acoustic fluency analysis engine** with a structured **output-practice protocol** and a **CEFR-based evaluation rubric** — so practice produces measurable, reviewable signal instead of vibes.

> This repo is the **reusable harness** (scripts, Claude Code commands, and the workflow/eval design). The vault content it operates on — personal notes, recordings, transcripts — is intentionally **not** included.

---

## Why

After ~1000 hours of mostly *input* (reading/listening), my speaking lagged far behind what I "knew." The core problem wasn't knowledge, it was a **declarative → procedural gap**: I could recognize the rule and read the word, but couldn't retrieve either under time pressure. A transcript can read perfectly while the delivery is full of stalls.

Standard tools don't see this, because **transcription erases the evidence** — whisper smooths over hesitations and restarts, so the text looks fluent. This harness was built to measure the thing that actually matters: *can you produce it, in real time, without searching?*

## What it does

Two layers, orchestrated as Claude Code commands so the analysis and the coaching loop live in one place:

1. **Acoustic fluency analysis** — turns a raw recording into objective metrics, with no transcription required for the core signal.
2. **Output-practice protocol + evaluation** — a multi-phase loop that scores each attempt on a half-band CEFR rubric, tracks a **declarative vs. procedural** double-track, tags errors with a stable taxonomy, and gives feedback designed to *preserve the generation effect* (no model answers handed over).

---

## Architecture

```
recording (.m4a)                       Obsidian vault (notes, study log)
      │                                          ▲
      ▼                                          │ writes structured feedback
┌─────────────────────┐   ┌────────────────────────────────────────┐
│ analyze-fluency.sh  │   │ Claude Code command + coach persona     │
│  • ffmpeg silence-  │   │  /analyze-fluency  → runs the script,   │
│    detect → pauses  │──▶│    then interprets like a coach         │
│  • whisper (de) for │   │  output-practice protocol (6 phases)    │
│    word count       │   │  evaluation rubric (CEFR half-bands)    │
│  • prosody.py → F0  │   │  error taxonomy (dataview-aggregatable) │
└─────────────────────┘   └────────────────────────────────────────┘
```

| Component | File | What it is |
|---|---|---|
| Acoustic engine (fluency) | [`scripts/analyze-fluency.sh`](scripts/analyze-fluency.sh) | Bash. ffmpeg `silencedetect` → pause structure; awk computes phonation ratio, MLR, pause grading, articulation vs. speech rate; reuses a transcript or calls whisper for word count. |
| Acoustic engine (prosody) | [`scripts/prosody.py`](scripts/prosody.py) | Python + Praat/parselmouth. F0 contour (median, semitone span, std), boundary-tone direction, and a syllable-nucleus PVI rhythm proxy. |
| Claude Code command | [`.claude/commands/analyze-fluency.md`](.claude/commands/analyze-fluency.md) | Wraps the script and tells the agent how to *read* the numbers (a coach, not a printout). |
| Practice protocol | [`workflow/output-practice-and-evaluation.md`](workflow/output-practice-and-evaluation.md) | The 6-phase output-practice loop + the CEFR half-band rubric + the declarative/procedural model. |
| Error taxonomy | [`workflow/error-taxonomy.md`](workflow/error-taxonomy.md) | A two-level, dataview-aggregatable error tag set, so "which mistake do I keep making?" becomes a query. |

---

## The acoustic metrics

`analyze-fluency.sh` reports, per recording:

- **Phonation ratio** — % of the speaking window that is actual voicing (denominator is the *first-word → last-word* window, so leading/trailing dead air doesn't flatter the score).
- **Mean length of run (MLR)** — average words between pauses. The single best proxy for "are chunks coming out whole or one word at a time?"
- **Pause structure** — count, graded into *hesitations* (0.3–1s) vs *stalls* (>1s), plus the longest pause and where it landed.
- **Onset delay** — time from the start of the recording to the first word (planning/startup cost, reported separately from mid-utterance pausing).
- **Speech rate vs. articulation rate** — wpm *with* vs. *without* pauses. When AR is fine but SR is low, the bottleneck is **retrieval, not articulation** — the acoustic fingerprint of the declarative/procedural gap.

`prosody.py` adds the intonation dimension (F0 span in semitones — a "monotone" signal — boundary-tone direction, and an nPVI rhythm proxy), with honest notes about which signals are clean and which are still noisy without forced alignment.

**Requirements:** `ffmpeg` (+ `ffprobe`), optionally [`openai-whisper`](https://github.com/openai/whisper) for word counts, and [`praat-parselmouth`](https://github.com/YannickJadoul/Parselmouth) (in its own venv) for the prosody layer.

```bash
# scan ./recordings, or pass a file/dir
bash scripts/analyze-fluency.sh
bash scripts/analyze-fluency.sh recordings/2026-06-20-cold-topic.m4a --noise -30dB --min 0.3
```

See [`examples/sample-fluency-report.md`](examples/sample-fluency-report.md) for a (synthetic) per-file report.

---

## The practice & evaluation design

The full design is in [`workflow/`](workflow/). In short:

- **Half-band CEFR scoring** (`A2 → A2+ → B1- → B1 → …`) across four sub-criteria aligned with Goethe/telc dimensions (task fulfilment, coherence, vocabulary, grammar) — fine enough to show micro-progress between sessions.
- **Declarative vs. procedural double-track.** Every attempt gets two scores — what you *can recognize* vs. what you *produced live* — and the gap between them is the number being optimized. The goal is to push procedural up toward declarative, not to grow the vault.
- **Generation-effect-preserving feedback.** Feedback gives quantified diagnosis, direction, and located errors — but **never the finished answer**. Corrections are atomic (per-error), and the learner hand-types the revised version, because the learning happens in the synthesis.
- **A stable error taxonomy** so repeated mistakes aggregate into patterns that decide *what the next session drills*.

---

## Privacy

This repo deliberately ships only the harness. The `.gitignore` excludes all `recordings/`, `transcripts/`, generated `fluency/` reports, and any `.obsidian/` state. No personal notes, audio, levels, or learning data are part of this project.

## Built with

Python (parselmouth/Praat, numpy), Bash (ffmpeg, awk), whisper, and Claude Code (commands + a coach persona) as the orchestration layer.
