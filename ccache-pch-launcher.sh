#!/bin/bash
# CMake compiler launcher (Linux only): runs compiles through ccache, and makes
# precompiled headers (PCHs) reproducible.
#
# GCC PCH files embed address-dependent bytes, and addresses depend on ASLR, the
# size of the environment, and the stack limit (which sets where mmap places
# memory). Fixing all three makes identical inputs give identical .gch files, so
# objects that include the PCH can hit ccache. PCH builds themselves skip ccache:
# it never reuses a PCH result once an included header's mtime changes.

is_pch=false
output=
previous=
for arg; do
  if [[ $arg == c-header || $arg == c++-header ]]; then
    is_pch=true
  fi
  if [[ $previous == -o ]]; then
    output=$arg
  fi
  previous=$arg
done

if ! $is_pch; then
  exec ccache "$@"
fi

# Clang's PCHs only need it to omit header mtimes.
if [[ $("$1" --version) == *clang* ]]; then
  exec ccache "$@" -Xclang -fno-pch-timestamp
fi

# CMake's PCH command also -includes the header being precompiled, so GCC would
# load the previous .gch; delete it first.
rm -f -- "$output"

# Resolve the compiler with the caller's PATH, before replacing it.
set -- "$(command -v -- "$1")" "${@:2}"

# Minimal environment: the compiler's directory on PATH, plus any variables
# that change what GCC compiles.
compiler_dir=$(dirname -- "$1")
kept_vars=()
for var in CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH GCC_EXEC_PREFIX COMPILER_PATH SOURCE_DATE_EPOCH; do
  if [[ -v $var ]]; then
    kept_vars+=("$var=${!var}")
  fi
done

# A fixed stack limit: Linux's 8 MiB default, or the hard limit if that is lower.
stack_kib=$(ulimit -Hs)
if [[ $stack_kib == unlimited || $stack_kib -gt 8192 ]]; then
  stack_kib=8192
fi
ulimit -s "$stack_kib"

# Disable ASLR, unless that is forbidden (e.g. by Docker's default seccomp
# profile); the build then still works, but the PCH is not reproducible.
no_aslr=()
setarch -R true 2>/dev/null && no_aslr=(setarch -R)

exec env -i PATH="$compiler_dir:/usr/bin:/bin" "${kept_vars[@]}" "${no_aslr[@]}" "$@"
