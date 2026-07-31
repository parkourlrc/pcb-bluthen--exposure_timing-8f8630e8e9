# Technical Manual / Specification

## Camera Shutter Latency Measure Tool (NEXTA)

![NEXTA block diagram](diagrams/block_diagram.png)

## 1. Overview

NEXTA is a GNSS-disciplined LED timing reference used to measure camera shutter latency, exposure timing bias, and CMOS
rolling-shutter row readout delay with 0.1 ms (100 µs) resolution. It is based on the New EXposure Timing Analyser
described in Kamiński et al. (2023), arXiv:2301.06378. This variant replaces the original hand-wired protoboard with a
custom PCB shield for repeatable assembly.

### Operating principle

A u-blox NEO-7M GNSS receiver is reconfigured to emit a PP10S pulse (one pulse per 10 seconds) locked to UTC. Each pulse
triggers the Arduino Due firmware to drive a 20-LED bar at 10 kHz for 10 seconds. The bar encodes the current UTC time
as **five analogue digits** — 1 s, 0.1 s, 0.01 s, 1 ms, 0.1 ms — each digit using four LEDs. The LED pattern is decoded
visually or photometrically from images taken by the camera under test and compared with the camera's recorded timestamp
to derive the time-bias.

### Digit decoding (per digit, 4 LEDs)

| Digit value | LEDs ON                        |
| ----------- | ------------------------------ |
| 0           | none                           |
| 1–4         | single LED at position = value |
| 5–7         | two adjacent LEDs              |
| 8           | three LEDs                     |
| 9           | four LEDs                      |

This scheme is valid for all five sections (Fig. 5 of the reference paper).

## 2. Hardware

| Subsystem     | Component                                           | Notes                                  |
| ------------- | --------------------------------------------------- | -------------------------------------- |
| Controller    | Arduino Due (A000062)                               | 84 MHz 32-bit ARM SAM3X                |
| GNSS          | u-blox NEO-7M module                                | With battery (leap-second retention)   |
| Antenna       | Active GPS L1 patch, 1575.42 ±3 MHz, 28 dB LNA, SMA | Outdoor rated antenna                  |
| Display       | 20-LED bar (2 × LTA-1000G)                          | 5 digits × 4 LEDs                      |
| Current limit | 20 × 1 kΩ 0805                                      | One resistor per LED                   |
| Interconnect  | Custom PCB shield                                   | Replaces protoboard; KiCad, rev v2.1.0 |
| Power         | 5 V USB or 12 V                                     |                                        |

> Note: An Arduino Mega (16 MHz 8-bit) is insufficient for 0.1 ms resolution; the Arduino Due is required.

### Electrical connections

| Signal      | Arduino Due pin         | Destination                      |
| ----------- | ----------------------- | -------------------------------- |
| GNSS serial | Serial1 (RX1/TX1)       | NEO-7M RX/TX                     |
| GNSS PP10S  | D3 (external interrupt) | NEO-7M TIMEPULSE                 |
| GNSS power  | 3V3                     | NEO-7M VCC (3.3 V modules)       |
| LED bar     | D22–D41 (20 pins)       | 20 LEDs via 1 kΩ resistors       |
| Diagnostic  | D12                     | Loop-timing probe (oscilloscope) |

LED-to-digit mapping (four LEDs per digit, low → high frequency):

| Digit  | Pins    | Weight |
| ------ | ------- | ------ |
| 1 s    | D38–D41 | 1 s    |
| 0.1 s  | D34–D37 | 0.1 s  |
| 0.01 s | D30–D33 | 10 ms  |
| 1 ms   | D26–D29 | 1 ms   |
| 0.1 ms | D22–D25 | 0.1 ms |

The firmware sets the highest-frequency (0.1 ms) digit first within ~18 µs of loop entry, so overall display latency
stays well below the 100 µs resolution.

## 3. Firmware

- File: `hardware/firmware/NEXTA/NEXTA.ino` (2024-01-08, author K. Kamiński).
- Built with Arduino IDE 1.8.19 and Arduino SAM Boards package 1.6.12.
- License: **CC BY-SA 4.0**.

### NEO-7M configuration (UBX protocol)

At startup the firmware sends UBX commands to the GNSS module:

1. UART speed set to 57600 baud.
2. Measurement rate set to 0.1 Hz (10000 ms).
3. SBAS disabled.
4. All NMEA output messages disabled (GLL, GSA, GSV, RMC, VTG, GGA).
5. TIMEPULSE2 disabled; TIMEPULSE configured for **PP10S, UTC time base**.
6. Leap-second validity checked via `NAV-TIMEUTC`; operation blocks until valid.

