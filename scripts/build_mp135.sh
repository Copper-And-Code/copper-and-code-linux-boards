#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Build MicroPython for STM32MP135F-DK, with or without LVGL.
#
#   scripts/build_mp135.sh [minimal|lvgl]
#
# Environment:
#   WORK_DIR  source checkouts and SDK (default: work/ in this repo)
#   SDK_DIR   installed OpenSTLinux SDK (default: $WORK_DIR/sdk/openstlinux-<release>)
#   JOBS      parallel jobs (default: nproc)
#   HOST=1    build for this PC with its own compiler instead of the SDK: a smoke test of the same
#             variant, modules and pins (the CI's), not a binary for a board
set -euo pipefail

MPY_URL=https://github.com/micropython/micropython.git
MPY_REF=v1.29.0
MPY_SHA=0fd6c573ea815774668bbb16b8e197c8822368b2
# The LVGL binding: omnipython-lvgl (PyDevices), the successor of lvgl-micropython and
# lvgl-bindings, from the Copper-And-Code fork. 2e14f26 is tag v9.6.3-cac.1 on the fork's branch
# cac/9.6.3 (LVGL 9.6): PyDevices' release 9.6.3 with one fix, a constructor that gets NULL from
# LVGL raises RuntimeError. The MCU boards (copper-and-code-mcu-boards) build the same commit.
OPL_URL=https://github.com/Copper-And-Code/omnipython-lvgl.git
OPL_SHA=2e14f26b860c3f8660f2924a470fd683816837a5
SDK_RELEASE=openstlinux-6.6-yocto-scarthgap-mpu-v26.06.10
SDK_VERSION=5.0.17-$SDK_RELEASE

