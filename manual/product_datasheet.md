# Product Datasheet

## Camera Shutter Latency Measure Tool (NEXTA)

A GNSS-disciplined LED timing reference for measuring camera shutter latency, exposure timing bias, and rolling-shutter
row readout delay at sub-millisecond resolution. Based on the New EXposure Timing Analyser (NEXTA) presented in Kamiński
et al. (2023), [arXiv:2301.06378](https://arxiv.org/abs/2301.06378).

![NEXTA block diagram](diagrams/block_diagram.png)

## Description

The device displays UTC time as five analogue digits (1 s, 0.1 s, 0.01 s, 1 ms, 0.1 ms) on a 20-LED bar, each digit
encoded across four LEDs. The display is driven by an Arduino Due micro-controller synchronised to a u-blox NEO-7M GNSS
receiver. Each GNSS pulse (reconfigured to PP10S — one pulse per 10 seconds) triggers a 10 kHz LED blink sequence for 10
seconds. The bar is imaged by the camera under test and compared against the camera's internal timestamp (e.g. FITS
header), yielding the camera's time-bias and row readout delay.

This version uses a custom PCB shield in place of hand-wired protoboard, improving reproducibility and ease of assembly.

## Key Specifications

| Parameter                 | Value                                                          |
| ------------------------- | -------------------------------------------------------------- |
| Timing accuracy           | 0.1 ms (100 µs)                                                |
| Time base                 | GNSS-disciplined, PP10S (UTC)                                  |
| GNSS module               | u-blox NEO-7M GPS, L1 (with battery for leap-second retention) |
| Antenna                   | Active GPS L1 patch, 1575.42 MHz ±3 MHz, 28 dB LNA, SMA        |
| Micro-controller          | Arduino Due — 84 MHz 32-bit ARM (Atmel SAM3X)                  |
| Display                   | 20-LED bar, 5 analogue UTC digits (4 LEDs/digit)               |
| Digit range               | 1 s, 0.1 s, 0.01 s, 1 ms, 0.1 ms                               |
| Main loop latency         | < 57 µs (LED update), highest-frequency digits set first       |
| Arduino clock-drift limit | 10 µs/s (configurable in firmware)                             |
| Drift calibration         | Measured vs. GNSS at each startup (optional correction)        |
| Power                     | 5 V via USB, or 12 V                                           |
| GNSS lock time (typ.)     | ~10 minutes                                                    |
| Firmware                  | `NEXTA.ino`, Arduino IDE 1.8.19, Arduino SAM Boards 1.6.12     |
| Firmware license          | CC BY-SA 4.0                                                   |
| PCB                       | Custom shield (KiCad), gerbers available (rev v2.1.0)          |

## Bill of Materials (custom PCB shield assembly)

| Part          | Description                                         | Qty   |
| ------------- | --------------------------------------------------- | ----- |
| Arduino Due   | A000062, 84 MHz ARM controller board                | 1     |
| GNSS module   | u-blox NEO-7M with battery                          | 1     |
| GPS antenna   | Active GPS L1 patch, 1575.42 ±3 MHz, 28 dB LNA, SMA | 1     |
| LED bar       | LiteOn LTA-1000G (10-LED bar)                       | 2     |
| Resistor      | 0805 1 kΩ (LED current limit)                       | 20    |
| Male headers  | 0.1" stackable, Arduino-shield mating               | 1 set |
| Female header | 0.1" right-angle, GPS module mating                 | 1     |
| PCB           | Custom shield, manufactured from supplied gerbers   | 1     |

## Applications

- Shutter / exposure timing-bias measurement for astronomical cameras.
- Stellar occultation by asteroids — characterising recording hardware.
- LEO artificial-satellite astrometry — sub-ms image timing verification.
- Rolling-shutter row readout delay measurement (CMOS sensors).
- Validation of external GNSS image-timing devices and VTI inserters.

## Operating Principle

1. Achieve GNSS lock (≈ 10 min); the device self-calibrates Arduino clock drift.
2. On each PP10S pulse, the 20-LED bar blinks at 10 kHz for 10 s, displaying UTC time as five analogue digits.
3. The camera under test images the bar with a short exposure.
4. Decoded NEXTA visual time is compared with the camera's recorded timestamp; the difference is the camera time-bias.
5. For rolling-shutter sensors, vertical position of LED transitions in the image yields the per-row readout delay.

## Reference

K. Kamiński, C. Weber, A. Marciniak, M. Żołnowski, M. Gędek, "Reaching sub-millisecond accuracy in stellar occultations
and artificial satellites tracking," Jan 2023. https://arxiv.org/abs/2301.06378

Schematics, BOM, firmware, and design files: https://github.com/bluthen/exposure_timing
