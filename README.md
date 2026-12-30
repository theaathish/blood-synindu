# Blood on Intel Mac

This Intel Mac cannot install the official Blood toolchain. The supported hosts are macOS arm64, Linux x86_64, and Linux arm64. `macos-x64` is a compile target, and this checkout already emits the x86-64 Mach-O trap-site and `fstat$INODE64` forms that target needs.

The native path is the same cold bootstrap Blood uses for Windows:

1. A Linux Blood compiler writes LLVM IR for `x86_64-apple-darwin`.
2. This Mac compiles that IR with the local Clang and Xcode SDK.
3. The resulting `blood0` rebuilds the compiler and standard library, then builds a normal Blood project.

GitHub Actions runs the Linux emit. Nothing here starts a VM on this machine.

## Layout

- `.github/workflows/emit-macos-x64-ir.yml` emits the compiler IR.
- `scripts/bootstrap-macos-x64.sh` downloads that IR and builds `blood0` locally.
- `hello/` is the project used to prove `check`, `test`, `build`, and `run`.
