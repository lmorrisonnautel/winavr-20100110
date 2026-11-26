#!/bin/bash
# Reproduce the WinAVR 20100110 compiler, binutils, avr-libc, and SRecord.
# Host executables are linked statically so they run on a newer Debian.
set -euo pipefail

SRC=/src
PREFIX=/opt/winavr
DEPS=/opt/host-deps
JOBS="$(nproc)"

export MAKEINFO=true
export ac_cv_prog_MAKEINFO=true
export PATH="${PREFIX}/bin:${PATH}"

apply_patches() {
  local tree="$1"
  local dir="$2"
  local patchfile tmp count=0
  shopt -s nullglob
  for patchfile in "${dir}"/*.patch; do
    tmp="$(mktemp)"
    # 31-binutils-2.19-avr-coff.patch was diffed beside a binutils-2.18 tree.
    sed -e 's|^\(---\|+++\) \.\./binutils-2\.18\.orig/|\1 |' "${patchfile}" > "${tmp}"
    echo "applying $(basename "${patchfile}")"
    patch -d "${tree}" -p0 --forward --batch -i "${tmp}"
    rm -f "${tmp}"
    count=$((count + 1))
  done
  shopt -u nullglob
  if [ "${count}" -eq 0 ]; then
    echo "no patches in ${dir}" >&2
    exit 1
  fi
  find "${tree}" \( -name Makefile.in -o -name configure -o -name config.in \) -exec touch {} +
}

cd "${SRC}"
tar -xf binutils-2.19.tar.bz2
tar -xf gcc-4.3.3.tar.bz2
tar -xf gmp-4.3.2.tar.bz2
tar -xf mpfr-2.4.2.tar.bz2
tar -xf avr-libc-1.6.7.tar.bz2
tar -xf srecord-1.47.tar.gz

apply_patches "${SRC}/binutils-2.19" /patches/winavr/binutils
apply_patches "${SRC}/gcc-4.3.3" /patches/winavr/gcc
apply_patches "${SRC}/avr-libc-1.6.7" /patches/winavr/avr-libc

# The 1.6.7 tarball is stamped 20090701. WinAVR's installed version.h
# is dated 20090702, the day after that release was tagged.
sed -i 's/AVR_LIBC_RELDATE=20090701/AVR_LIBC_RELDATE=20090702/' \
  "${SRC}/avr-libc-1.6.7/configure"

echo "=== gmp ==="
cd "${SRC}/gmp-4.3.2"
./configure --prefix="${DEPS}" --disable-shared --enable-static
make -j"${JOBS}"
make install

echo "=== mpfr ==="
cd "${SRC}/mpfr-2.4.2"
./configure \
  --prefix="${DEPS}" \
  --with-gmp="${DEPS}" \
  --disable-shared \
  --enable-static
make -j"${JOBS}"
make install

echo "=== binutils ==="
mkdir -p "${SRC}/binutils-build"
cd "${SRC}/binutils-build"
../binutils-2.19/configure \
  --target=avr \
  --prefix="${PREFIX}" \
  --disable-nls \
  --disable-werror \
  --disable-shared \
  --enable-static
# Configure the host modules before LDFLAGS is overridden. -all-static is a
# libtool flag, and a subdirectory configure treats it as a linker option.
make configure-host MAKEINFO=true
make -j"${JOBS}" MAKEINFO=true LDFLAGS="-all-static"
make MAKEINFO=true install

echo "=== gcc ==="
mkdir -p "${SRC}/gcc-build"
cd "${SRC}/gcc-build"
../gcc-4.3.3/configure \
  --target=avr \
  --prefix="${PREFIX}" \
  --enable-languages=c,c++ \
  --with-dwarf2 \
  --disable-shared \
  --enable-static \
  --disable-libada \
  --disable-libssp \
  --disable-nls \
  --disable-bootstrap \
  --disable-werror \
  --with-gmp="${DEPS}" \
  --with-mpfr="${DEPS}" \
  --with-pkgversion="WinAVR 20100110" \
  --with-bugurl="URL:http://sourceforge.net/tracker/?atid=520074&group_id=68108&func=browse"
make configure-host MAKEINFO=true
make -j"${JOBS}" all-gcc MAKEINFO=true LDFLAGS="-static"
make MAKEINFO=true install-gcc
make -j"${JOBS}" all-target-libgcc MAKEINFO=true
make MAKEINFO=true install-target-libgcc

echo "=== avr-libc ==="
cd "${SRC}/avr-libc-1.6.7"
./configure --prefix="${PREFIX}" --host=avr --build="$(./config.guess)"
make -j"${JOBS}" MAKEINFO=true
make MAKEINFO=true install

echo "=== srecord ==="
cd "${SRC}/srecord-1.47"
./configure --prefix="${PREFIX}"
make -j1 MAKEINFO=true LDFLAGS="-static"
make MAKEINFO=true install

echo "=== prune documentation ==="
rm -rf \
  "${PREFIX}/share/info" \
  "${PREFIX}/share/man" \
  "${PREFIX}/share/doc" \
  "${PREFIX}/share/locale" \
  "${PREFIX}/man" \
  "${PREFIX}/info"

echo "=== strip host executables ==="
find "${PREFIX}/bin" "${PREFIX}/libexec" -type f -print0 |
  while IFS= read -r -d "" f; do
    if file "${f}" | grep -q "ELF .* executable"; then
      strip --strip-unneeded "${f}"
    fi
  done

require_static() {
  local bin="$1"
  if ldd "${bin}" 2>&1 | grep -q "=>"; then
    echo "expected a static binary: ${bin}" >&2
    ldd "${bin}" >&2 || true
    exit 1
  fi
}

require_static "${PREFIX}/bin/avr-gcc"
require_static "${PREFIX}/bin/avr-as"
require_static "${PREFIX}/bin/avr-ld"
require_static "${PREFIX}/bin/srec_cat"
cc1="$(find "${PREFIX}/libexec" -type f -name cc1 -print -quit)"
test -n "${cc1}"
require_static "${cc1}"

echo "installed ${PREFIX}"
