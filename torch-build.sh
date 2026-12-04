#!/bin/bash
set -e

# pytorch-build.sh activates the conda env, which sets the build env vars.
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
source "$SCRIPT_DIR/pytorch-build.sh" "$@"
pushd "$PYTORCH_BUILD_DIRECTORY"

for pkg in data vision audio; do
  pushd "torch-${pkg}"
  pip install . --no-build-isolation -v
  popd
done

pushd torchbenchmark
python install.py --continue_on_fail
popd

# leave build directory
popd
