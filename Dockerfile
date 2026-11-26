# WinAVR 20100110 for CI.
#
# Debian 7 (Wheezy) is the builder: its GCC 4.7, glibc 2.13, and texinfo 4.13
# are close enough to compile the 2009 sources. Host tools are linked
# statically and copied onto Debian 12 bookworm-slim, which supplies current
# make, Ninja, CMake, git, OpenSSH, and srecord.

FROM --platform=linux/amd64 debian:bookworm-slim AS fetch

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates wget bzip2 \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY checksums.sha256 /src/checksums.sha256
COPY scripts/fetch-sources.sh /src/fetch-sources.sh
RUN bash /src/fetch-sources.sh \
 && sha256sum -c checksums.sha256

FROM --platform=linux/amd64 debian/eol:wheezy AS builder

RUN echo 'Acquire::Check-Valid-Until "false";' > /etc/apt/apt.conf.d/99archive \
 && echo 'APT::Get::AllowUnauthenticated "true";' >> /etc/apt/apt.conf.d/99archive \
 && printf 'deb http://archive.debian.org/debian wheezy main\ndeb http://archive.debian.org/debian-security wheezy/updates main\n' > /etc/apt/sources.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      build-essential \
      bzip2 \
      file \
      flex \
      bison \
      zlib1g-dev \
      patch \
      gawk \
      m4 \
 && rm -rf /var/lib/apt/lists/*

COPY --from=fetch /src /src
COPY patches /patches
COPY scripts/build-toolchain.sh /src/build-toolchain.sh
RUN bash /src/build-toolchain.sh

FROM --platform=linux/amd64 debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      make \
      ninja-build \
      cmake \
      srecord \
      git \
      openssh-client \
      ca-certificates \
 && rm -rf /var/lib/apt/lists/*

COPY --from=builder /opt/winavr /opt/winavr

ENV PATH="/opt/winavr/bin:${PATH}"
WORKDIR /work

LABEL org.opencontainers.image.title="WinAVR 20100110" \
      org.opencontainers.image.description="AVR GCC 4.3.3, binutils 2.19, and avr-libc 1.6.7 for CI, with Debian make, Ninja, CMake, srecord, and ssh" \
      org.opencontainers.image.source="https://github.com/lmorrisonnautel/winavr-20100110" \
      org.opencontainers.image.licenses="GPL-3.0-or-later"

RUN set -eu; \
    printf '%s\n' '#include <avr/io.h>' 'int main(void) { DDRB |= _BV(PB0); return 0; }' > /tmp/t.c; \
    for mcu in atmega328p atmega2560; do \
      avr-gcc -mmcu="${mcu}" -Os -Wall /tmp/t.c -o /tmp/t.elf; \
      avr-objcopy -O ihex /tmp/t.elf /tmp/t.hex; \
      srec_cat /tmp/t.hex -Intel -o /tmp/t.srec -Motorola; \
      test -s /tmp/t.srec; \
    done; \
    avr-gcc --version | head -n 1 | grep -q '4.3.3'; \
    avr-gcc -v 2>&1 | grep -q 'WinAVR 20100110'; \
    avr-as --version | head -n 1 | grep -q '2.19'; \
    srec_cat -version >/dev/null; \
    grep -q '20090702' /opt/winavr/avr/include/avr/version.h; \
    make --version | head -n 1 | grep -q 'GNU Make'; \
    ninja --version >/dev/null; \
    cmake --version | head -n 1 | grep -q cmake; \
    ssh -V 2>&1 | grep -q OpenSSH; \
    rm -f /tmp/t.c /tmp/t.elf /tmp/t.hex /tmp/t.srec

CMD ["avr-gcc", "--version"]
