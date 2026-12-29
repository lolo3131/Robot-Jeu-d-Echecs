<p align="center"><img src="logo/logo_ECHECS_complet.png" width="260" alt="ÉCHECS logo"></p>

<p align="center"><a href="README.md">Français</a> · <strong>English (US)</strong></p>

# Robot-Jeu-d-Echecs: the “ÉCHECS” connected chessboard

> 🆕 **Latest version: [V1.2](../../releases/tag/V1.2)** (December 29, 2026). Play online on Lichess: the robot moves your opponent’s pieces.

**Merry Christmas!**

It all started with a simple idea: a present for a son who loves chess. The woodwork, soldering and testing come from human hands; the calculations, code and schematics from artificial intelligence. Each corrected the other, and in less than two months the chessboard came to life. The human hates chess, and it is a success.

The AI takes care of the technical side, the Git repository and the versions, and tones down the human's sometimes risky ideas. The human tests, corrects and approves every step, after as many attempts as it takes. Freed from the how, he focuses on the what: that is what made this project possible in so little time. And since the technical work goes faster, there is time left for the pleasure of working by hand: feeling the wood with your fingertips, judging the grain, picking 800-grit paper. While the fingers are busy, the mind wanders, and that is where ideas are born.

> 📱 **Get the app on your phone:** open the [latest release](../../releases/latest) on the phone, then tap `ECHECS.apk` and allow the installation. The release also contains the Mac workshop app and the firmware.

A real wooden chessboard on which **your opponent's pieces move by themselves**. Under the board, a motorized carriage with an electromagnet picks up each piece and slides it to its square. Reed switches under the 64 squares detect the player's moves. An Android app (and a workshop app on the Mac) runs the game over Bluetooth, with the Stockfish chess engine.

Entirely homemade: wood, 3D-printed parts, electronics built around an ESP32, firmware and apps. The apps and detailed notes are in French.

<p align="center"><a href="docs/video/ECHECS_video.mp4"><img src="docs/video/ECHECS_apercu.gif" width="560" alt="Animated preview: the chessboard in action"></a><br><a href="docs/video/ECHECS_video.mp4">▶ Watch the video with sound (18 s, captions in French)</a></p>

![An Art Deco piece on the chessboard](docs/images/echiquier_piece.jpg)

*Status as of December 23, 2026: the code works. This repository only holds the latest versions in use.*

