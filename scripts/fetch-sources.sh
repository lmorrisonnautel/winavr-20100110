#!/bin/bash
# Download the upstream tarballs. Wheezy cannot speak to current HTTPS hosts,
# so this runs in the bookworm fetch stage.
set -euo pipefail

fetch() {
  local name="$1"
  shift
  local url
  for url in "$@"; do
    echo "GET ${url}"
    if wget -q -O "${name}.partial" "${url}"; then
      mv "${name}.partial" "${name}"
      return 0
    fi
    rm -f "${name}.partial"
  done
  echo "download failed: ${name}" >&2
  return 1
}

cd /src

fetch binutils-2.19.tar.bz2 \
  https://sourceware.org/pub/binutils/releases/binutils-2.19.tar.bz2

fetch gcc-4.3.3.tar.bz2 \
  https://ftp.gnu.org/gnu/gcc/gcc-4.3.3/gcc-4.3.3.tar.bz2

fetch gmp-4.3.2.tar.bz2 \
  https://ftp.gnu.org/gnu/gmp/gmp-4.3.2.tar.bz2

fetch mpfr-2.4.2.tar.bz2 \
  https://ftp.gnu.org/gnu/mpfr/mpfr-2.4.2.tar.bz2

fetch avr-libc-1.6.7.tar.bz2 \
  https://ftp2.uib.no/nongnu/avr-libc/old-releases/avr-libc-1.6.7.tar.bz2 \
  https://savannah.mirrorservice.org/avr-libc/old-releases/avr-libc-1.6.7.tar.bz2

fetch srecord-1.47.tar.gz \
  https://downloads.sourceforge.net/project/srecord/srecord/1.47/srecord-1.47.tar.gz