log() { printf '\n== %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

MODE=${1:-lvgl}
[[ $MODE == minimal || $MODE == lvgl ]] || die "usage: $0 [minimal|lvgl]"
REPO=$(cd "$(dirname "$0")/.." && pwd)
VARIANT_DIR=$REPO/boards/unix/STM32MP135F_DK
[[ -f $VARIANT_DIR/mpconfigvariant.mk ]] || die "missing variant $VARIANT_DIR"
WORK_DIR=$(mkdir -p "${WORK_DIR:-$REPO/work}" && cd "${WORK_DIR:-$REPO/work}" && pwd)
SDK_DIR=${SDK_DIR:-$WORK_DIR/sdk/$SDK_RELEASE}
JOBS=${JOBS:-$(nproc)}
HOST=${HOST:-0}
[[ $HOST == 0 || $HOST == 1 ]] || die "HOST must be 0 or 1, not $HOST"
[[ $HOST == 1 || $(uname -m) == x86_64 ]] || die "this SDK requires an x86-64 host"
TARGET=STM32MP135F_DK
DIST=$REPO/dist
# dist/host/, out of the way of deploy.sh, which installs the newest files of dist/
[[ $HOST == 0 ]] || { TARGET=host; DIST=$REPO/dist/host; }

checkout() {
    local url=$1 ref=$2 sha=$3 dir=$4 head
    if [[ ! -d $dir/.git ]]; then
        git init -q "$dir"
        git -C "$dir" remote add origin "$url"
    fi
    if ! git -C "$dir" cat-file -e "$sha^{commit}" 2>/dev/null; then
        git -C "$dir" fetch -q --depth 1 origin "$ref"
    fi
    git -C "$dir" checkout -q "$sha"
    head=$(git -C "$dir" rev-parse HEAD)
    [[ $head == "$sha" ]] || die "$dir is at ${head:0:12}, expected ${sha:0:12}"
    [[ -z $(git -C "$dir" status --porcelain --untracked-files=no) ]] || die "$dir has local changes"
}

log "sources in $WORK_DIR"
checkout "$MPY_URL" "refs/tags/$MPY_REF" "$MPY_SHA" "$WORK_DIR/micropython"
MPY=$WORK_DIR/micropython
make -C "$MPY/ports/unix" submodules
make -C "$MPY/mpy-cross" -j"$JOBS"

MAKE_ARGS=(
    VARIANT_DIR="$VARIANT_DIR"
    BUILD="build-$TARGET-$MODE"
    MICROPY_MANIFEST_BOARDS_DIR="$REPO"
)
if [[ $MODE == minimal ]]; then
    MAKE_ARGS+=(FROZEN_MANIFEST="$MPY/ports/unix/variants/standard/manifest.py")
else
    # The binding, lv_conf.h and LVGL (a submodule) in one repository; its ports/micropython is
    # the C module and the manifest of $(LVMP_DIR), and finds the rest two levels up.
    OPL_DIR=$WORK_DIR/omnipython-lvgl
    checkout "$OPL_URL" "$OPL_SHA" "$OPL_SHA" "$OPL_DIR"
    git -C "$OPL_DIR" submodule update -q --init --depth 1 lvgl
    MAKE_ARGS+=(MICROPY_MANIFEST_LVMP_DIR="$OPL_DIR/ports/micropython")
fi

if [[ $HOST == 1 ]]; then
    log "host compiler (HOST=1)"
    CC=${CC:-cc}
    CFLAGS=${CFLAGS:-} LDFLAGS=${LDFLAGS:-}
    CROSS_COMPILE=
    SDKTARGETSYSROOT=
else
    log "OpenSTLinux SDK"
    ENV_SETUP=$SDK_DIR/environment-setup-cortexa7t2hf-neon-vfpv4-ostl-linux-gnueabi
    [[ -f $ENV_SETUP ]] || die "no SDK environment in $SDK_DIR; install the Developer Package SDK"
    SDK_DIR=$(cd "$SDK_DIR" && pwd)
    # shellcheck disable=SC1091
    source "$SDK_DIR/environment-setup-cortexa7t2hf-neon-vfpv4-ostl-linux-gnueabi"
    [[ $OECORE_SDK_VERSION == "$SDK_VERSION" ]] || die "unexpected SDK $OECORE_SDK_VERSION"
    [[ $CROSS_COMPILE == arm-ostl-linux-gnueabi- ]] || die "unexpected cross prefix $CROSS_COMPILE"
fi
MAKE_ARGS+=(
    CC="$CC"
    CROSS_COMPILE="$CROSS_COMPILE"
    STRIP="${CROSS_COMPILE}strip"
    SIZE="${CROSS_COMPILE}size"
    READELF="${CROSS_COMPILE}readelf"
)

log "MicroPython $MODE"
make -C "$MPY/ports/unix" "${MAKE_ARGS[@]}" -j"$JOBS"
BINARY=$MPY/ports/unix/build-$TARGET-$MODE/micropython
file "$BINARY"
${CROSS_COMPILE}size "$BINARY"
${CROSS_COMPILE}readelf -d "$BINARY"

REV=$(git -C "$REPO" describe --always --dirty 2>/dev/null || echo unknown)
OUT=micropython-$TARGET-$MODE-$REV
mkdir -p "$DIST"
cp "$BINARY" "$DIST/$OUT"
(cd "$DIST" && sha256sum "$OUT" > "$OUT.sha256")

log "REPL hub"
HUB=mpy-repl-hub-$REV
# shellcheck disable=SC2086
$CC $CFLAGS -Wall -Wextra -Werror -o "$DIST/$HUB" "$REPO/tools/mpy-repl-hub/mpy-repl-hub.c" \
    "$REPO/tools/mpy-repl-hub/keyboard.c" $LDFLAGS
(cd "$DIST" && sha256sum "$HUB" > "$HUB.sha256")

log "screenshot tool"
SHOT=mpy-screenshot-$REV
# shellcheck disable=SC2086
$CC $CFLAGS -Wall -Wextra -Werror -I"$SDKTARGETSYSROOT/usr/include/libdrm" -o "$DIST/$SHOT" \
    "$REPO/tools/mpy-screenshot/mpy-screenshot.c" $LDFLAGS -ldrm -lz
(cd "$DIST" && sha256sum "$SHOT" > "$SHOT.sha256")
log "done"
echo "$DIST/$OUT"
echo "$DIST/$HUB"
echo "$DIST/$SHOT"
