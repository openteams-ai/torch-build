# Unset every variable that torch-common.sh exports, including TORCH_BUILD_SCRIPTS.
unset $(sed -n 's/^[[:space:]]*export \([A-Za-z_][A-Za-z0-9_]*\)=.*/\1/p' \
  "$TORCH_BUILD_SCRIPTS/torch-common.sh")
