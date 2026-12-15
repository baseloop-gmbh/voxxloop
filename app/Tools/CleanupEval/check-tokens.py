# /// script
# requires-python = ">=3.11"
# dependencies = ["mlx-lm==0.32.2"]
# ///
"""Checks the prompt the app builds for the cleanup model against the model's own files.

voxxloop writes the model's chat prompt itself (QwenChatPrompt) and tokenizes it with the
speech engine's tokenizer. Both have to give exactly what the model's chat template and
tokenizer give with thinking switched off, or the model sees a prompt it was not
evaluated with. `make eval-cleanup` writes the app's tokens and runs this.

    uv run Tools/CleanupEval/check-tokens.py build/cleanup-eval/prompts-qwen.jsonl
"""

import json
import sys

# The version that converted the model brings a transformers that knows its tokenizer.
from transformers import AutoTokenizer


def main() -> int:
    with open(sys.argv[1], encoding="utf-8") as file:
        lines = [json.loads(line) for line in file if line.strip()]
    tokenizer = AutoTokenizer.from_pretrained(lines[0]["model"])

    different = []
    for line in lines[1:]:
        messages = [
            {"role": "system", "content": line["system"]},
            {"role": "user", "content": line["user"]},
        ]
        expected = tokenizer.apply_chat_template(
            messages, add_generation_prompt=True, enable_thinking=False, tokenize=True
        )
        if hasattr(expected, "input_ids"):
            expected = expected.input_ids
        if list(expected) != line["tokens"]:
            different.append(line["id"])

    total = len(lines) - 1
    if different:
        # Ids only: the prompts hold dictated text.
        print(f"prompt tokens: {len(different)} of {total} differ from the model's template: {different[:20]}")
        return 1
    print(f"prompt tokens: all {total} prompts match the model's template and tokenizer")
    return 0


if __name__ == "__main__":
    sys.exit(main())
