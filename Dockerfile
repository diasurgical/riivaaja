# Wine, make and python3 only. The toolchain comes from the encrypted bundle (see README.md) and is
# mounted at /opt/toolchain; MakefileVC takes its paths from these variables.
# Alpine 3.11 is the last 32-bit Alpine with wine 4.0.
FROM --platform=linux/386 i386/alpine:3.11 AS base

# The packages are installed into the 32-bit root by the 64-bit apk: Docker's default seccomp profile
# answers 32-bit socket calls with ENOSYS, so the 32-bit apk can't download anything there.
FROM --platform=linux/amd64 alpine:3.11 AS install
COPY --from=base / /sysroot/
RUN apk --root /sysroot --arch x86 --no-cache add make wine freetype libpng python3

FROM scratch
COPY --from=install /sysroot/ /

ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    VS6_DIR=/opt/toolchain/VS6 \
    VC5_DIR=/opt/toolchain/DevStudio_5.10/VC \
    VC50_DIR=/opt/toolchain/DevStudio_5.00/VC \
    VC42_DIR=/opt/toolchain/MSDEV42

WORKDIR /root/devilution

CMD ["make", "-f", "MakefileVC"]
