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

echo "==> [1/4] Installing and configuring keyd (Copilot -> Right Ctrl)..."
apt-get update -qq
apt-get install -y keyd
mkdir -p /etc/keyd
if [[ -f /etc/keyd/default.conf ]]; then
  cp /etc/keyd/default.conf "/etc/keyd/default.conf.bak.$(date +%s)"
  echo "    Backed up existing /etc/keyd/default.conf"
fi
cp "${SCRIPT_DIR}/keyd-default.conf" /etc/keyd/default.conf
systemctl enable --now keyd
systemctl restart keyd

echo "==> [2/4] Installing ${PKG_NAME} DKMS module..."
if dkms status "${PKG_NAME}/${PKG_VER}" | grep -q "${PKG_NAME}"; then
  dkms remove "${PKG_NAME}/${PKG_VER}" --all || true
fi
rm -rf "${SRC_DEST}"
cp -r "${SCRIPT_DIR}/${PKG_NAME}" "${SRC_DEST}"
make -C "${SRC_DEST}" clean >/dev/null 2>&1 || true

dkms add -m "${PKG_NAME}" -v "${PKG_VER}"
dkms build -m "${PKG_NAME}" -v "${PKG_VER}"
dkms install -m "${PKG_NAME}" -v "${PKG_VER}"

echo "==> [3/4] Blacklisting stock clevo_acpi and loading ${PKG_NAME}..."
cat <<'EOF' > /etc/modprobe.d/clevo-acpi-thunderobot.conf
blacklist clevo_acpi
EOF

modprobe -r clevo_acpi 2>/dev/null || true
modprobe clevo-acpi-thunderobot

echo "==> [4/4] Verification:"
echo "--- Loaded module ---"
lsmod | grep -i clevo || true
echo "--- Kernel log ---"
dmesg | grep -i clevo | tail -n 10 || true
echo "--- Keyboard backlight LED ---"
ls -la /sys/class/leds/ | grep -i kbd || echo "(no kbd_backlight LED found)"
echo "--- Input device ---"
grep -A1 "Clevo ACPI hotkeys" /proc/bus/input/devices || echo "(no Clevo ACPI hotkeys input device found)"
echo "--- keyd service ---"
systemctl is-active keyd || true

echo ""
echo "Done! Try your Fn hotkeys and Right Ctrl (Copilot) key."
echo "If any Fn key still doesn't respond, run: sudo dmesg -w | grep -i clevo"
echo "If Right Ctrl doesn't respond, run: sudo keyd.rvaiya monitor"
