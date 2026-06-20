# Error Taxonomy

A stable, two-level tag set for German production errors. Applied in practice feedback, note "gotcha" sections, and diary corrections. The goal isn't classification for its own sake — it's that tags **aggregate** (via dataview) into "which class of mistake recurs?", which then decides what the next session drills.

> Tags are written bare (no backticks) so they enter Obsidian's tag index. Examples below are textbook illustrations of each class.

## 1. Skeleton

### `#error/grammar/`

| Tag | Trigger (one line) | Example |
|---|---|---|
| `#error/grammar/case` | Wrong N/A/D/G on a noun/article/pronoun/adjective | "Ich helfe ~~den Mann~~ → dem Mann" |
| `#error/grammar/word-order` | Verb in the wrong position; no inversion after a fronted adverbial | "weil ich ~~bin müde~~ → müde bin" |
| `#error/grammar/tense` | Wrong haben/sein for Perfekt; Perfekt where pluperfect was needed | "Ich ~~habe~~ gestern aufgewacht → bin" |
| `#error/grammar/preposition` | Wrong case after a preposition; verb paired with the wrong preposition | "warten ~~für~~ → auf"; "mit + D used as A" |
| `#error/grammar/separable-verb` | Separable prefix not kicked to the clause end | "Ich ~~aufstehe um 7~~ → stehe um 7 auf" |
| `#error/grammar/agreement` | Third-person sg/pl conjugation error | "Er ~~haben~~ → hat" |
| `#error/grammar/article` | Wrong gender; def/indef/zero article misused | "~~der Mädchen~~ → das" |
| `#error/grammar/adjective-ending` | Strong/weak/mixed declension misused | "ein ~~großer~~ Haus → großes" |
| `#error/grammar/reflexive` | Missing `sich`, wrong case, wrong position | "Ich freue ~~mir~~ → mich auf" |

### `#error/collocation`
A fixed collocation/chunk misused or not retrieved (note: not a single wrong word — the *combination* is wrong). E.g. "eine Frage stellen" said as ~~eine Frage machen~~.

### `#error/word-choice`
Near-synonym confusion; wrong register (spoken/written/formal). E.g. ~~bekommen~~ vs ~~erhalten~~ used in the wrong setting.

### `#error/expression/`

| Tag | Trigger | Example |
|---|---|---|
| `#error/expression/L1-interference` | Calque of an L1 structure | mapping a literal "put X on Y" onto the wrong verb (stellen / legen by object) |
| `#error/expression/verbose` | German would use one word; you went around it in a clause | "die Person, die..." where a compound fits |
| `#error/expression/unnatural` | Grammatical but not how a native would say it | (fill in as encountered) |

### `#error/listening/`

| Tag | Trigger | Example |
|---|---|---|
| `#error/listening/missed` | Didn't catch a word/structure you should have | weak-form function words, endings |
| `#error/listening/misheard` | Heard it but as something else | ähnlich vs einfach |

### `#error/spelling`
Pure spelling (incl. capitalization, ß/ss). Kept **separate** from grammar: spelling is surface, grammar is system.

### `#error/time-pressure`
"Could get it right given time; collapses under the clock / when speaking." A **modifier** that can hang under any finer class — it's the explicit marker of a procedural (retrieval) failure rather than a knowledge gap.

## 2. Naming rules

- At most two levels: `#error/<class>/<subclass>`. No third level — anything finer goes into prose in the relevant note.
- Multi-tag: one error can carry several tags. "weil ich bin müde" is both `#error/grammar/word-order` and `#error/time-pressure` (if it happened while speaking).
- Anything recurring (≥3×) graduates into a permanent **pattern note**, back-linked from the tag.

## 3. Avoiding taxonomy drift

- Before adding a tag, ask: **does an existing tag really not fit?** If it can fit (even awkwardly), use it and mark "to watch"; only open a new class after it fails to fit 3+ times.
- Merge/delete: after a run of sessions, review the aggregation — classes hit only once or twice get merged upward.
- After editing this file, sweep existing output for old tags and decide whether to bulk-rename.
