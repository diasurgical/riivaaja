# Riivaaja

Build system for devilution using the original tools.

To verify the accuracy of the source code, and to build a binary as close as possible to the original,
devilution has to be compiled with the original toolchains. Riivaaja has two parts:

- **The image** (`Dockerfile`): Wine, make and python3, nothing else.
- **The bundle**: the toolchains (Visual C++ 4.2, 5.0 SP3 and 6.0 parts) and the golden set (the retail
  executables the builds are compared with, and the libraries the byte-exact 1.09b build needs). Must
  be provided at runtime.

`bundle.sha256` lists every file in the bundle with its hash, so a bundle always holds exactly the
same files, whoever packs it.

## Building devilution

Unpack the bundle somewhere (`BUNDLE` below), then mount its toolchain into the image from the
devilution root folder:

```plain
./unpack.sh riivaaja-bundle.tar.xz.gpg BUNDLE
docker run --rm --security-opt seccomp=unconfined -v $(pwd):/root/devilution \
    -v BUNDLE/toolchain:/opt/toolchain:ro riivaaja
```

(The image's wine is 32-bit; Docker's default seccomp profile breaks its sockets, hence
`seccomp=unconfined`.)

The usual MakefileVC variables go in with `-e`: `MAKE_BUILD=pdb` for a PDB (for
[devilution-comparer](https://github.com/diasurgical/devilution-comparer)), `SPAWN=1`, `HELLFIRE=1`,
`VERSION=104`, `HELLFIRE_VERSION=100` etc. for the other game versions. The byte-exact 1.09b build
also needs the golden libraries:

```plain
docker run --rm --security-opt seccomp=unconfined -v $(pwd):/root/devilution \
    -v BUNDLE/toolchain:/opt/toolchain:ro -v BUNDLE/golden:/opt/golden:ro \
    -e MSVCRT_DIR=/opt/toolchain/DevStudio_5.10/VC/redist \
    -e SDK_LIB_DIR=/opt/golden/lib/psdk2000-11 -e PKWARE_LIB=/opt/golden/lib/IMPLODE.LIB \
    -e PE_TIMESTAMP=1 riivaaja
md5sum Diablo.exe   # da62d5cd8bd71a0b66e6d4ef7a111233
```

The toolchain also works without Docker, with Wine and make installed:
`make -f MakefileVC VS6_DIR=BUNDLE/toolchain/VS6 VC5_DIR=BUNDLE/toolchain/DevStudio_5.10/VC VC42_DIR=BUNDLE/toolchain/MSDEV42
VC50_DIR=BUNDLE/toolchain/DevStudio_5.00/VC`.

## Making a new bundle

1. Keep the bundle's tree in `bundle/` (ignored by git; `./unpack.sh riivaaja-bundle.tar.xz.gpg bundle`
   if you don't have it) and add, replace or remove files in it.
2. Update `bundle.sha256` to match (`pack.sh` prints the line for every file it doesn't know).
3. Pack it:

   ```plain
   ./pack.sh
   ```

   `pack.sh` refuses to pack if a file is missing, extra, or has another hash than listed. The tar
   inside is reproducible: packing the same files gives the same `.tar.xz` hash on any machine (it
   prints it), only the encryption differs. It writes `riivaaja-bundle.tar.xz.gpg` next to itself; gpg's
   integrity check means only a bundle encrypted with the passphrase, and unaltered, decrypts.
4. Commit `bundle.sha256`.

The passphrase comes from `RIIVAAJA_PASS_KEY`, or the scripts ask for it. Needs GNU tar, xz, gpg and
sha256sum.

### Layout

- `toolchain/DevStudio_5.00/VC/`: Visual C++ 5.0 RTM (Hellfire 1.00; LINK 5.00).
- `toolchain/DevStudio_5.10/VC/`: Visual C++ 5.0 SP3 (Hellfire 1.01, 1.05, 1.07; LINK 5.10 and the
  C++ front end for 1.08-1.09b), plus 5.0's `MSVCRT.DLL` in `redist/` (LINK 5.10's qsort, for the
  byte-exact build).
- `toolchain/VS6/`: Visual C++ 6.0 `cl.exe` and back ends (`c2.dll` 13.00.9044 for 1.09/1.09b,
  `C2_8447.DLL` for 1.08), RC, ml.
- `toolchain/MSDEV42/`: Visual C++ 4.2 (1.00-1.04), plus 4.2's standalone `MSVCRT40.DLL` in `REDIST/ANSI/`
  (LINK 4.20's qsort, for 1.00's import order).
- `toolchain/cvdump.exe`: for devilution-comparer.
- `toolchain/psdk2000-11/include/`: `SDK_INC_DIR` for 1.09 and Spawn 1.09: the DirectX 8.0 SDK's `dsound.h` and
  the Platform SDK November 2000's DirectX 7 `ddraw.h`.
- `golden/retail/`: `diablo-<version>.exe`, `spawn-<version>.exe`, `hellfire-<version>.exe`.
- `golden/lib/`: PKWARE's `IMPLODE.LIB` and the Platform SDK November 2000 import libraries
  (`psdk2000-11/`).

## Building the image

```plain
docker build -t riivaaja .
```
