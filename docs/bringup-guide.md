# VL53L9 Evaluation Board Bring-Up Guide (Raspberry Pi CM5 IO Board)

This guide walks through bringing up the VL53L9 evaluation board connected to a
Raspberry Pi CM5 IO board over an FFC (Flexible Flat Cable), so that the
hardware and I2C link are confirmed working before any hand-tracking /
gesture-recognition software is developed on top of it.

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

## Next steps

Once VL53L9 bring-up is verified (ranging data streams reliably), the next
phase — hand-tracking / WHO 7-step handwashing gesture detection — can begin
as a separate development effort (data acquisition service, gesture
segmentation pipeline, and step-classification logic).
