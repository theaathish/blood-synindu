#!/bin/sh
# Rebuild Blood and its standard library on this Intel Mac from blood0.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
src=${BLOOD_SRC:-"$root/blood"}
toolchain=${BLOOD_TOOLCHAIN_DIR:-"$root/toolchain"}
seed=${BLOOD_SEED:-"$toolchain/blood0"}

if [ ! -x "$seed" ]; then
  echo "missing seed compiler: $seed" >&2
  exit 1
fi
if [ ! -f "$src/package.blood" ]; then
  echo "missing Blood checkout: $src" >&2
  exit 1
fi

mkdir -p "$toolchain"
export PATH="$toolchain:$PATH"
unset BLOOD_DB B2_DB B2_STD_STORE BLOOD_STD_STORE || true

(cd "$src" && "$seed" load --stage-only .)
(cd "$src" && "$seed" build blood.drive.main -o "$toolchain/blood")
chmod +x "$toolchain/blood"
"$toolchain/blood" --version

rm -rf "$toolchain/std-store"
mkdir -p "$toolchain/std-store"
(cd "$src" && "$toolchain/blood" build --std-store "$toolchain/std-store")
test -s "$toolchain/std-store/sysroot.k2"

export BLOOD_STD_STORE="$toolchain/std-store"
"$toolchain/blood" --version
printf 'blood: %s\n' "$toolchain/blood"
printf 'std-store: %s\n' "$toolchain/std-store"
