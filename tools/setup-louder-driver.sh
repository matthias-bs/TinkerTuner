#!/usr/bin/env bash
# Prepare the pinned TAS5805M driver for the Arduino CLI Louder build profile.
#
# The upstream ESP-IDF repository is not laid out as an Arduino library. Keep
# its checkout in .louder-driver-source for reference, and stage the required
# files in .louder-driver with an Arduino-compatible src/ layout and
# library.properties. Headers needed while compiling the driver are copied
# into src/ because Arduino's library builder searches that directory.
# A TinkerTuner patch makes driver initialization return errors and clean up.
# The staged library is generated; this script refuses to overwrite either
# directory so the upstream checkout and any local changes are preserved.

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
driver_dir="$repo_root/.louder-driver"
source_dir="$repo_root/.louder-driver-source"
driver_revision="6ba7abc1156a1be5154b01c6d6d8b2b755b690a3"

if [[ -e "$driver_dir" || -e "$source_dir" ]]; then
    printf 'A Louder driver directory already exists in %s\n' "$repo_root" >&2
    printf 'Remove it manually before running this setup again.\n' >&2
    exit 1
fi

git clone --filter=blob:none --no-checkout \
    https://github.com/sonocotta/esp32-tas5805m-dac.git "$source_dir"
git -C "$source_dir" checkout --detach "$driver_revision"

mkdir -p "$driver_dir/src"
cp -R "$source_dir/eq" "$driver_dir/eq"
cp -R "$source_dir/include" "$driver_dir/include"
cp -R "$source_dir/startup" "$driver_dir/startup"
cp "$source_dir/LICENSE" "$driver_dir/LICENSE"
cp "$source_dir/src/"*.c "$driver_dir/src/"
cp "$source_dir/include/tas5805m.h" "$driver_dir/src/tas5805m.h"
cp "$source_dir/include/tas5805m_cfg.h" "$driver_dir/src/tas5805m_cfg.h"
cp "$source_dir/include/tas5805m-math.h" "$driver_dir/src/tas5805m-math.h"

patch --directory="$driver_dir" --strip=1 --forward --batch \
    < "$repo_root/tools/patches/tas5805m-init-errors.patch"

cat > "$driver_dir/library.properties" <<'EOF'
name=ESP32TAS5805MDAC
version=0.0.0
author=sonocotta
maintainer=sonocotta
sentence=TAS5805M DAC driver for ESP32
paragraph=ESP-IDF TAS5805M driver packaged for Arduino CLI.
category=Signal Input/Output
url=https://github.com/sonocotta/esp32-tas5805m-dac
architectures=esp32
includes=tas5805m.h
EOF

printf 'Prepared TAS5805M Arduino library at %s\n' "$driver_dir"
printf 'Pinned upstream source is preserved at %s\n' "$source_dir"
printf 'Enable USE_ELECROW_LOUDER in src/RadioConfig.h, then build with:\n'
printf '  arduino-cli compile --profile m5stack-core2-louder .\n'
