# Blood on Intel Mac

This Intel Mac cannot install the official Blood toolchain. The supported hosts are macOS arm64, Linux x86_64, and Linux arm64. `macos-x64` is a compile target, and this checkout already emits the x86-64 Mach-O trap-site and `fstat$INODE64` forms that target needs.

The native path is the same cold bootstrap Blood uses for Windows:

1. A Linux Blood compiler writes LLVM IR for `x86_64-apple-darwin`.
2. This Mac compiles that IR with the local Clang and Xcode SDK.
3. The resulting `blood0` rebuilds the compiler and standard library, then builds a normal Blood project.

GitHub Actions runs the Linux emit. Nothing here starts a VM on this machine.

## Layout

- `.github/workflows/emit-macos-x64-ir.yml` emits the compiler IR.
- `scripts/bootstrap-macos-x64.sh` builds `blood0` from a local IR directory, or downloads a GitHub Actions artifact when no local IR is present.
- `scripts/selfhost-macos-x64.sh` rebuilds `toolchain/blood` and `toolchain/std-store` from `blood0`.
- `hello/` is the project used to prove `check`, `test`, `build`, and `run`.

## Bootstrap

```sh
scripts/bootstrap-macos-x64.sh
scripts/selfhost-macos-x64.sh
export PATH="$PWD/toolchain:$PATH"
export BLOOD_STD_STORE="$PWD/toolchain/std-store"
cd hello
blood check
blood test
blood build hello.main -o ./hello
blood run
```

A Linux x86_64 AVX2 host can emit the same IR without GitHub Actions. Copy that directory here, then run `scripts/bootstrap-macos-x64.sh /path/to/macos-x64-ir`.
