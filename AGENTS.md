# AGENTS.md

Guide for AI coding agents working on this repository.

## Project Overview

This repo provides Linux hardware integration for the **Thunderobot Zero Air 15** (Clevo `L55JNX-HL` OEM chassis):

- `clevo-acpi-thunderobot/` — Out-of-tree DKMS Linux kernel module derived from System76's `clevo-acpi.c` (`GPL-2.0-or-later`).
- `keyd-default.conf` — `keyd` keymap remapping the Windows 11 Copilot key macro (`leftshift+leftmeta+f23`) to `rightcontrol`.
- `install.sh` — Full setup (installs `keyd`, installs DKMS module, blacklists stock `clevo_acpi`, loads driver, verifies).
- `reload-driver.sh` — Fast DKMS rebuild + reload loop for kernel module development.
- `uninstall.sh` — Cleanly removes the DKMS module, blacklist, and disables `keyd`.
- `dump-acpi.sh` — Helper to dump and decompile host DSDT/SSDT tables into `acpi-dump/` (gitignored; never commit `acpi-dump/`).

## Hardware & ACPI Protocol Notes (CLV0001 / DCHU)

Verified directly from the Thunderobot Zero Air 15 (`L55JNX-HL`) DSDT:

- **DMI identifiers:**
  - `DMI_SYS_VENDOR`: `"THUNDEROBOT"`
  - `DMI_PRODUCT_NAME`: `"ZERO Air15"`
  - `DMI_BOARD_NAME`: `"L55JNX-HL"`
- **ACPI device:** `CLV0001` (`\_SB.DCHU`), `_DSM` UUID `93f224e4-fbdc-4bbf-add6-db71bdc0afad`.
- **Enable hotkey notifications:** `SCMD` function `0x46` (`arg=0`) sets `HKDR=1` so the EC dispatches ACPI Notify events via `NEVT`.
- **Hardware Fn-Lock + Esc LED:**
  - Hotkey event: pressing `Fn+Esc` triggers EC `0xFB` → `NEVT(0x25, 0x25)` → `event == 0x25` in `clevo_acpi_notify()`.
  - Read state: `_DSM` function `0x04` (`PK04`), 256-byte buffer with `buf[0] = 0x18`. Returns a buffer where `out[0] == 1` means `B2E9 & 0x20` is set (Fn-Lock ON, Esc LED lit) and `out[0] == 2` means OFF.
  - Write state: `_DSM` function `0x04` (`PK04`), 256-byte buffer with `buf[0] = 0x19`, `buf[1] = 1` (enable) or `2` (disable). Leave `buf[2]` and `buf[3]` as `0` so `ECKS` bits 4 and 3 are untouched.
- **Keyboard backlight:**
  - Type query via `_DSM` function `0x0d` (`buf[0x0f] == 1` for white-only, else RGB).
  - Registered as `/sys/class/leds/clevo-acpi::kbd_backlight`.

## Development & Verification Guidelines

### Compile-testing the kernel module (no root required)
```bash
make -C clevo-acpi-thunderobot
make -C clevo-acpi-thunderobot clean
```
Always use `$(CURDIR)` (not `$(PWD)`) in `Makefile` so `make -C` and DKMS builds both resolve the module directory accurately.

### Packaging & distro quirks
- Keep the module named `clevo-acpi-thunderobot` (distinct from Pop!_OS's `system76-dkms` `clevo-acpi`) and blacklist `clevo_acpi` in `/etc/modprobe.d/clevo-acpi-thunderobot.conf` so apt upgrades of `system76-dkms` never conflict.
- On Debian/Ubuntu 26.04+, the `keyd` binary is installed as `/usr/bin/keyd.rvaiya` and `keyd.service` uses `Type=simple` — prefer `systemctl restart keyd` over immediately invoking `keyd.rvaiya reload` (which can race with socket creation).
- Do not commit `acpi-dump/` or compiled kernel objects (`*.ko`, `*.o`, `*.mod*`, `Module.symvers`).

### Adding new hotkeys or models
- **New Fn keys:** Add entries to `clevo_keymap[]` (and handle hardware side-effects in `clevo_acpi_notify()` if needed) in `clevo-acpi-thunderobot/clevo-acpi-thunderobot.c`.
- **New models:** Add a `DMI_MATCH` entry to `system76_dmi_table[]` in `clevo-acpi-thunderobot/clevo-acpi-thunderobot.c` and document the tested DMI strings in `README.md`.
- Keep all scripts portable using `SCRIPT_DIR` relative paths — never hardcode user home paths.
