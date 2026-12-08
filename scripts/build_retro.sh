#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Build the games frontend (mpy-retro) and its libretro cores for the STM32MP1 boards: the C64
# core of cores/c64, and the cores a local file lists.
#
#   scripts/build_retro.sh
#
# Local cores: scripts/retro/local/cores.txt (not in the repository), one per line:
#   NAME REPOSITORY COMMIT FOLDER-OF-ITS-LIBRETRO-MAKEFILE PLATFORM
# Each is fetched at its commit and built with the board's SDK; its sources stay in work/ under
# their own licenses, never in this repository. Patches scripts/retro/local/NAME-*.patch are
# applied once. Outputs in dist/retro/: mpy-retro and cores/NAME_libretro.so, which
# scripts/deploy.sh installs when present.
#
# Environment: WORK_DIR, SDK_DIR as for scripts/build_mp135.sh; JOBS (default: nproc).
set -euo pipefail

SDK_RELEASE=openstlinux-6.6-yocto-scarthgap-mpu-v26.06.10

log() { printf '\n== %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

REPO=$(cd "$(dirname "$0")/.." && pwd)
LOCAL=$REPO/scripts/retro/local
# name, repository, commit, folder of its libretro Makefile, its platform
CORES=()
if [[ -f $LOCAL/cores.txt ]]; then
    while read -r line; do
        [[ -z $line || $line == \#* ]] || CORES+=("$line")
    done < "$LOCAL/cores.txt"
fi
WORK_DIR=${WORK_DIR:-$REPO/work}
SDK_DIR=${SDK_DIR:-$WORK_DIR/sdk/$SDK_RELEASE}
JOBS=${JOBS:-$(nproc)}
ENV_SETUP=$SDK_DIR/environment-setup-cortexa7t2hf-neon-vfpv4-ostl-linux-gnueabi
[[ -f $ENV_SETUP ]] || die "no SDK environment in $SDK_DIR; install the Developer Package SDK"
unset LD_LIBRARY_PATH
set +u
# shellcheck disable=SC1090
source "$ENV_SETUP"
set -u

OUT=$REPO/dist/retro
mkdir -p "$OUT/cores" "$WORK_DIR/retro"
LIBRETRO_H=$REPO/tools/mpy-retro   # libretro.h (MIT), the frontend's and the C64 core's API

for entry in "${CORES[@]}"; do
    read -r name url commit folder platform <<<"$entry"
    log "core $name"
    src=$WORK_DIR/retro/$name
    [[ -d $src/.git ]] || git clone -q --filter=blob:none "$url" "$src"
    git -C "$src" fetch -q --depth 1 origin "$commit" 2>/dev/null || true
    git -C "$src" checkout -q "$commit"
    # Our changes (scripts/retro/local/NAME-*.patch), in order on the pristine sources at every
    # build: patches may touch the same lines, so none is undone or checked on its own.
    git -C "$src" checkout -q -- .
    for patch in "$LOCAL"/"$name"-*.patch; do
        [[ -f $patch ]] || continue
        log "patch $(basename "$patch")"
        git -C "$src" apply "$patch" || die "patch does not apply: $patch"
    done
    make -C "$src/$folder" platform="$platform" clean >/dev/null 2>&1 || true
    make -C "$src/$folder" platform="$platform" CC="$CC" CXX="$CXX" -j"$JOBS" >/dev/null
    # Without the debugging symbols: a core can shrink to a third of its size.
    "${CROSS_COMPILE}strip" --strip-unneeded -o "$OUT/cores/${name}_libretro.so" "$src/$folder/${name}_libretro.so"
done

log "core c64 (cores/c64, in this repository)"
# shellcheck disable=SC2086
$CC $CFLAGS -O2 -fPIC -shared -std=gnu11 -Wall -Wextra -Werror -I"$LIBRETRO_H" -I"$REPO/cores/c64" \
    -o "$OUT/cores/c64_libretro.so" "$REPO/cores/c64/libretro.c" "$REPO"/cores/c64/core/{c64,c1541,crt,sid,vic_render}.c \
    $LDFLAGS -Wl,--no-undefined -lm

log "frontend"
# shellcheck disable=SC2086
$CC $CFLAGS -O2 -Wall -Wextra -Werror -I"$LIBRETRO_H" -I"$SDKTARGETSYSROOT/usr/include/libdrm" \
    -o "$OUT/mpy-retro" "$REPO/tools/mpy-retro/mpy-retro.c" $LDFLAGS -ldrm -lasound -ldl -lpthread -lm
(cd "$OUT" && sha256sum mpy-retro cores/*.so > SHA256SUMS)
log "done"
ls -l "$OUT" "$OUT/cores"
