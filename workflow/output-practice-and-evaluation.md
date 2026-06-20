# Output-Practice Protocol & Evaluation Design

The coaching half of the harness. The acoustic engine measures *delivery*; this measures *production quality* and turns each practice session into reviewable signal. Written for German but the design is language-agnostic.

---

## 1. The problem it targets: declarative vs. procedural

CEFR (and most self-assessment) describes the level you can **reliably produce** — the procedural level. But a learner with heavy input and light output has a second, higher level: what they **recognize and know the rule for** — the declarative level.

Every attempt therefore gets **two scores**:

| Field | Meaning | How it's estimated |
|---|---|---|
| `procedural` | What was actually retrieved, live, under time pressure | Scored from the first-draft output |
| `declarative` | What the learner recognizes / knows the rule for | Estimated from notes + self-review |

**The gap between them is the number being optimized.** The goal is to push procedural up toward declarative — not to grow the note collection. An error counts very differently depending on which side it sits on: a rule the learner has never met is a knowledge gap; a rule they can recite but didn't apply is a *retrieval* gap, and that is the whole point.

## 2. Half-band CEFR rubric

Single CEFR bands (A2 / B1 / B2) are too coarse to show progress between sessions, so scoring uses half-bands:

```
A2 → A2+ → B1- → B1 → B1+ → B2- → B2 → B2+ → C1
```

`+` = top of the band, reaching into the next; `-` = just over the threshold. Each first draft is scored on four sub-criteria aligned with Goethe/telc dimensions, plus a composite:

| Sub-criterion | Aligned dimension | Checks |
|---|---|---|
| **AE** | Aufgabenerfüllung | Did the content actually answer the task? |
| **KK** | Kohärenz & Kohäsion | Do sentences join into a text (connectors, organization)? |
| **WS** | Wortschatz | Range + accuracy; does it fall back to L1/English under load? |
| **GR** | Grammatik | Range (clauses/tense/case) + accuracy |

For spoken work, `KK` is swapped for `FK` (Flüssigkeit & Kohärenz) and `AS` (Aussprache) is added for what's inferable from the recording — and read alongside the acoustic metrics.

## 3. The 6-phase output-practice loop

Each session runs a fixed protocol. The two hard invariants: **AI feedback never hands over a finished answer**, and **the learner, not the AI, writes the final revision** — because the learning is in the synthesis (the *generation effect*). A lighter 3-phase variant exists for short sessions.

| Phase | What happens | Key rule |
|---|---|---|
| **0 — Task** | Pick the topic; optionally carry "activation items" from last session's outlook. | Cross-session bridge = the carried items. |
| **1 — V1 + Self-Review + Initial Feedback** | Learner writes a timed first draft, marking `[stuck]` spots and *keeping* slips. AI returns quantified level + directional hints + located errors — **no fixes yet**. | Three feedback layers, none gives the answer. |
| **2 — V2** | Learner rewrites under time, still without looking anything up, reasoning from the hints. | No scrolling back to earlier chat. |
| **3 — Second Feedback + hand-typed V3 + Q&A** | AI gives **atomic** per-error corrections (fragment → fix + why + taxonomy tag), never an integrated paragraph. Learner **hand-types** V3 (no copy-paste). | Generation effect lives in the synthesis layer. |
| **4 — Final Feedback** | Post-V3 summary that incorporates insights surfaced during Q&A: level trajectory `V1 → V2 → V3`, pattern-fix status, strategic notes. | Written only after V3 + Q&A are done. |
| **5 — Review candidates + 3-layer summary** | Candidates to add back to the knowledge base, sorted by an epistemic split: *known-knowns / surfaced known-unknowns / blind spots*. Learner writes their own takeaway, pattern table, and updates. | At most 3 cards promoted to the to-do list per session. |
| **6 — Outlook** | AI proposes next-session focus + activation items + relapse-risk warnings; learner finalizes what to carry forward. | Feeds Phase 0 of the next session. |

Each phase emits a file with a typed schema (`type` / `phase` / a per-session id), and one session id strings all related files together so the whole history is queryable.

## 4. Why feedback withholds the answer

Three feedback layers — overall assessment, directional hints, located errors — and **none** of them gives the finished text. Reasons:

- A model answer replaces the retrieval the learner needs to do themselves.
- Corrections stay **atomic** (one error at a time); handing over a rewritten paragraph does the *synthesis* for them, which is exactly the muscle being trained.
- The learner hand-types the revision so it passes through production, not the clipboard.

## 5. Error taxonomy

Every located error is tagged with a stable two-level taxonomy (see [`error-taxonomy.md`](error-taxonomy.md)). The point isn't classification for its own sake — it's that tags **aggregate**: a query over past sessions answers "which mistake do I keep making?", and that decides what the next session drills. Anything recurring (≥3×) graduates into a named pattern note.
