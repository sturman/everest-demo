#!/bin/bash
set -euo pipefail

echo "Applying compile-time patches"

COMPILE_SCRIPT=/ext/scripts/compile.sh

# 2026.10.0: departure time is merged upstream (2025.12); single-phase is an AC-demo change, not applied

# build-script-hack.patch no longer applies to the 2026.10 compile.sh (more cmake flags were
# appended after -DEVEREST_ENABLE_COMPILE_WARNINGS=ON), so add the module exclusion with sed instead
sed -i 's/-DEVEREST_ENABLE_COMPILE_WARNINGS=ON/-DEVEREST_ENABLE_COMPILE_WARNINGS=ON \\\n    -DEVEREST_EXCLUDE_MODULES="Linux_Systemd_Rauc"/' "${COMPILE_SCRIPT}"

# Skip unit tests to shorten the image build
sed -i 's/-DBUILD_TESTING=ON/-DBUILD_TESTING=OFF/' "${COMPILE_SCRIPT}"

# Fail the image build if upstream changed compile.sh and an edit did not land
grep -q -- '-DEVEREST_EXCLUDE_MODULES="Linux_Systemd_Rauc"' "${COMPILE_SCRIPT}"
grep -q -- '-DBUILD_TESTING=OFF' "${COMPILE_SCRIPT}"
