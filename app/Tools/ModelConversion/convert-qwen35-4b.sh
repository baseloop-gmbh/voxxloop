#!/bin/bash
# Builds voxxloop's cleanup model from the upstream release: Qwen3.5 4B, converted to
# MLX, text only, quantised to 4 bit. Everything is pinned, so the build can be repeated.
#
#   Tools/ModelConversion/convert-qwen35-4b.sh [--install] [output-folder]
#
# The output folder (default build/cleanup-model) then holds what goes into the model
# repository on Hugging Face: the model, the upstream LICENSE, a NOTICE naming the change,
# a model card and conversion.json with the SHA-256 of every file the app downloads.
# --install also copies
# the model to where the app keeps it, to try it before it is published.
# See README.md next to this script for publishing and for pinning the result in the app.
#
# Needs uv (https://docs.astral.sh/uv/), about 13 GB of free disk and a few minutes.
set -euo pipefail

UPSTREAM_REPO="Qwen/Qwen3.5-4B"
UPSTREAM_REVISION="851bf6e806efd8d0a36b00ddf55e13ccb7b8cd0a"
MLX_LM_VERSION="0.32.2"
HF_HUB_VERSION="2.7.0"
BITS=4
GROUP_SIZE=64
# The folder the app keeps the model in, below Application Support/voxxloop/Models/cleanup.
INSTALL_NAME="qwen3.5-4b-mlx-4bit"

install=0
out="build/cleanup-model"
for argument in "$@"; do
    case "$argument" in
        --install) install=1 ;;
        *) out="$argument" ;;
    esac
done

work="$out.work"
upstream="$work/upstream"
mkdir -p "$work"

echo "==> Downloading $UPSTREAM_REPO at $UPSTREAM_REVISION"
uvx --quiet --from "huggingface_hub==$HF_HUB_VERSION" hf download "$UPSTREAM_REPO" \
    --revision "$UPSTREAM_REVISION" --local-dir "$upstream" \
    --exclude "README.md" --exclude ".gitattributes" > /dev/null

echo "==> Checking the upstream licence"
if ! grep -q "Apache License" "$upstream/LICENSE" || ! grep -q "Version 2.0, January 2004" "$upstream/LICENSE"; then
    echo "The upstream LICENSE is not Apache 2.0. Stopping." >&2
    exit 1
fi

echo "==> Converting with mlx-lm $MLX_LM_VERSION ($BITS bit, group size $GROUP_SIZE, text only)"
rm -rf "$out"
# mlx-lm's Qwen3.5 model has no vision tower: the weights of the vision encoder are left
# out when the upstream checkpoint is read, which makes the result text only.
uvx --quiet --from "mlx-lm==$MLX_LM_VERSION" mlx_lm.convert \
    --hf-path "$upstream" --mlx-path "$out" \
    --quantize --q-bits "$BITS" --q-group-size "$GROUP_SIZE"

# What a text model does not read, and the card mlx-lm writes for its own uploads.
rm -f "$out"/preprocessor_config.json "$out"/video_preprocessor_config.json \
    "$out"/processor_config.json "$out"/README.md

cp "$upstream/LICENSE" "$out/LICENSE"

cat > "$out/NOTICE" <<NOTICE
voxxloop cleanup model
Copyright 2026 baseloop GmbH

This is a modified version of $UPSTREAM_REPO by Alibaba Cloud
(https://huggingface.co/$UPSTREAM_REPO, revision $UPSTREAM_REVISION),
licensed under the Apache License, Version 2.0. See LICENSE.

Changes made by baseloop GmbH: converted to MLX, text only (the vision encoder is left
out), quantised to $BITS bit with group size $GROUP_SIZE. No retraining; the weights are
otherwise those of the upstream release.
NOTICE

cat > "$out/README.md" <<CARD
---
license: apache-2.0
base_model: $UPSTREAM_REPO
library_name: mlx
pipeline_tag: text-generation
tags:
  - mlx
---

# Qwen3.5 4B for voxxloop (MLX, text only, $BITS bit)

The model [voxxloop](https://github.com/baseloop-gmbh/voxxloop) downloads to clean up
dictations on the Mac itself: filler words out, punctuation fixed, the wording kept.
Nothing leaves the Mac for it.

- **Source:** [$UPSTREAM_REPO](https://huggingface.co/$UPSTREAM_REPO) by Alibaba Cloud, revision \`$UPSTREAM_REVISION\`
- **Licence:** Apache 2.0, as upstream. See \`LICENSE\` and \`NOTICE\`.
- **Changes:** converted to MLX with mlx-lm $MLX_LM_VERSION, text only (no vision encoder), quantised to $BITS bit with group size $GROUP_SIZE. No retraining.
- **Reproduce:** [\`app/Tools/ModelConversion/convert-qwen35-4b.sh\`](https://github.com/baseloop-gmbh/voxxloop/blob/main/app/Tools/ModelConversion/convert-qwen35-4b.sh). \`conversion.json\` lists the SHA-256 of the model's files; the app checks them after the download.

It runs with [mlx-lm](https://github.com/ml-explore/mlx-lm) and
[mlx-swift-lm](https://github.com/ml-explore/mlx-swift-lm) like any other MLX model.
voxxloop uses it with its own short prompt and with thinking switched off.
CARD

echo "==> Writing conversion.json"
python3 - "$out" "$UPSTREAM_REPO" "$UPSTREAM_REVISION" "$MLX_LM_VERSION" "$BITS" "$GROUP_SIZE" <<'PY'
import hashlib, json, os, sys

out, repo, revision, mlx_lm, bits, group_size = sys.argv[1:7]

def sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as file:
        for chunk in iter(lambda: file.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()

files = []
for name in sorted(os.listdir(out)):
    path = os.path.join(out, name)
    # The card may be edited on Hugging Face; the app does not download it.
    if name in ("conversion.json", "README.md") or not os.path.isfile(path):
        continue
    files.append({"name": name, "bytes": os.path.getsize(path), "sha256": sha256(path)})

conversion = {
    "format": 1,
    "upstream": {"repository": repo, "revision": revision, "license": "Apache-2.0"},
    "tool": {"name": "mlx-lm", "version": mlx_lm},
    "settings": {"bits": int(bits), "groupSize": int(group_size), "textOnly": True},
    "files": files,
}
with open(os.path.join(out, "conversion.json"), "w") as file:
    json.dump(conversion, file, indent=2)
    file.write("\n")
print(f"{len(files)} files, {sum(f['bytes'] for f in files) / 1e9:.2f} GB")
PY

if [ "$install" = 1 ]; then
    target="$HOME/Library/Application Support/voxxloop/Models/cleanup/$INSTALL_NAME"
    echo "==> Installing into $target"
    rm -rf "$target"
    mkdir -p "$target"
    cp "$out"/* "$target/"
    rm -f "$target/README.md"
    # The app takes a folder as complete when this names the weights it expects.
    python3 -c "import json,sys; print(next(f['sha256'] for f in json.load(open(sys.argv[1]))['files'] if f['name'] == 'model.safetensors'), end='')" \
        "$out/conversion.json" > "$target/.voxxloop-download-complete"
fi

echo "==> Done: $out"
echo "    The upstream download is in $work and can be deleted."
