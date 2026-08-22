#!/usr/bin/env bash
#
# setup_i2c1.sh — Enable and verify the standard i2c-1 bus on Raspberry Pi
# OS (CM5 IO board) for the VL53L9 evaluation board bring-up.
#
# This automates the steps in docs/bringup-guide.md so the VL53L9 can be
# brought up on /dev/i2c-1 (the 40-pin header bus), as opposed to the
# camera-only i2c-10/i2c-11 buses which do not apply to this sensor.
#
# Usage:
#   ./scripts/setup_i2c1.sh [--baudrate 400000] [--bus 1] [--address 0x29]
#
# The script is idempotent: it can be re-run safely.

set -euo pipefail

BUS=1
ADDRESS=0x29
BAUDRATE=400000
CONFIG_FILE="/boot/firmware/config.txt"

usage() {
  cat <<EOF
Usage: $0 [--bus N] [--address 0xNN] [--baudrate HZ] [--config-file PATH]

  --bus N            I2C bus number to enable/scan (default: ${BUS})
  --address 0xNN      Expected VL53L9 I2C address (default: ${ADDRESS})
  --baudrate HZ        I2C clock speed to configure (default: ${BAUDRATE})
  --config-file PATH  Path to Raspberry Pi OS config.txt
                       (default: ${CONFIG_FILE})
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --bus) BUS="$2"; shift 2 ;;
    --address) ADDRESS="$2"; shift 2 ;;
    --baudrate) BAUDRATE="$2"; shift 2 ;;
    --config-file) CONFIG_FILE="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 1 ;;
  esac
done

if [[ $EUID -ne 0 ]]; then
  echo "This script must be run with sudo/root (it edits ${CONFIG_FILE}" \
       "and installs packages)." >&2
  exit 1
fi

echo "==> Installing i2c-tools (and python3-smbus2 for the verification script)"
apt-get update -y
apt-get install -y i2c-tools python3-pip
if ! pip3 install --break-system-packages smbus2; then
  echo "    --break-system-packages not supported by this pip; retrying without it"
  pip3 install smbus2
fi

if [[ ! -f "$CONFIG_FILE" ]]; then
  echo "Config file ${CONFIG_FILE} not found. Adjust --config-file for your" \
       "OS image (older Raspberry Pi OS releases use /boot/config.txt)." >&2
  exit 1
fi

echo "==> Backing up ${CONFIG_FILE} to ${CONFIG_FILE}.bak"
cp -n "$CONFIG_FILE" "${CONFIG_FILE}.bak" || true

add_dtparam() {
  local name="$1" value="$2"
  local pattern="^[[:space:]]*#?[[:space:]]*dtparam=${name}=.*"
  local line="dtparam=${name}=${value}"
  if grep -qE "$pattern" "$CONFIG_FILE"; then
    sed -i -E "s|${pattern}|${line}|" "$CONFIG_FILE"
  else
    echo "$line" >> "$CONFIG_FILE"
  fi
}

echo "==> Ensuring dtparam=i2c_arm=on and baudrate=${BAUDRATE} in ${CONFIG_FILE}"
add_dtparam "i2c_arm" "on"
add_dtparam "i2c_arm_baudrate" "${BAUDRATE}"

echo "==> Adding current user to the 'i2c' group (so non-root tools can access /dev/i2c-${BUS})"
if [[ -n "${SUDO_USER:-}" ]]; then
  usermod -aG i2c "${SUDO_USER}"
  echo "    Added ${SUDO_USER} to the i2c group. Log out/in (or reboot) for it to take effect."
fi

cat <<EOF

==> Configuration written. A reboot is required for dtparam changes to apply.
    Run:  sudo reboot

After reboot, verify with:
    ls /dev/i2c-${BUS}
    sudo i2cdetect -y ${BUS}
    python3 scripts/vl53l9_id_check.py --bus ${BUS} --address ${ADDRESS}

If /dev/i2c-${BUS} is missing after reboot, re-check that ${CONFIG_FILE}
was written to the boot partition actually used by the CM5 (it may be
mounted read-only or overridden by a device-tree overlay applied elsewhere).
EOF
