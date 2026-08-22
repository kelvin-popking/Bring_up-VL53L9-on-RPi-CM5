# VL53L9 Evaluation Board Bring-Up Guide (Raspberry Pi CM5 IO Board)

This guide walks through bringing up the VL53L9 evaluation board connected to a
Raspberry Pi CM5 IO board over an FFC (Flexible Flat Cable), so that the
hardware and I2C link are confirmed working before any hand-tracking /
gesture-recognition software is developed on top of it.

## Progress log

| Step | Status | Notes |
|---|---|---|
| Enable I2C via `sudo raspi-config` → Interface Options → I2C, then reboot | ✅ Done | Standard approach for enabling the ARM I2C controller. |
| `sudo i2cdetect -y 1` shows the sensor at `0x29` | ✅ Done | This is the default 7-bit VL53L9 address, confirming FFC wiring, 3V3 power, and `XSHUT` (tied high) are all correct. **The sensor is successfully detected on `i2c-1`.** |
| Bring the sensor up on `/dev/i2c-10` via `config.txt` amendments | ❌ Not possible | See "Why `i2c-10` won't work for the VL53L9" below — `i2c-10`/`i2c-11` are camera-only I2C buses on RPi5/CM5 and cannot be repurposed for a non-camera I2C peripheral like the VL53L9. |

