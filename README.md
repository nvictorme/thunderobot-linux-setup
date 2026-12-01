# Thunderobot Zero Air 15 — Linux Setup

Linux hotkeys, keyboard backlight, hardware **`Fn+Esc` Fn-Lock (with Esc LED)**, and **Copilot → Right Ctrl** remapping for the **Thunderobot Zero Air 15** (Clevo `L55JNX-HL` chassis).

## What This Fixes

Under the hood, the Thunderobot Zero Air 15 is built on a Clevo DCHU chassis exposing the `CLV0001` ACPI bridge (`\_SB.DCHU`). Out of the box on Linux:

1. **Fn hotkeys & keyboard backlight** don't respond because System76's `clevo_acpi` driver only binds to a System76 DMI allowlist.
2. **`Fn+Esc` (Fn-Lock + Esc LED)** emits ACPI event `0x25` and expects the OS driver to toggle hardware EC register `B2E9` bit 5 via DCHU `PK04` (`0x19`).
3. **Right Ctrl** is replaced by a Windows 11 Copilot key that sends the hardware macro `Left Shift + Left Super + F23`.

This repository provides:
- **`clevo-acpi-thunderobot`** — a standalone DKMS kernel module (derived from System76's GPL-2.0-or-later `clevo-acpi` driver) that binds to `THUNDEROBOT` / `ZERO Air15`, enables EC hotkey notifications, exposes `/sys/class/leds/clevo-acpi::kbd_backlight`, wires **`Fn+Esc`** (`0x25`) to hardware Fn-Lock + the Esc LED, exposes `/sys/bus/platform/devices/CLV0001:00/fn_lock`, and restores Fn-Lock across suspend/resume.
- **`keyd` configuration** — remaps the Copilot key macro (`leftshift+leftmeta+f23`) to `rightcontrol` system-wide (works on Wayland, COSMIC, GNOME, KDE, and X11).

## Tested Hardware & OS

- **Laptop:** Thunderobot Zero Air 15 (`sys_vendor: THUNDEROBOT`, `product_name: ZERO Air15`, `board_name: L55JNX-HL`)
- **OS:** Pop!_OS 26.04 LTS (COSMIC / Wayland)
- **Kernel:** Linux `7.2.15-76070215-generic` (with DKMS + Secure Boot MOK signing)

> Should work on any Ubuntu/Debian-based distro with kernel headers and `dkms` installed. Other Clevo `CLV0001` Thunderobot models can be added via the DMI table in `clevo-acpi-thunderobot/clevo-acpi-thunderobot.c`.

## Quick Install

```bash
git clone <your-repo-url>
cd thunderobot-linux-setup
sudo ./install.sh
```

What `install.sh` does:
1. Installs `keyd` from apt, deploys `/etc/keyd/default.conf` (backing up any existing file), and enables `keyd.service`.
2. Installs and builds `clevo-acpi-thunderobot/0.1.0` via DKMS (`AUTOINSTALL="yes"`, so it rebuilds automatically on kernel updates).
3. Blacklists stock `clevo_acpi` in `/etc/modprobe.d/clevo-acpi-thunderobot.conf` to avoid conflicts with `system76-dkms`, and loads `clevo-acpi-thunderobot`.
4. Prints verification output for the loaded module, `dmesg`, keyboard backlight LED, input device, and `keyd`.

## Usage

- **Toggle Fn-Lock & Esc LED:** Press **`Fn+Esc`**, or control it via sysfs:
  ```bash
  # Check current state (0 = off, 1 = on)
  cat /sys/bus/platform/devices/CLV0001:00/fn_lock

  # Enable / disable manually
  echo 1 | sudo tee /sys/bus/platform/devices/CLV0001:00/fn_lock
  echo 0 | sudo tee /sys/bus/platform/devices/CLV0001:00/fn_lock
  ```
- **Keyboard backlight:** Controlled via Fn hotkeys or `/sys/class/leds/clevo-acpi::kbd_backlight/brightness`.
- **Right Ctrl:** Press the Copilot key as a normal Right Ctrl key.

## Updating the Driver After Local Edits

If you edit `clevo-acpi-thunderobot/clevo-acpi-thunderobot.c` (for example, to map additional Fn keys or add another DMI model), rebuild and reload with:

```bash
sudo ./reload-driver.sh
```

## Troubleshooting

- **Unmapped Fn keys:** Watch kernel logs while pressing the key:
  ```bash
  sudo dmesg -w | grep -i clevo
  ```
  Any unmapped key logs `unknown key event: 0x...`, which can be added to `clevo_keymap` in `clevo-acpi-thunderobot/clevo-acpi-thunderobot.c`.
- **Copilot key not remapped:** Check what sequence your keyboard emits:
  ```bash
  sudo keyd.rvaiya monitor   # or: sudo keyd monitor (on non-Debian/Ubuntu distros)
  ```
- **Inspecting ACPI tables on another model:** Run `sudo ./dump-acpi.sh` (requires `acpica-tools`) to decompile your DSDT/SSDT tables into `acpi-dump/` (gitignored).

## Uninstall

```bash
sudo ./uninstall.sh
```

## Credits & License

- `clevo-acpi-thunderobot.c` is derived from System76's `clevo-acpi.c` (`system76-dkms`), licensed under **GPL-2.0-or-later**.
- Right Ctrl remapping uses [`keyd`](https://github.com/rvaiya/keyd).
