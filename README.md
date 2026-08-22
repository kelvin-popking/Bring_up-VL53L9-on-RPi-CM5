# Bring_up-VL53L9-on-RPi-CM5

Hardware bring-up and software development for the ST VL53L9 evaluation board
connected to a Raspberry Pi CM5 IO board via FFC, with the eventual goal of
tracking hand movement/gestures to determine the WHO 7-step handwashing
technique.

## Project phases

1. **Hardware bring-up** — connect the VL53L9 eval board to the CM5 IO board
   over I2C (via FFC) and confirm ranging data can be read. See
   [`docs/bringup-guide.md`](docs/bringup-guide.md) for the full step-by-step
   guide.
   - Status: the sensor is confirmed detected at address `0x29` on `i2c-1`
     (the standard GPIO-header I2C bus). Next up is running ST's driver
     example to confirm ranging data streams — see the guide's
     [progress log](docs/bringup-guide.md#progress-log) and
     [next steps](docs/bringup-guide.md#next-steps).
2. **Hand-tracking / gesture recognition** (future work) — build a data
   acquisition service, a gesture segmentation pipeline, and step-
   classification logic to detect each of the WHO's 7 handwashing steps.

## Getting started

Start with the [VL53L9 bring-up guide](docs/bringup-guide.md) to verify the
sensor hardware and I2C link before any application software is developed.

Ready-to-use bring-up assets are provided for the `i2c-1` (40-pin header)
path:

- [`config/i2c1-config.txt.snippet`](config/i2c1-config.txt.snippet) — the
  exact `config.txt` lines needed to enable `i2c-1` (no camera overlays
  required).
- [`scripts/setup_i2c1.sh`](scripts/setup_i2c1.sh) — installs `i2c-tools`
  and `smbus2`, applies the config snippet, and adds your user to the `i2c`
  group.
- [`scripts/vl53l9_id_check.py`](scripts/vl53l9_id_check.py) — verifies the
  sensor responds to a register read on `i2c-1` (beyond a plain
  `i2cdetect` ACK).