**Current status:** the VL53L9 is confirmed present and addressable on `i2c-1`.
Treat this as the working bring-up path and proceed with ST's software stack
against `/dev/i2c-1` (see [Next steps](#next-steps) below) rather than
continuing to pursue `i2c-10`.

## Step-by-step: bring the sensor up on `i2c-1`

This is the complete, i2c-1-only path (no camera overlays, no `i2c-10`
involved). Ready-to-use config and verification files are provided in this
repository under [`config/`](../config) and [`scripts/`](../scripts).

1. **Wire the FFC to the 40-pin header's I2C pins**, not a CAM/DISP
   connector: `SDA` → GPIO2 (physical pin 3), `SCL` → GPIO3 (physical pin 5),
   plus `3V3`, `GND`, and `XSHUT` tied high. See
   [Physical connection](#1-physical-connection-ffc-cable) below.
2. **Apply the config.txt snippet** in
   [`config/i2c1-config.txt.snippet`](../config/i2c1-config.txt.snippet),
   either manually or via the automated script in the next step. This only
   sets `dtparam=i2c_arm=on` (+ optional baudrate) — it does not touch any
   camera/`camN` overlay lines.
3. **Run the setup script** to install `i2c-tools`/`smbus2`, write the
   config, and add your user to the `i2c` group:
   ```bash
   sudo ./scripts/setup_i2c1.sh
   sudo reboot
   ```
4. **Confirm the bus and device exist:**
   ```bash
   ls /dev/i2c-1
   sudo i2cdetect -y 1   # expect 0x29 in the grid
   ```
5. **Confirm a real register read (not just an address ACK)** using the
   verification script:
   ```bash
   python3 scripts/vl53l9_id_check.py --bus 1 --address 0x29
   ```
   A successful run prints the bytes read back and confirms the I2C link
   (wiring, power, `XSHUT`) is solid — independent of ST's driver.
6. **Proceed to ST's software stack** (see
   [Get ST's software stack](#4-get-sts-software-stack) and
   [Build the driver/example](#5-build-the-driverexample-on-the-cm5) below),
   pointing it at `/dev/i2c-1`, to reach full ranging output.

If any step fails, see the [Troubleshooting checklist](#7-troubleshooting-checklist).

### Why `i2c-10` won't work for the VL53L9

On Raspberry Pi 5 / CM5, `i2c-10` and `i2c-11` are not general-purpose I2C
buses enabled by `dtparam=i2c_arm=on`. They are dedicated camera-control I2C
buses created by the RP1 I/O controller's camera subsystem (CFE/Unicam), one
per CSI camera connector (CAM0/DISP0 → `i2c-10`, CAM1/DISP1 → `i2c-11`). Those
buses are only instantiated when:

1. A recognized camera sensor device-tree overlay is loaded for that port
   (e.g. `dtoverlay=imx219,cam0`, `dtoverlay=ov5647,cam0`,
   `dtoverlay=imx708,cam1`), and
2. `camera_auto_detect=0` is set (mandatory on Compute Modules — CM4/CM5 never
   auto-detect cameras), and
3. On CAM1/DISP1, the physical jumper on J6 is fitted.

The VL53L9 is not a MIPI camera sensor and has no corresponding camera driver
overlay, so the kernel never creates the `/dev/i2c-10` node for it — no amount
of `config.txt` editing will bring it up. This is a mismatch of connector
purpose, not a wiring or power problem: the CAM/DISP FFC connectors carry a
special-purpose I2C bus gated by the camera driver stack, not a generic
exposed I2C bus like `i2c-1`.

The VL53L9 eval board's FFC connector happens to physically resemble a
MIPI-style flex cable and includes an `AP_CLK` pin, but electrically it only
needs `3V3`, `GND`, `SDA`, `SCL`, and `XSHUT` tied high — it was never designed
to be driven through the Pi's camera-sensor software path.

## 1. Physical connection (FFC cable)

1. Identify the FFC connector pinout on the VL53L9 eval board. It typically
   breaks out `VDD`, `GND`, `SDA`, `SCL`, and possibly `GPIO1`/`INT` and
   `XSHUT`/reset lines.
2. Confirm the CM5 IO board's target header. Use the board's dedicated
   I2C/GPIO expansion header (check silkscreen labeling), **not** the
   camera/display FFC connectors — those carry MIPI CSI/DSI signals, not I2C.
3. Match pin 1 orientation on both ends before seating the FFC cable. A
   reversed cable is the most common bring-up failure.
4. Power the eval board at its required voltage (check the VL53L9 datasheet —
   commonly 2.8V–3.3V). Do not tie it directly to the CM5's 5V rail.

## 2. Enable I2C on Raspberry Pi OS

```bash
sudo raspi-config
# Interface Options -> I2C -> Enable
sudo reboot
```

Alternatively, edit `/boot/firmware/config.txt` and add:

```
dtparam=i2c_arm=on
```

Or use the automated helper in this repo, which applies the same setting
(plus an optional 400 kHz baudrate bump) and installs the required tools in
one step — see [`scripts/setup_i2c1.sh`](../scripts/setup_i2c1.sh) and
[`config/i2c1-config.txt.snippet`](../config/i2c1-config.txt.snippet):

```bash
sudo ./scripts/setup_i2c1.sh
sudo reboot
```

## 3. Verify I2C bus and device detection

```bash
sudo apt update && sudo apt install -y i2c-tools

# List available I2C buses
i2cdetect -l

# Scan the bus the FFC is wired to (bus number depends on wiring;
# the CM5 IO board may expose multiple buses — check silkscreen/schematic)
sudo i2cdetect -y 1
```

Confirm the VL53L9's I2C address (default is usually `0x29` unless changed via
address-select pins) appears in the scan grid.

## 4. Get ST's software stack

1. Download ST's VL53L9 Ultra Lite Driver (ULD) / API package and the Linux
   user-space driver examples from ST's website (product page for the VL53L9
   family) — this requires accepting ST's software license.
2. Copy the driver sources into a working directory, e.g. `~/vl53l9_bringup/`.

## 5. Build the driver/example on the CM5

```bash
sudo apt install -y build-essential cmake git
```

Build the ST example application against the Linux I2C dev interface
(`/dev/i2c-1`, or whichever bus number was confirmed in step 3), following the
Makefile/CMakeLists provided in ST's package.

## 6. Run the bring-up test

```bash
sudo ./vl53l9_example   # name depends on ST's package
```

- Confirm the app reads the sensor ID/revision registers successfully and
  streams ranging/distance data.
- If using `XSHUT`/`INT` lines from the FFC, first request/export the
  corresponding GPIOs (`gpiod`/`libgpiod` or sysfs) before running ranging.

## 7. Troubleshooting checklist

| Symptom | Likely cause / fix |
|---|---|
| No device on `i2cdetect` scan | Check FFC orientation, power rail voltage, and that `XSHUT` is deasserted (held high) if wired. |
| I2C bus busy/errors | Check for pull-up resistors on the eval board, or add external 2.2–4.7 kΩ pull-ups if the CM5 IO board doesn't supply them. |
| Wrong address seen | Check address-select pin strapping on the eval board. |
| Sensor visible on `i2c-1` but never appears on `/dev/i2c-10` (or `i2c-11`), even after `config.txt` edits | `i2c-10`/`i2c-11` are camera-only I2C buses on RPi5/CM5, created only when a recognized camera sensor overlay (e.g. `dtoverlay=imx219,cam0`) is loaded with `camera_auto_detect=0`. The VL53L9 is not a camera sensor and has no such overlay, so this bus is never instantiated for it. Use `i2c-1` (or another general-purpose I2C bus) instead — see the [Progress log](#progress-log) above. |

## Next steps

Bring-up on `i2c-1` is verified (sensor detected at `0x29`). To reach the
"running a sample successfully" end-point:

1. **Confirm register-level read/write, not just address detection** by
   running [`scripts/vl53l9_id_check.py`](../scripts/vl53l9_id_check.py)
   (or `sudo i2cget -y 1 0x29 0x00 w` for a quick manual check) before
   moving to the full driver.
2. **Obtain ST's VL53L9 software stack** (Ultra Lite Driver / API and Linux
   user-space example code) and stage it in a working directory such as
   `~/vl53l9_bringup/`.
3. **Build the example application** on the CM5 (`build-essential`, `cmake`),
   pointing it explicitly at `/dev/i2c-1`.
4. **Run the bring-up example** and confirm it reads the sensor ID/revision
   registers and streams ranging/distance data reliably — this is the defined
   end-point for the hardware bring-up phase.
5. **For additional sensors** (e.g. multiple VL53L9 units for multi-angle
   gesture tracking), do not attempt to route them through `i2c-10`/`i2c-11`.
   Instead, sequence `XSHUT` lines on `i2c-1` (power up one sensor at a time
   and reassign its I2C address via ST's API) or add a second general-purpose
   bus via `dtoverlay=i2c-gpio` on spare GPIO pins.

Once VL53L9 bring-up is verified (ranging data streams reliably), the next
phase — hand-tracking / WHO 7-step handwashing gesture detection — can begin
as a separate development effort (data acquisition service, gesture
segmentation pipeline, and step-classification logic).
