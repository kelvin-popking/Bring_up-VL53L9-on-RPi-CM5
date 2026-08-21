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
2. **Hand-tracking / gesture recognition** (future work) — build a data
   acquisition service, a gesture segmentation pipeline, and step-
   classification logic to detect each of the WHO's 7 handwashing steps.

## Getting started

Start with the [VL53L9 bring-up guide](docs/bringup-guide.md) to verify the
sensor hardware and I2C link before any application software is developed.
