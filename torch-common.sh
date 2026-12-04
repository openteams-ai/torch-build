# Directory of this file, under bash or zsh. deactivate-torch-common.sh uses it too.
if [[ -n $ZSH_VERSION ]]; then
  export TORCH_BUILD_SCRIPTS=${${(%):-%x}:A:h}
else
  export TORCH_BUILD_SCRIPTS=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
fi

if command -v nproc >/dev/null 2>&1; then
  # We used to set this based on how many physical cores were in the CPU, but this
  # causes compilation failures in containers with nproc < CPU cores.  nproc / 2 is
  # usually a safe guess.
  export MAX_JOBS=${MAX_JOBS:-$(($(nproc) / 2))}
fi

# Compilation type - set to RelWithDebInfo if you need debug symbols.
export CMAKE_BUILD_TYPE=Release

# CUDA
export USE_CUDA=$(command -v nvidia-smi >/dev/null 2>&1 && echo 1 || echo 0)

# Currently we have no build envs that support ROCm, so disable it unconditionally to
# avoid issues compiling on desktops with AMD APUs.
export USE_ROCM=0

# Faster linking
if command -v ld.wild >/dev/null 2>&1; then
  export CMAKE_LINKER_TYPE=WILD
elif command -v ld.mold >/dev/null 2>&1; then
  export CMAKE_LINKER_TYPE=MOLD
elif command -v ld.lld >/dev/null 2>&1; then
  export CMAKE_LINKER_TYPE=LLD
else
  export CMAKE_LINKER_TYPE=DEFAULT
fi

# Faster recompilation
export CCACHE_SLOPPINESS=include_file_ctime,include_file_mtime,pch_defines,time_macros
export USE_PRECOMPILED_HEADERS=1
# Let ccache share results between checkouts: USE_RELATIVE_PATHS makes generated
# files use relative paths, and CCACHE_BASEDIR rewrites absolute paths in compile
# commands.
export USE_RELATIVE_PATHS=1
export CCACHE_BASEDIR=$HOME

# Flags that mirror PyTorch defaults, but you may want to change
export USE_CUDNN=$USE_CUDA # CNNs
export USE_DISTRIBUTED=1 # distributed
export USE_FBGEMM=1 # GEMMs
export USE_KINETO=1 # profiler

# Don't build what we don't need
export BUILD_AOT_INDUCTOR_TEST=0 # C++ tests
export BUILD_TEST=0 # C++ tests
export USE_PYTORCH_QNNPACK=0 # mobile
export USE_XNNPACK=0 # mobile
export USE_ITT=0 # Intel VTune instrumentation
export USE_CUFILE=0 # GPUDirect Storage, needs the nvidia_fs kernel module
export BUILD_LAZY_TS_BACKEND=0 # TorchScript lazy tensor backend
# Disable unless you are going to benchmark it
export USE_FLASH_ATTENTION=0
# The only fused SDPA kernel for GPUs before sm_80
export USE_MEM_EFF_ATTENTION=1

# cmake from conda
export CMAKE_PREFIX_PATH=$CONDA_PREFIX

# ccache, plus reproducible GCC PCHs on Linux (see ccache-pch-launcher.sh)
if [[ $OSTYPE == linux* ]]; then
  export CMAKE_C_COMPILER_LAUNCHER=$TORCH_BUILD_SCRIPTS/ccache-pch-launcher.sh
else
  export CMAKE_C_COMPILER_LAUNCHER=ccache
fi
export CMAKE_CXX_COMPILER_LAUNCHER=$CMAKE_C_COMPILER_LAUNCHER

export CMAKE_CUDA_COMPILER=$CONDA_PREFIX/bin/nvcc
export CMAKE_CUDA_COMPILER_LAUNCHER=ccache
# Use NCCL from conda (see pytorch-dev.yaml). The bundled submodule builds with
# its own Makefile, which bypasses ccache.
export USE_SYSTEM_NCCL=1

# Use cudatoolkit from conda (see pytorch-dev.yaml).  If you have it installed
# system-wide (e.g. in qgpu) and want to use it, point CUDA_PATH and
# CMAKE_CUDA_COMPILER to the correct folder.
export CUDA_PATH=$CONDA_PREFIX
export CUDA_HOME=$CUDA_PATH

# Note: targets/x86_64-linux is added because of the use of deprecated
# find_package(CUDA).  Usually `cuda_runtime.h` is found in CUDA_HOME and
# find_package(CUDA) expects that.  However with conda, cuda headers are in
# $CUDA_HOME/targets/x86_64-linux/include instead of $CUDA_HOME/include to avoid
# clobbering the top level directory with names like mma.h.  The new way
# (`enable_languages(CUDA)`) knows about this, but pytorch uses both mechanisms.
export CUDA_INC_PATH="$CUDA_PATH/targets/x86_64-linux/include"
