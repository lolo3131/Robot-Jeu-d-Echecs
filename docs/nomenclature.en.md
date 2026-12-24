# Bill of materials (V1)

[Français](nomenclature.md) · **English (US)**

What you need to build the chessboard. Electronic reference designators match the [electronics set](../electronique/electronique_en.pdf).

## Electronics

| Ref. | Description | Qty |
|---|---|---|
| PS1 | Dell HA90PM180 power adapter, 19.5 V 4.62 A | 1 |
| J1 | Dell female jack, Ø 14 | 1 |
| F1 | 5 × 20 T 4 A fuse and in-line fuse holder | 1 |
| S1 | KCD1 rocker switch | 1 |
| U1 | ESP32 WROOM-32D, 30 pins, on 2 female headers 1 × 15 | 1 |
| U4 | MP1584EN step-down module, fixed 5 V | 1 |
| U5 | CNC shield V3 | 1 |
| U2, U3 | DRV8825 drivers | 2 |
| MA, MB | Flat NEMA17 motors | 2 |
| S2, S3 | Lever microswitches | 2 |
| L1 | P25/20 12 V electromagnet | 1 |
| LED | WS2812B strip, 8 LEDs | 1 |
| RS | Reed switches (glass Ø 2.8 max, ≈ 14 mm) | 64 |
| DS, D2 | 1N4148 diodes (64 for the matrix, 1 for the LEDs) | 65 |
| D1 | SB5100 diode | 1 |
| D3, D4, D5 | P600K diodes in series | 3 |
| Q1 | IRLZ44N MOSFET | 1 |
| R30 to R37, R2 | 10 kΩ resistors | 9 |
| R1 | 220 Ω resistor | 1 |
| R3 | 330 Ω resistor | 1 |
| C1 | 330 µF 25 V capacitor | 1 |
| C2 | 100 µF 25 V capacitor | 1 |
| J2, J6 | 2-pole screw terminals, 5.08 mm pitch | 2 |
| JG, JD | Right-angle male headers | 2 |
| Board | Perfboard, 16 × 28 holes | 1 |

Board wiring: Ø 0.5 mm bare copper wire, 8-conductor ribbon cables at 1.27 mm pitch (2).

## Mechanics

| Description | Qty |
|---|---|
| 10 × 10 × 1 mm square aluminum tube, rails, 548 mm | 2 |
| 10 × 10 × 1 mm square aluminum tube, gantry, 428 mm | 2 |
| 693ZZ bearings (3 × 8 × 4): carriage 5, blocks 6, pulleys 14 | 25 |
| Braided line Ø 0.13 mm (CoreXY) | 2 lengths |

### Hardware

| Screw or nut | Use | Qty |
|---|---|---|
| M3 × 16 | carriage rollers 5, block pulleys 2, J1 clamp 2 | 9 |
| M3 × 12 | block rollers 6, corners 4, motor cradles 2, magnet set screw 1 | 13 |
| M3 × 10 | carriage assembly 2, motor clamps 2 | 4 |
| M3 × 4 grub screw | capstans | 2 |
| M3 nuts | | 23 |
| M3 | motor mounting (4 per motor) | 8 |
| M4 × 8 | spacer on the back of the electromagnet | 1 |
| M2 × 10 | limit switches | 4 |
| M2 × 8 | cable anchors on the carriage 4, capstans 4 | 8 |

## Printed parts

| File | Contents |
|---|---|
| `mecanique/impression_O11/P1` to `P6` | carriage, brackets, gantry blocks, motors, pulleys, capstans and their small parts |
| `mecanique/impression_O11/P7` | electronics mounting plate, hatch knob, bearing installation tools |
| `mecanique/stl/cale_aimant_vissee_M4.stl` | 1 magnet spacer |
| `electronique/stl/bride_J1_v3_ecrou_M3.stl` | 1 jack clamp (replaces the one in P7) |
| `electronique/bdiodes.stl` | diode box |
| `electronique/stl/Grappe 8 croix isolation.stl` | 8 clusters, 64 crosses |
| `pieces_echecs/` | 2 plates of 16 pieces (one per color), magnet rings if needed |
| `coins_pinces_baguettes/stl/coin art deco x4.stl` | 4 corners |
| `coins_pinces_baguettes/stl/pince art deco x8.stl` | 8 clips |
| `coins_pinces_baguettes/stl/baguette art deco pince a pince 138 mm x4.stl` | 4 moldings |
| `coins_pinces_baguettes/stl/baguette art deco pince a pince 152.5 mm x2.stl` | 2 moldings |
| `coins_pinces_baguettes/stl/coins ronds liseré filament x4.stl` | 4 inlay corners |
| `bouton_logo/` | logo button, 2 parts |

## Chess pieces and board

| Description | Qty |
|---|---|
| Ø 8 × 2 magnets (one per piece) | 32 |
| Ø 8 × 3 magnets (one per piece) | 32 |
| 51 × 51 × 2.25 mm squares, walnut and beech | 64 |
| 5-ply 5 mm plywood (board) | 1 |
| Wooden frame, 650 × 500 overall | 1 |

Supplies: D2 wood glue, gel cyanoacrylate glue, floor varnish, wax.
