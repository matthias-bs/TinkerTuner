[![CI](https://github.com/matthias-bs/TinkerTuner/actions/workflows/arduino-cli.yml/badge.svg)](https://github.com/matthias-bs/TinkerTuner/actions/workflows/arduino-cli.yml)
[![GitHub release](https://img.shields.io/github/release/matthias-bs/TinkerTuner?maxAge=3600)](https://github.com/matthias-bs/TinkerTuner/releases)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-green)](https://github.com/matthias-bs/TinkerTuner/blob/main/LICENSE)
![Made with AI](https://img.shields.io/badge/Made_with_AI-red)

> [!CAUTION]
> Parts of this project were created or assisted by AI tools.

# TinkerTuner

## Overview

TinkerTuner is an internet radio for the M5Stack Core2. It streams stations
listed on the SD card, displays station and stream information, and supports touch
controls. An optional gesture sensor (`PAJ7620U2`) can provide hands-free controls.

- Tap to mute or unmute; swipe left/right to change station and up/down to
  adjust volume.
- If a gesture sensor is connected, press button C to enable or disable gesture
  controls. The setting is saved in preferences.
- With the gesture sensor, move left/right to change station,
  up/down to adjust volume, or forward to mute/unmute.
  A short lockout after each gesture prevents the hand's withdrawal from being
  interpreted as a second gesture.

Audio can use the Core2's internal speaker, an arbitrary external I²S DAC or
amplifier, or specifically Elecrow's [Louder Raspberry Pi Hat (TAS5805M)](https://github.com/sonocotta/raspberry-media-center/tree/main#louder-raspberry-pi-media-center-and-hats) (which requires initialization via I²C bus).

## Quick Start

1. Prepare the WiFi credentials using one of these options:
   - Put `wifi-credentials.txt` in the SD card's root directory.
   - For the internal-flash variant, put `wifi-credentials.txt` in the
     repository's `data/` directory and upload it with the Arduino IDE's
     **ESP32 LittleFS Data Upload** tool as described below.
2. Prepare the SD card with `stations.m3u` in its root directory. The
   repository's `stations.m3u` is an example playlist; edit it to add your
   stations. Optionally add station logos as PNG files (120 x 120 pixels).
3. Connect the Core2 over USB and, from this sketch directory, compile and
   upload with Arduino CLI:

   ```sh
   arduino-cli compile --profile m5stack-core2 .
   arduino-cli upload --profile m5stack-core2 -p <serial-port> .
   ```

4. Insert the SD card and start the Core2. The radio connects to the first
   available configured Wi-Fi network and starts a station from the playlist.

The board profile and library dependencies are declared in `sketch.yaml`.
The playlist uses `#EXTINF` station-name lines followed by an `http://` or
`https://` stream URL. Up to 20 stations are loaded.

## Options

| Setup | Description | Status |
| --- | --- | --- |
| 1. Minimal | Core2 with its internal speaker. | Supported by the default I²S pin configuration. |
| 2. Prototype | Optional gesture sensor and/or external I²S output via M5GO2. | Supported; the gesture sensor is on Port A, and the M5GO2 provides Port B/C I²S connections. |
| 3. Prototype | Elecrow Louder (or other external I²S output) via M5 Proto Module (2.54 mm). | Uses the Setup 2 Louder configuration; proto-module wiring is shown below. |
| 4. Final | Custom gesture sensor and I²S interface module. | TBD |

### Selecting the audio output

Set these switches in `src/RadioConfig.h`:

| Audio output | `USE_ELECROW_LOUDER` | `USE_I2S_PORTS_BC` | Build profile |
| --- | ---: | ---: | --- |
| Core2 built-in speaker (default) | `0` | `0` | `m5stack-core2` |
| Generic external I²S device | `0` | `1` | `m5stack-core2` |
| Elecrow Louder (TAS5805M) | `1` | `1` (selected automatically) | `m5stack-core2-louder` |

When external I²S output is selected, TinkerTuner disables the Core2's internal
speaker amplifier to prevent idle speaker noise.

`USE_GESTURE_SENSOR` defaults to `0`. Set it to `1` to enable a connected
PAJ7620U2. Without the Elecrow Louder, the gesture unit uses the existing
Port A initialization path. With the Louder, gesture initialization is deferred
until the TAS5805M has created its I²C bus, and the gesture unit is attached to
that bus.

### Setup 1 &ndash; Minimal

The Core2 built-in speaker is the default output. Set `USE_ELECROW_LOUDER` and
`USE_I2S_PORTS_BC` to `0`. These I²S connections are internal to the board; no
wiring is needed:

| I²S signal | Core2 GPIO |
| --- | --- |
| `BCLK` / `BCK` | `GPIO12` |
| `LRC` / `WS` / `LRCLK` | `GPIO0` |
| Data output (`DOUT`) | `GPIO2` |

### Setup 2 &ndash; Prototype

> ![WARNING]
> Make sure your `PAJ7620U2` gesture sensor module allows 5V supply voltage
> before connecting it to Port A.

For a generic external I²S device, set `USE_ELECROW_LOUDER` to `0` and
`USE_I2S_PORTS_BC` to `1` in `src/RadioConfig.h`. Use the standard
`m5stack-core2` build profile.

Wire the I²S output device as follows:

| Core2/M5GO2 connection | I²S output device |
| --- | --- |
| Port B `G26` | `BCLK` / `BCK` |
| Port C `RX` (`G13`) | `LRC` / `WS` / `LRCLK` |
| Port C `TX` (`G14`); Data output (`DOUT`) | Data input (`DIN`) |
| Port B or C `GND` | `GND` |

Connect grounds and follow the output device's power and load requirements.
Use a suitable external regulated supply if the Core2/M5GO2 5 V rail cannot provide the voltage or current required by the amplifier. Use speakers within the amplifier's supported impedance and power ratings.

#### Elecrow Louder (TAS5805M)

Set `USE_ELECROW_LOUDER` to `1` in `src/RadioConfig.h`; this automatically
selects the external Port B/C I²S pins. Build with the
`m5stack-core2-louder` profile (set `default_profile` in `sketch.yaml` to that
profile for VS Code uploads, or pass `--profile m5stack-core2-louder` to Arduino
CLI). The I²S sample-rate behavior remains ESP32-audioI2S's default.

Wire the Core2 to the Louder as follows:

The 40-pin socket header is numbered as follows, viewed from the left end:

```text
Left end of header
    2   4   6  ...  40   (outer row)
    1   3   5  ...  39   (toward components)
```

| Core2 connection | Louder connection |
| --- | --- |
| Port B `G26` | `BCLK` / `BCK` |
| Port C `RX` (`G13`) | `LRCK` / `WS` |
| Port C `TX` (`G14`) | `DIN` |
| Port A `SDA` (`G32`) | `SDA` |
| Port A `SCL` (`G33`) | `SCL` |
| M-Bus `G27` | `PDN` |
| Port B or C `GND` | `GND` |
| Suitable external supply, sized for the Louder revision | Louder power input |
| Louder Pi-header pin 2 or 4 (`+5V`) | Core2 USB-C 5 V input, through a suitable 5 V USB-C power adapter |
| Louder Pi-header pin 6 (`GND`) | Core2 USB-C ground / common ground |

When `USE_GESTURE_SENSOR` is enabled, TinkerTuner initializes the TAS5805M
first, then registers the PAJ7620U2 on the same I²C bus handle. It does this
through M5UnitUnified's native ESP-IDF bus-handle overload rather than creating
a second Port A bus. The Louder driver defines `tas5805m_state` with the bus
handle, but does not declare that global in its public header; TinkerTuner
declares it locally and reads `tas5805m_state.i2c_bus`. This integration
therefore depends on that Louder-driver implementation detail. If the driver
changes or removes the global or its bus field, this integration may need
updating. If TAS5805M initialization fails, gesture initialization is skipped
and touch controls remain available. If deinitialization is added later, remove
the gesture unit before calling `tas5805m_deinit()`, which deletes the shared
bus.

The default `build_opt.h` configures the driver to use GPIO27 for `PDN`; if you
change that connection, update `TAS5805M_GPIO_PDN` there as well. GPIO27 is
not used by TinkerTuner's current wiring. The build checks that the PDN pin
does not collide with Port A I²C or the external I²S pins. Follow the Louder
revision's power and speaker-load requirements, and connect the supply ground
to Core2 ground.

The Louder Hat's regulated 5 V output can power the Core2 in place of the
Raspberry Pi. Feed it to the Core2 through its USB-C power input using a
suitable 5 V USB-C source/adapter; do not connect it to the Core2 Port A or
M-Bus 5 V pin, which is on the Core2's `BUS_5V` rail. Do not connect a second
5 V source to USB-C at the same time. The Louder's 5 V regulator remains on
while the Louder is powered; the Core2 controls only the TAS5805M amplifier's
power-down pin.

On a Core2 power-button long press, the Louder build polls the AXP192 key
event, asserts `PDN` low, and then requests PMIC power-off. This puts the
amplifier into power-down before the PMIC removes power from the ESP32.
Short presses do not trigger this shutdown path.

The upstream [ESP32 TAS5805M DAC driver](https://github.com/sonocotta/esp32-tas5805m-dac)
is not packaged as an Arduino library. Run the setup script once to check out
the tested revision and prepare an Arduino-compatible library in the ignored
`.louder-driver/` directory:

```sh
bash tools/setup-louder-driver.sh
```

After enabling `USE_ELECROW_LOUDER`, build with the Louder profile:

```sh
arduino-cli compile --profile m5stack-core2-louder .
```

The standard `m5stack-core2` profile remains independent of the TAS5805M driver.
The TAS5805M is initialized after `Audio::setPinout()` starts I²S clocks.
Its hardware digital volume is fixed at unity and analog gain at -6 dB
(driver value 12). TinkerTuner's existing 0–21 volume control and mute remain
the only user-facing volume controls.

### Setup 3 &ndash; Elecrow Louder (or other external I²S output) via M5 Proto Module

Use the Elecrow Louder configuration described under Setup 2. Connect the
Core2 M-Bus to the M5 Proto Module and install two headers for the Louder:
one 1x5 header for I²S and `PDN`, and one 1x3 header for I²C. The pin order
below follows the M-Bus pin numbering where possible to keep the wiring
orderly. M-Bus pin numbers refer to the Core2 documentation's bottom view.

#### I²S + PDN header (1x5)

| Header pin | Signal | Core2 M-Bus pin | Louder connection | Louder socket header |
| ---: | --- | ---: | --- | --- |
| 1 | GND | 3 | GND | 6 |
| 2 | `GPIO26` | 10 | `BCLK` / `BCK` | 12 |
| 3 | `GPIO13` | 15 | `LRCK` / `WS` | 35 |
| 4 | `GPIO14` | 16 | `DIN` | 40 |
| 5 | `GPIO27` | 21 | `PDN` | 7 |

#### I²C header (1x3)

| Header pin | Signal | Core2 M-Bus pin | Louder connection | Louder socket header |
| ---: | --- | ---: | --- | --- |
| 1 | GND | 5 | GND | n.c. |
| 2 | `GPIO32` | 19 | `SDA` | 3 |
| 3 | `GPIO33` | 20 | `SCL` | 5 |

The M5 Proto Module headers provide signal connections and common ground only. Power the
Louder from a suitable external supply, as described under Setup 2. Its
40-pin Pi header power pins connect to the Core2 internal USB connector J2 (JST 1.25 - 4 pins) as follows:

| Louder Pi-header pin | Signal | Connection |
| ---: | --- | --- |
| 2 or 4 | `+5V` output | J2.1 |
| 9 | `GND` Core2 USB-C ground / common ground | J2.2 |

> ![WARNING]
> Do not connect the Louder's `+5V` output to the Core2 M-Bus 5 V pin.

### Setup 4

Setup 4 has not been implemented yet.

## WiFi Credentials

Create `wifi-credentials.txt` in the internal flash filesystem at its root, or
in the SD card root as a fallback. The internal flash file is tried first and
is preferred because it adds a little security. Add up to three networks
in preference order, with an `SSID=` line followed by a `PASSWORD=` line
for each:

```ini
SSID=Home WiFi
PASSWORD=your-password

# An empty password is an open network.
SSID=Guest network
PASSWORD=
```

Lines beginning with `#` are comments; blank lines are allowed. Use uppercase
keys. Values are trimmed and split at the first `=`, so passwords can contain
additional equals signs. SSIDs must be 1–32 bytes; passwords may be empty or
up to 64 bytes.

### Uploading credentials to internal flash with Arduino IDE

Create a `data/` directory in the repository if it does not already exist and
put `wifi-credentials.txt` directly in it:

```text
TinkerTuner/
└── data/
    └── wifi-credentials.txt
```

Install [arduino-littlefs-upload](https://github.com/earlephilhower/arduino-littlefs-upload)
for Arduino IDE 2.2.1 or newer: copy its release VSIX file to
`~/.arduinoIDE/plugins/` on Linux/macOS or
`C:\Users\<username>\.arduinoIDE\plugins\` on Windows, creating the directory
if needed, then restart the IDE. Select the M5Stack Core2 board and its serial
port, and close Serial Monitor or any other program using the port. Open the
command palette with **Ctrl+Shift+P** (**Cmd+Shift+P** on macOS), then select
**Upload LittleFS to Pico/ESP8266/ESP32**.
The tool uploads the contents of `data/` to the board's internal LittleFS
filesystem. Reset the board after the upload. The application then reads
`/wifi-credentials.txt` from internal flash before checking the SD card.

Credentials are stored in plaintext: keep the file private and do not commit
or share a populated copy. If the internal flash file is missing or invalid,
the SD card file is used. Each
network is tried for up to 15 seconds; if none connect, the sketch cycles
through the list again after a pause. If the SD card or credentials file is
unavailable, the sketch reports the problem over Serial and checks again
periodically. Wi-Fi attempts run from the main loop, keeping display and
touch controls responsive.

## Credits

Audio playback is provided by
[ESP32-audioI2S](https://github.com/schreibfaul1/ESP32-audioI2S) &ndash; Big thanks and kudos!

## References

* [arduino-littlefs-upload](https://github.com/earlephilhower/arduino-littlefs-upload)
* [ESP32 TAS5805M DAC driver](https://github.com/sonocotta/esp32-tas5805m-dac)
* [Internet radio stations (de)](https://wiki.ubuntuusers.de/Internetradio/Stationen/)
* [M5Stack Unit Gesture](https://docs.m5stack.com/en/unit/Unit_Gesture)
