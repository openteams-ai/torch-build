#!/bin/bash
set -e

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
PYTORCH_CONDA_ENV=${PYTORCH_CONDA_ENV:-pytorch-dev$PYTORCH_BUILD_SUFFIX}

if [[ $OSTYPE =~ darwin ]]; then
  ENV_FILE=pytorch-dev-macos.yaml
else
  ENV_FILE=pytorch-dev.yaml
fi

conda env create -f "$SCRIPT_DIR/$ENV_FILE" -n "$PYTORCH_CONDA_ENV"

eval "$(conda shell.bash hook)"
conda activate "$PYTORCH_CONDA_ENV"

# Pin the BLAS type from the env file, so that future package installs don't
# inadvertently switch it.
grep -o 'libblas=[^ ]*' "$SCRIPT_DIR/$ENV_FILE" >> "$CONDA_PREFIX/conda-meta/pinned"

echo "source $SCRIPT_DIR/torch-common.sh" > $CONDA_PREFIX/etc/conda/activate.d/activate-torch.sh
echo "source $SCRIPT_DIR/deactivate-torch-common.sh" > $CONDA_PREFIX/etc/conda/deactivate.d/deactivate-torch.sh
