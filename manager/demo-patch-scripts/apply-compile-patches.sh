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

# The simulated EV (Ev15118) requests no more DC current than the EVSE offers (DIN 70121, ISO 15118-2),
# so OCPP charging profiles reduce the EV's target current, not only the delivered current
git -C /ext/source apply /tmp/demo-patches/ev15118-follow-evse-limits.patch
grep -q 'limit_dc_target_current' /ext/source/lib/everest/iso15118/src/iso15118/ev/din/state/current_demand.cpp