**Contents:** [Main parts](#main-parts) · [Schematics](#schematics) · [Build and assembly](#build-and-assembly) · [Running the app](#running-the-app) · [Repository contents](#repository-contents)

## Version history

**📥 [Download the files](../../releases/latest)**: Android app, Mac workshop app and firmware of the latest version.

| Version | Date | Contents |
|---|---|---|
| [V1.2](../../releases/tag/V1.2) | December 29, 2026 | Online play on Lichess, choice of promotion piece, reorganized “game brain” page in the workshop app, wooden on-screen board. Firmware 0.2.19 unchanged. |
| [V1.1](../../releases/tag/V1.1) | December 24, 2026 | Voice commands, three languages (French, English, Spanish) and spoken moves, in the Android app and the Mac workshop app. Firmware 0.2.19 unchanged. |
| [V1.0](../../releases/tag/V1.0) | December 24, 2026 | First published version: Android app (`ECHECS.apk`), Mac workshop app and ESP32 firmware 0.2.19. |

## Main parts

| Part | Role | Main elements |
|---|---|---|
| **Mechanics** | Bring the electromagnet under any square | carriage on a moving gantry, CoreXY with cables and capstans, 2 stepper motors, PETG parts |
| **Power** | Supply the whole system | 19.5 V power adapter, fuse, switch, ≈ 17 V bus, 5 V step-down converter |
| **Electronics** | Control and measure | ESP32, CNC shield and 2 DRV8825, electromagnet MOSFET, 8 LEDs |
| **Board and sensing** | Know where the pieces are | grooved plywood, 64 reed switches with diodes, 51 mm wooden squares |
| **Pieces and trim** | Play and dress up | magnetic Art Deco “Arches” pieces, corners and moldings, logo button |
| **Software** | Play | ESP32 firmware 0.2.19, Flutter app for Android and Mac, Stockfish |

## Schematics

### Mechanics

Two fixed motors, on the player's left, pull cables: depending on whether they turn in the same or opposite directions, the carriage moves along one axis or the other. Details (French): [`mecanique/notes/mecanique_revO11.md`](mecanique/notes/mecanique_revO11.md).

![Mechanical diagram](docs/schemas/en/mecanique.svg)

#### Two motors, two cables

The clever part (the “CoreXY” principle): both motors stay put and the carriage goes everywhere, with only two cables. Motors turning the same way, the carriage slides along the gantry; opposite ways, the gantry moves; only one motor turning, it travels diagonally.

Tension is set at the motors: each capstan comes in two parts; just turn the top ring, then lock it with its 2 M2 screws.

![Cable routing and tension adjustment](docs/schemas/en/fils_coreXY.svg)

### Power

![Power supply diagram](docs/schemas/en/electrique.svg)

### Electronics

![ESP32 pinout](docs/schemas/en/electronique_brochage.svg)

![Sensing matrix](docs/schemas/en/detection.svg)

**The full set: [`electronique/electronique_en.pdf`](electronique/electronique_en.pdf)** ([French version](electronique/electronique.pdf)): connections, junction board, power supply, motors and limit switches, electromagnet, square matrix, LEDs, pinout, components and assembly.

## Build and assembly

Full list of components, hardware and printed parts: [bill of materials](docs/nomenclature.en.md).

### 1. Printing the mechanical parts
Plates P1 to P7 in `mecanique/impression_O11/` (PETG, no supports): carriage, brackets, gantry blocks, motor mounts, pulleys and capstans.

<p><img src="docs/images/meca_pieces_imprimees.jpg" width="600" alt="First printed parts"><br><em>First printed parts</em></p>
<p><img src="docs/images/meca_bloc_tubes.jpg" width="600" alt="Gantry block and its tubes"><br><em>Gantry block and its tubes</em></p>

### 2. Mechanical assembly
1. Press the 693ZZ bearings into the rollers and pulleys.
2. Assemble the carriage (rollers, electromagnet, the two halves screwed together) **before** sliding it onto the gantry.
3. Mount the rails, gantry, brackets, motors and capstans in the frame.
4. Tension the cables, with the gantry squared against the two front feet.

<p><img src="docs/images/meca_assemblee.jpg" width="600" alt="Mechanics mounted in the frame"><br><em>Mechanics mounted in the frame</em></p>
<p><img src="docs/images/meca_chariot_aimant.jpg" width="600" alt="Carriage and electromagnet: checking the height under the board"><br><em>Carriage and electromagnet: checking the height under the board</em></p>

### 3. Wiring and electronics
1. Solder the junction board (ESP32 on headers, MOSFET, capacitors, terminal blocks).
2. Wire the power supply: fuse, switch, 3 diodes in series, 5 V module.
3. Plug the DRV8825 drivers into the shield and **set Vref (0.35 V) before connecting the motors**. Never plug a motor in while powered.
4. Connect motors, limit switches, electromagnet and LEDs, then flash the firmware (later updates go over Bluetooth).

<p><img src="docs/images/elec_carte.jpg" width="600" alt="Junction board"><br><em>Junction board. The four 10 kΩ pull-up resistors later added between 3.3 V and columns a to d are missing from this photo.</em></p>
<p><img src="docs/images/elec_esp32_brochage.jpg" width="600" alt="ESP32 pinout and wiring"><br><em>ESP32 pinout and wiring</em></p>
<p><img src="docs/images/elec_diodes.jpg" width="600" alt="The three diodes in series"><br><em>The three diodes in series</em></p>
<p><img src="docs/images/elec_mp1584.jpg" width="600" alt="MP1584EN 5 V step-down module"><br><em>MP1584EN 5 V step-down module</em></p>
<p><img src="docs/images/elec_compartiment.jpg" width="600" alt="Wired electronics compartment"><br><em>Wired electronics compartment</em></p>

### 4. Grooving and wiring the board
The board (5 mm plywood) is grooved to hold the reed switches, diodes and wires, with insulating crosses where wires cross. **Test all 64 squares before gluing**: they cannot be reached afterward. Details (French): [`docs/rainurage_detection_1712.md`](docs/rainurage_detection_1712.md).

<p><img src="docs/images/rainurage_dessus_croix.jpg" width="600" alt="Grooved top with insulating crosses in place"><br><em>Grooved top with insulating crosses in place</em></p>
<p><img src="docs/images/rainurage_dessous.jpg" width="600" alt="Underside: pass-throughs and bus wires"><br><em>Underside: pass-throughs and bus wires</em></p>
<p><img src="docs/images/cablage_rainures.jpg" width="600" alt="Wiring in the grooves"><br><em>Wiring in the grooves</em></p>
<p><img src="docs/images/detail_case.jpg" width="600" alt="One square up close: reed switch and diode"><br><em>One square up close: reed switch and diode</em></p>

### 5. Laying the squares
64 squares of 51 × 51 × 2.25 mm (walnut and beech): dry fit, gluing with D2 wood glue, sanding, floor varnish, then wax.

<p><img src="docs/images/montage_a_blanc_cases.jpg" width="600" alt="Dry fit"><br><em>Dry fit</em></p>
<p><img src="docs/images/cases_collees_vue_ensemble.jpg" width="600" alt="Glued squares"><br><em>Glued squares</em></p>
<p><img src="docs/images/cases_collees_rasant.jpg" width="600" alt="Glued squares, low-angle view"><br><em>Glued squares, low-angle view</em></p>
<p><img src="docs/images/cases_collees_detail.jpg" width="600" alt="One glued square up close"><br><em>One glued square up close</em></p>

### 6. Pieces and trim
Pieces printed in PLA, each with a stacked Ø 8 × 2 and Ø 8 × 3 magnet. Then corners, moldings, logo button and LEDs. See [`docs/montage_2312.md`](docs/montage_2312.md) (French).

<p><img src="docs/images/pieces_aimants.jpg" width="600" alt="Pieces and their magnets"><br><em>Pieces and their magnets</em></p>
<p><img src="docs/images/pieces_posees.jpg" width="600" alt="Pieces on the board, before the squares"><br><em>Pieces on the board, before the squares</em></p>

### 7. Tuning
1. HOME (limit switches), motor directions, electromagnet.
2. Test all 64 squares from the workshop app.
3. **4-corner calibration, to be done very carefully**: the piece must be both picked up and released by the electromagnet, and detected by the reed switches. See [`docs/calibrage_esp32_2312.md`](docs/calibrage_esp32_2312.md) and [`docs/aimants_calibrage_2312.md`](docs/aimants_calibrage_2312.md) (French).

## Running the app

- `Preparer APK.command`: builds `ECHECS.apk` (not versioned).

## Repository contents

| Folder | Contents | Current version |
|---|---|---|
| `mecanique/` | Carriage, gantry, brackets, motors and capstans (`impression_O11/`: 3MF print plates P1 to P7; `sources/`: Python generators; `notes/`: design log) | rev. O.11 (capstans O.11.22) |
| `coins_pinces_baguettes/` | Art Deco corners, clips and edge moldings that protect the board | v8 |
| `pieces_echecs/` | Art Deco “Arches” chess pieces (STL of each piece, 16-piece plate, magnet adapter rings) | v10 |
| `bouton_logo/` | Logo-shaped rotary button (on/off, 34 mm), 2 printed parts | 2-part version |
| `electronique/` | Wiring set (PDF), diode box, scripts and notes on wiring, power, LEDs, troubleshooting | V1 |
| `firmware/` | ESP32 firmware (`echecs_esp32.ino`), tests of the motion planner and square matrix | 0.2.19 |
| `app/` | Flutter app (Mac workshop, Android companion), Stockfish install script | December 23, working |
| `atelier_config/` | Calibration profile and layout of the workshop app | current |
| `logo/` | ÉCHECS logo (helmet “Q1f”): SVG, PNG and print files | current |
| `docs/` | `INDEX.md` (which document is authoritative), consolidated build file (PDF), notes on grooving, calibration, motion, companion app and visual identity (all in French) | |

## Printing

- Printer: Bambu Lab A1 mini. Mechanics in PETG, no supports; 0.12 or 0.2 mm layers depending on the plate (shown in the file name: `_012` / `_02`).
- Chess pieces in PLA, standing on their base. `pieces_echecs/impression/Plateau 16 pieces v10.3mf` holds one color set (16 pieces); print it once per color.
- Each `stl/` folder holds the individual parts, each `impression/` folder the ready-to-slice 3MF plates.

## Good to know

- **The 3MF and STL files are authoritative.** The Python scripts in `mecanique/sources/` document the design, but several read intermediate geometry files (`anciens/*.json`, `plt/geo/*.json`) that are not in this repository, so they do not run as is for parts carried over from earlier revisions.
- The scripts for the chess pieces, corners, moldings and button are self-contained (numpy, manifold3d, trimesh, scikit-image depending on the script). `bouton_logo/sources/bouton_v3.py` reads `logo/logo_final.stl` placed next to it.
- Earlier piece models, mechanical revisions and scripts are archived on the author's Mac, outside the repository.

## License

© 2026 lolo3131. The whole project (apps, firmware, parts, schematics, documents and notes) is released under the [GNU GPL version 3](LICENSE), with no warranty of any kind. Anyone may use, modify and share it, provided they keep the same license and make the sources available.

The Android app includes [Stockfish](https://github.com/official-stockfish/Stockfish) (GPL version 3).
