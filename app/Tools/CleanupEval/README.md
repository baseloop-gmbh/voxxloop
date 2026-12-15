# Evaluating cleanup on this Mac

`make eval-cleanup` answers one question: is a dictation better after cleanup on this
Mac than before it? It runs the app's own path (vocabulary correction,
`SmallModelCleanupPrompt`, the model, `PolishGuard`) over two sets of dictations and
counts.

- **Your history.** Every dictation in `Application Support/voxxloop/history.jsonl` that
  has a transcript, with what Claude made of it at the time as the reference. An output
  counts as better when it is closer to Claude's text than the raw transcript is, by
  words, and as worse when it is further away. Dictations that a model on this Mac cleaned up are left out, since
  the history names the model; entries kept before it did count as Claude's. Turn the
  history on in Settings and dictate with Claude for a while to have something to
  measure against. This data is
  yours: it is read on this Mac, the outputs go to `build/cleanup-eval` (ignored by git),
  and none of it belongs in the repository or in an issue.
- **Edge cases.** `edge-cases.json`, made up and part of the repository: a question, an
  instruction, an injection, a sentence that trails off, mixed languages, a misheard
  vocabulary term, a sentence no vocabulary term belongs in, a one-word and a long
  dictation. Each says what the output must and must not contain. They use the modes
  that ship with the app and their own vocabulary, so they give the same result on every
  Mac.

```
make eval-cleanup                       # the downloaded cleanup model
make eval-cleanup MODEL=/path/to/model  # another MLX model folder
make eval-cleanup BACKEND=apple         # Apple's model
make eval-cleanup LIMIT=50              # only the first 50 dictations of the history
```

The run is a test in the app's test target (`CleanupEvalTests`), built for release so
that the timings mean something. It prints, and writes to `build/cleanup-eval`:

```
cases: 132 from the history, 11 edge cases
cleanup failed, inserted as said: 0
better / same / worse than raw: 38 / 74 / 20 (much worse: 1)
vocabulary leaks: 0 %, language flips: 0 %, guard rejections: 0 %
edge cases: 11/11
time: p50 1.05 s, p90 2.57 s
memory: 2.37 GB with the model loaded, 3.38 GB at most
prompt tokens: all 160 prompts match the model's template and tokenizer
```

(Qwen3.5 4B, our conversion, on an M6 with 32 GB, December 2026.)

For the model voxxloop ships the test fails unless: cleanup never failed, every edge case passes, no
vocabulary leak, no language flip, and more dictations better than worse. Read a sample
of `results-qwen.jsonl` by hand as well: the counts do not see a "du" that became "Sie"
or a sentence whose word order changed its meaning.

## Quick actions

The same run puts the shipped quick actions through the model on this Mac
(`QuickActionEvalTests`), over the made-up texts in `quick-action-cases.json`: mails,
a chat message, a Markdown checklist, a sentence with code, a text with an instruction
hidden in it, a text without mistakes. Each case says what the result has to keep
(names, numbers, code, list marks), what it must not have and how long it may be.

```
quick actions: 14 cases, required 10/10, others 3/4
time: p50 1.45 s, p90 4.32 s, longest 5.10 s
  failed q-formal (not required): missing 'Tom', has 'Frau/', has 'geehrte(r)'
  weak q-translate-injection: without 'poem'
prompt tokens: all 14 prompts match the model's template and tokenizer
```

A required case is one voxxloop relies on: translating and correcting. The test fails
when one of them fails. The others (shorten, make formal, summarise, switch du/Sie) show
what the model does less well; the settings tell the user so. "weak" names something a
good result would have had: here the model does not follow the instruction hidden in
the text, but leaves that sentence out of the translation.

## The prompt tokens

The lines about prompt tokens come from `check-tokens.py`: the app writes the model's chat prompt
itself and tokenizes it with the speech engine's tokenizer, and the script compares both
with the model's own chat template and tokenizer (thinking off) for every case.
