#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${SCRIPT_DIR}/acpi-dump"
mkdir -p "$OUT"
cp /sys/firmware/acpi/tables/DSDT /sys/firmware/acpi/tables/SSDT* "$OUT/"
chown -R "${SUDO_USER:-$USER}:${SUDO_USER:-$USER}" "$OUT"
cd "$OUT"
iasl -d DSDT SSDT* >/dev/null 2>&1 || true
ls -la "$OUT"/*.dsl
