# Wine, make and python3 only. The toolchain comes from the encrypted bundle (see README.md) and is
# mounted at /opt/toolchain; MakefileVC takes its paths from these variables.
# Alpine 3.11 is the last 32-bit Alpine with wine 4.0.
FROM i386/alpine:3.11

RUN apk add --no-cache make wine freetype libpng python3

ENV VS6_DIR=/opt/toolchain/VS6 \
    VC5_DIR=/opt/toolchain/DevStudio_5.10/VC \
    VC42_DIR=/opt/toolchain/MSDEV42

WORKDIR /root/devilution

CMD make -f MakefileVC