### Real-time loop

- The PP10S pulse triggers an interrupt (`GPStick`) that captures `micros()`.
- The main loop computes `delta_us` = elapsed time since last accepted pulse in units of 100 µs, then drives the five
  digits from the 0.1 ms digit first.
- Impulse validity filter: only pulses arriving 9.99–10.01 s after the previous accepted pulse are accepted, reducing
  false triggers from EMI.
- Optional `correct_drift` (enabled by default) applies the measured Arduino oscillator drift correction to `delta_us`.
- Measured loop execution: < 57 µs when changing LED state, < 3 µs when no change is required.

### Compile-time configuration

| Define                | Default | Purpose                                        |
| --------------------- | ------- | ---------------------------------------------- |
| `correct_drift`       | defined | Apply Arduino clock-drift correction           |
| `GPS_wait_for_fix`    | 1       | Wait for GNSS fix at startup                   |
| `GPS_wait_for_drift`  | 1       | Measure oscillator drift at startup            |
| `Arduino_drift_limit` | 10      | Max acceptable drift (µs/s); halts if exceeded |
| `GPS_pps`             | 3       | Interrupt pin for GNSS pulse                   |

## 4. Startup sequence and status codes

At power-on the device runs through a fixed sequence, indicated by impossible LED combinations (combinations never shown
during normal operation):

| Stage                                         | Indication                                                  |
| --------------------------------------------- | ----------------------------------------------------------- |
| Setup begin                                   | 4 LEDs ON (D35, D37, D39, D41)                              |
| Waiting for GNSS fix                          | 5 LEDs ON                                                   |
| Measuring Arduino clock drift                 | 6 LEDs ON                                                   |
| Setup complete, running                       | 7 LEDs ON                                                   |
| Drift exceeds limit                           | 2 LEDs ON (a1s, c1s) — device halts; reboot to retry        |
| GNSS signal lost (> 10 s without valid pulse) | error pattern (alternating LEDs)                            |
| No pulse received yet (idle)                  | 3 LEDs ON (a1s, c1s, a0.1s) — never shown during normal run |

## 5. Operating procedure

1. Mount the NEXTA bar squarely in front of the camera under test, in focus.
2. Power the device (5 V USB or 12 V). Wait for GNSS lock (~10 min) and the "setup complete" code.
3. Take one well-lit exposure to register/align the LED bar (Aruco markers on the PCB aid automatic registration in the
   analysis software).
4. In a darkened setting, take a series of short exposures (≤ 1 ms; down to tens of µs to resolve the 0.1 ms digit)
   while the bar is blinking.
5. Decode the visual UTC time from the LED pattern in each frame.
6. Compare decoded time with the camera's recorded timestamp (e.g. FITS `DATE-OBS`). The difference is the camera
   time-bias.
7. For rolling-shutter cameras, use the vertical position of LED transitions across the 0.1 ms / 1 ms digit sections to
   compute per-row readout delay.

## 6. Limitations

- Measurable resolution is bounded by the camera's minimum exposure time; resolving the 0.1 ms digit requires exposures
  of tens of µs and an electronic (ideally global) shutter.
- EMI or GPS-antenna movement can trigger a false pulse, causing up to 10 s of erroneous displayed time. Keep the device
  static and away from unnecessary electrical equipment.
- Arduino oscillator drift varies per board and with temperature; the firmware measures and (optionally) corrects it at
  each startup and halts if it exceeds 10 µs/s.
- Long-term timing stability has not been characterised; periodic re-calibration is advised.

## 7. References

All design files — schematics, PCB layouts, gerbers, BOM, firmware source, and 3D-printed mechanical parts — are
available in the project repository:

https://github.com/bluthen/exposure_timing

Source paper:

- K. Kamiński, C. Weber, A. Marciniak, M. Żołnowski, M. Gędek, "Reaching sub-millisecond accuracy in stellar
  occultations and artificial satellites tracking," Jan 2023. https://arxiv.org/abs/2301.06378

Design files (GitHub repository, branch main):

- Firmware source (CC BY-SA 4.0): https://github.com/bluthen/exposure_timing/blob/main/hardware/firmware/NEXTA/NEXTA.ino
- PCB design files (KiCad source, gerbers, BOM): https://github.com/bluthen/exposure_timing/tree/main/hardware/pcb
- 3D-printed case: https://github.com/bluthen/exposure_timing/tree/main/hardware/nexta_case
- 3D-printed stand: https://github.com/bluthen/exposure_timing/tree/main/hardware/3d_stand
