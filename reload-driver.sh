#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_NAME="clevo-acpi-thunderobot"
PKG_VER="0.1.0"
SRC_DEST="/usr/src/${PKG_NAME}-${PKG_VER}"

if [[ $EUID -ne 0 ]]; then
  echo "Please run with sudo: sudo $0"
  exit 1
fi

modprobe -r clevo-acpi-thunderobot 2>/dev/null || true
if dkms status "${PKG_NAME}/${PKG_VER}" | grep -q "${PKG_NAME}"; then
  dkms remove "${PKG_NAME}/${PKG_VER}" --all || true
fi
rm -rf "${SRC_DEST}"
cp -r "${SCRIPT_DIR}/${PKG_NAME}" "${SRC_DEST}"
make -C "${SRC_DEST}" clean >/dev/null 2>&1 || true

dkms add -m "${PKG_NAME}" -v "${PKG_VER}"
dkms build -m "${PKG_NAME}" -v "${PKG_VER}"
dkms install -m "${PKG_NAME}" -v "${PKG_VER}"
modprobe clevo-acpi-thunderobot

ls -la /sys/bus/platform/devices/CLV0001:00/fn_lock 2>/dev/null || true
