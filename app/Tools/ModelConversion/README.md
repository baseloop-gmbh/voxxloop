# Converting the cleanup model

voxxloop cleans up dictations on the Mac with Qwen3.5 4B. The app does not download
somebody else's build of it: `convert-qwen35-4b.sh` builds ours from the upstream
release, so that it is clear where every file comes from and the build can be repeated.

## What the script does

1. Downloads `Qwen/Qwen3.5-4B` at a pinned revision.
2. Checks that its `LICENSE` is Apache 2.0 and stops otherwise.
3. Converts it with a pinned `mlx-lm` (`mlx_lm.convert`, through `uvx`): text only, 4 bit,
   group size 64.
4. Adds the upstream `LICENSE`, a `NOTICE` naming the change, and a model card.
5. Writes `conversion.json`: the upstream revision, the `mlx-lm` version, and the size and
   SHA-256 of every file the app downloads.

```
Tools/ModelConversion/convert-qwen35-4b.sh            # into build/cleanup-model
Tools/ModelConversion/convert-qwen35-4b.sh --install  # and into Application Support, to try it
```

It needs [uv](https://docs.astral.sh/uv/), about 13 GB of free disk and a few minutes.

## A new model, step by step

1. Change the pinned revision or versions at the top of the script and run it with
   `--install`.
2. Copy `build/cleanup-model/conversion.json` to
   `Sources/Voxxloop/Resources/cleanup-model.json`.
3. `make eval-cleanup` (see `Tools/CleanupEval`). It has to hold the bar in SPEC.md
   section 5, and the prompt tokens have to match the model's template: `QwenChatPrompt`
   is written by hand for this model.
4. Publish the folder to the model repository on Hugging Face, with a token that may
   write there:

   ```
   HF_TOKEN=… uvx --from huggingface_hub hf upload baseloop/voxxloop-qwen3.5-4b-mlx-4bit build/cleanup-model .
   ```

5. Put the commit the upload printed into `CleanupModel.qwen` (`revision`). The app
   downloads from that commit only and checks every file against the manifest, so a later
   change to the repository does not reach users until the pin moves.
6. Try the download in the app: delete the model in Settings > Cleanup and download it
   again (`docs/TESTING.md`, section 10).

The model card (`README.md` in the repository) is not in the manifest and can be edited
on Hugging Face. Everything else in the repository must stay as the script wrote it.

## Licence

Qwen3.5 4B is released by Alibaba Cloud under the Apache License 2.0. The converted
model is a modified version under the same licence; `LICENSE` and `NOTICE` travel with
it, in the repository and into the folder on the user's Mac.
