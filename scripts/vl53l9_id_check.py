#!/usr/bin/env python3
"""vl53l9_id_check.py — verify the VL53L9 responds on the given I2C bus.

This is a lightweight, dependency-light bring-up check that goes one step
beyond `i2cdetect` (which only confirms an ACK on the address, not that the
device is actually the expected sensor). It performs a 16-bit-addressed
register read, which is the register access convention used by ST's
VL53Lx "CX"-family Time-of-Flight sensors (unlike the 8-bit register
addressing used by the older VL53L0X).

It intentionally does NOT replace ST's official Ultra Lite Driver (ULD) /
API — that is still required for actual ranging. This script only confirms
the I2C link (wiring, power, XSHUT, address) is solid before you build and
run ST's example application, per docs/bringup-guide.md.

Usage:
    python3 scripts/vl53l9_id_check.py --bus 1 --address 0x29

Requires: smbus2 (``pip3 install smbus2`` or run scripts/setup_i2c1.sh first).
"""
from __future__ import annotations

import argparse
import sys

# ST's VL53Lx CX-family sensors (VL53L5CX, VL53L7CX, and the VL53L9 family)
# expose a 16-bit "device ID" style register pair at 0x010F/0x0110 that can
# be read for a basic sanity check before running the full ULD driver.
# NOTE: this address is not officially published for the VL53L9 in ST's
# public datasheet at the time of writing; treat a successful *read*
# (no I/O error) as confirmation of the I2C link, and cross-check the
# returned byte(s) against ST's driver/datasheet for your specific part
# once you have it, rather than treating a specific value as gospel.
DEFAULT_ID_REGISTER = 0x010F


def read_register(bus_number: int, address: int, register: int, length: int = 2) -> bytes:
    from smbus2 import SMBus, i2c_msg

    with SMBus(bus_number) as bus:
        # 16-bit register address, MSB first, as used by ST's CX-family ToF sensors.
        write = i2c_msg.write(address, [(register >> 8) & 0xFF, register & 0xFF])
        read = i2c_msg.read(address, length)
        bus.i2c_rdwr(write, read)
        return bytes(read)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bus", type=int, default=1,
                        help="I2C bus number (default: 1, the 40-pin header bus)")
    parser.add_argument("--address", type=lambda x: int(x, 0), default=0x29,
                        help="7-bit I2C address of the sensor (default: 0x29)")
    parser.add_argument("--register", type=lambda x: int(x, 0), default=DEFAULT_ID_REGISTER,
                        help=f"16-bit register address to read (default: 0x{DEFAULT_ID_REGISTER:04X})")
    parser.add_argument("--length", type=int, default=2,
                        help="Number of bytes to read (default: 2)")
    args = parser.parse_args()

    try:
        data = read_register(args.bus, args.address, args.register, args.length)
    except ModuleNotFoundError:
        print("error: smbus2 is not installed. Run 'pip3 install smbus2' "
              "or scripts/setup_i2c1.sh first.", file=sys.stderr)
        return 2
    except FileNotFoundError:
        print(f"error: /dev/i2c-{args.bus} does not exist. Enable i2c-1 first "
              f"(see config/i2c1-config.txt.snippet) and reboot.", file=sys.stderr)
        return 2
    except OSError as exc:
        print(f"error: no response from device at 0x{args.address:02X} on "
              f"bus {args.bus}: {exc}. Check FFC wiring, power, and XSHUT.",
              file=sys.stderr)
        return 1

    hex_bytes = " ".join(f"0x{b:02X}" for b in data)
    print(f"OK: read {len(data)} byte(s) from register 0x{args.register:04X} "
          f"at address 0x{args.address:02X} on bus {args.bus}: {hex_bytes}")
    print("I2C link confirmed. Cross-check this value against ST's driver "
          "source/datasheet, then proceed to build and run ST's ULD example "
          "application against this same bus (see docs/bringup-guide.md).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
