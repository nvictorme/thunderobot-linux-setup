#!/usr/bin/env bash
set -euo pipefail

PKG_NAME="clevo-acpi-thunderobot"
PKG_VER="0.1.0"

if [[ $EUID -ne 0 ]]; then
  echo "Please run with sudo: sudo $0"
  exit 1
fi

echo "==> Unloading and removing ${PKG_NAME}..."
modprobe -r clevo-acpi-thunderobot 2>/dev/null || true
rm -f /etc/modprobe.d/clevo-acpi-thunderobot.conf
dkms remove "${PKG_NAME}/${PKG_VER}" --all 2>/dev/null || true
rm -rf "/usr/src/${PKG_NAME}-${PKG_VER}"
modprobe clevo_acpi 2>/dev/null || true

echo "==> Stopping keyd..."
systemctl disable --now keyd 2>/dev/null || true

echo "Uninstall complete."
