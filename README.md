# WinAVR 20100110

A CI image of the AVR C toolchain from [WinAVR 20100110](https://sourceforge.net/projects/winavr/files/WinAVR/20100110/). The compiler, assembler, linker, and avr-libc are the versions that release shipped, including the device and code-generation patches from its `source` directory. The image is `linux/amd64`.

```text
ghcr.io/lmorrisonnautel/winavr-20100110:20100110
```

## Tools

| Tool | Version | How it is built |
| --- | --- | --- |
| AVR Binutils | 2.19 | WinAVR patches, linked statically |
| AVR GCC | 4.3.3 | C and C++, package version `WinAVR 20100110`, linked statically |
| avr-libc | 1.6.7 | Release tarball plus the two WinAVR patches. The installed date stamp is `20090702`, matching WinAVR's `avr/version.h` (the tarball itself is stamped `20090701`) |
| SRecord | Debian bookworm (1.64) | `srec_cat`, `srec_cmp`, `srec_info`. WinAVR shipped 1.47; current firmware builds already use a newer `srec_cat` |
| GNU Make | Debian bookworm (4.3) | Stand-in for WinAVR's make 3.81 |
| Ninja | Debian bookworm | For CMake `-G Ninja` |
| CMake | Debian bookworm (3.25) | For current firmware builds |
| git | Debian bookworm | For CI checkouts |
| OpenSSH client | Debian bookworm | So `git submodule` can fetch `ssh` URLs |

Binaries live in `/opt/winavr/bin`, which is on `PATH`. GMP 4.3.2 and MPFR 2.4.2 are linked into the compiler; they are not separate runtime dependencies.

Make 4.3 accepts the makefiles WinAVR's make 3.81 accepted. WinAVR recipes ran under its Windows `sh`. This image's `/bin/sh` is `dash`.

## Left out

avrdude, GDB, Insight, AVaRICE, SimulAVR, Splint, MFile, Programmer's Notepad, and the documentation tree. Objective-C was enabled in the original WinAVR configure line and is not built here. The Ada patches are applied so the GCC tree matches, and the Ada language is not built. There is no AVR libstdc++; `avr-g++` compiles C++ the same way WinAVR's manual describes.

## Use

```bash
docker run --rm -v "$PWD":/work -w /work \
  ghcr.io/lmorrisonnautel/winavr-20100110:20100110 \
  avr-gcc -mmcu=atmega328p -Os -o firmware.elf main.c
```

A Make or CMake project in the current directory:

```bash
docker run --rm -v "$PWD":/work -w /work \
  ghcr.io/lmorrisonnautel/winavr-20100110:20100110 \
  make

docker run --rm -v "$PWD":/work -w /work \
  ghcr.io/lmorrisonnautel/winavr-20100110:20100110 \
  cmake -S . -B build -DCMAKE_C_COMPILER=avr-gcc -DCMAKE_CXX_COMPILER=avr-g++ -G Ninja
```

The same CMake line with `-G "Unix Makefiles"` uses GNU Make. The image build compiles a small program for `atmega328p` and `atmega2560`, converts it with `avr-objcopy` and `srec_cat`, and checks `make`, `ninja`, `cmake`, and `ssh`.

## Rebuild

Debian 7 (Wheezy) compiles the 2009 sources. Its archive is expired, so that stage turns off apt validity and signature checks; the stage is discarded. The runtime image is `debian:bookworm-slim`.

```bash
docker build --platform linux/amd64 -t winavr:20100110 .
```

Pushing `main` builds and publishes `linux/amd64` to GHCR.

## Licenses

Binutils 2.19 and GCC 4.3.3 are GPL-3.0-or-later. avr-libc is the avr-libc modified BSD license. SRecord is Debian's GPL-3.0-or-later package. The patches are the ones shipped in the WinAVR 20100110 installer. The Dockerfile and scripts in this repository exist to rebuild that combination.
