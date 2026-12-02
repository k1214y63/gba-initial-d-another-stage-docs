# Data Structures

Structs in RAM and the layout of the main tables in the ROM. Calculations
that use these values are in [race-mechanics.md](race-mechanics.md). Status
labels are explained in the [README](../README.md#status-labels).

## Runner struct

Status: Confirmed.

Performance and state of one car. Size 0xA0. The player's starts at
0x03004650 and the rival's at 0x030046F0.

| Offset | Content |
| --- | --- |
| +0x00 | Success of the last command (written by the success check, 0x0862EB34) |
| +0x04 | Character ID (for the rival; also copied to 0x03004F94. In Link battles only 0x03004F94 becomes 15). The numbers are in [Characters](#characters) |
| +0x08 | Car width (0x33). Used by the block check. 0xB1 during a feint motion (see [Interaction with the pre-braking techniques](race-mechanics.md#interaction-with-the-pre-braking-techniques)). In the corner animation, 0x08637D14 rewrites it from the direction at the start of the animation and on every frame (shape table 0x087FDFD0 [0] × 2 + \|difference in lateral position\|). The collision handling of the two car images does not read this value; it uses the shape table directly (see [Overlap of the two cars in a corner](race-mechanics.md#overlap-of-the-two-cars-in-a-corner)) |
| +0x0C | Half the car length (0x10000) (Speculative: meaning). In the corner animation, 0x08637D14 rewrites it to shape table [1] × 2048 |
| +0x10 | Car (0–7) |
| +0x14 | Value moved with the D-pad in line selection (records '7', '8'). Starts at −63 for the player and 63 for the rival, and is copied to the line (BS +0x2C) at the end of the line selection (see [Line selection](race-mechanics.md#line-selection)) |
| +0x18 | Position in the corner ÷ 1024 (the rounding of the position in [Corner segments](race-mechanics.md#corner-segments)) |
| +0x20 | Player level (copy of 0x03004600). When copied from the character car table, the eighth value of that table |
| +0x30 | Engine RPM (start. Rises while A is held and drops back to 600 when released) |
| +0x40 | Car color number |
| +0x50 | Power |
| +0x54 | Tire % (TIRE on the HUD; current ÷ max is calculated around 0x0809872C) |
| +0x58 | Brake % (BRAKE on the HUD; around 0x080988DC) |
| +0x5C | p5C (lightness and balance) (Speculative: meaning) |
| +0x60 | p60 (traction) (Speculative: meaning) |
| +0x64 | p64 (suspension) (Speculative: meaning) |
| +0x68 | Spirit % (SPIRIT on the HUD; around 0x08098AA4) |
| +0x6C | Number of the selected command (menu choice array[cursor]; 0x08626B2E) |
| +0x70 / +0x74 | Spirit max / current |
| +0x78 / +0x7C | Tire max / current |
| +0x80 / +0x84 | Brake max / current |

- The HUD shows the current values of the runner struct moving toward the
  values in the battle struct (+0x10–+0x18) one step at a time (0x08629D98,
  0x08629E68).
- How p5C, p60 and p64 are used (the rating formulas) is confirmed. The names
  are guesses: p60 rises with drivetrain parts and only the BNR32 has a high
  value, p64 rises with suspension parts, and p5C is higher for lighter cars.

## Battle struct

Status: Confirmed.

Values used for the checks during a battle. The battle context is at
0x03006110: the player's struct starts at +0x04 (0x03006114) and the rival's
at +0x8C (0x0300619C). Each is 0x88 bytes. "BS" in these documents means
this struct.

| Offset | Content |
| --- | --- |
| +0x00 | Pointer to the runner struct |
| +0x04 | S1: acceleration rating |
| +0x08 | S2: braking rating |
| +0x0C | S3: cornering rating |
| +0x10 / +0x14 / +0x18 | Current tire / brake / spirit (the checks use these) |
| +0x20 | Success of the last command (1 = success) |
| +0x28 | Position (progress along the course) |
| +0x2C | Line (−127 to 127) |
| +0x39 | Gap (signed byte, in units of half a car = 0x10000. 0x08629A34 stores "own position − rival's position" truncated toward 0; the rival's has the opposite sign. Negative = behind) |
| +0x40 | Speed |
| +0x44 | Section top speed (written only by 0x08628AD8, called from the start of a straight) |
| +0x48 | Corner speed limit |
| +0x4C / +0x50 | Slow side / fast side of the speed limit |
| +0x54 | Number of the selected command (copy of runner struct +0x6C) |
| +0x58– | Per-segment table (copied from 0x0863F9EC + command × 0x30; 0x08629238) |
| +0x74 | Line offset (up to ±0x66; 0x0862631C) |
| +0x80 | Point in the corner where the car starts accelerating (initial value 0x237000) |

- Context +0x44 / +0xCC correspond to +0x40 (speed) of each car (record 'h'
  writes here).
- Evidence for the sign of +0x39: the player's pre-braking menu (0x0862EC44)
  offers the line-cross attack (a passing technique) only when +0x39 is less
  than −1 (one car length or more behind).

## Cars

### Car numbers and drive types

Status: Confirmed.

| Number | Car | Drive |
| --- | --- | --- |
| 0 | AE86 | FR |
| 1 | S13 | FR |
| 2 | BNR32 | 4WD |
| 3 | EVOIII | 4WD |
| 4 | FD3S | FR |
| 5 | FC3S | FR |
| 6 | SILEIGHTY | FR |
| 7 | EG-6 | FF |

- Eight cars can be chosen in the story, in the order of their numbers.
- Drive type table: the string "00110002" at 0x0863F6CC (0 FR, 1 4WD,
  2 FF). Read by the corner driving technique menu (0x0862EEE6). It is
  followed by four 00 bytes and then a literal pool.
- Where the car number is kept:

| Situation | Location |
| --- | --- |
| Player's car in the story | 0x03004A20 (car) and 0x03004A28 (color) → runner +0x10 / +0x40 (0x080A4CEC, 0x08541804, 0x0854E608 and others). Saved at save slot +0x224 / +0x228 |
| Player's car in Free Battle | 0x03004A2C (0–7 = normal cars, 8–10 = saved cars). The screen shows the saved cars first; moving right shows the eight normal cars (also confirmed in an emulator) |
| Rival's car | The performance table is indexed by the slot number; the car is slot & 7 (0x080A4A08) |

- The check "below 8 (7 or less) means a normal car" (comparing 0x03004A2C
  with 8 or 7) is written directly in the code in 11 places:

| Address | Situation |
| --- | --- |
| 0x080A4C90 | Battle setup (building the player car's performance) |
| 0x08454108 | Free Battle opponent selection (car selection cursor) |
| 0x0854CF6C, 0x0854CFCC | Car selection A (0x0854CFCC is the display) |
| 0x0854DBBC, 0x0854E45C | Car selection B and C |
| 0x0853BD30 | Result screen (normal car records at 0x02030040 + car × 0x90) |
| 0x08540A00 | Free Battle result (same) |
| 0x0854D514 | Free Battle car selection (for a normal car, clears the records at 0x03004958 to 0) |
| 0x0854D9A4, 0x0854E214 | Car selection B and C (sound effect 3 for a normal car) |

  - The `cmp #8` at 0x0854DBC4 and 0x0854E464 separates the saved car numbers
    (8–10) and is not the same check as above.
- The specifications shown on the car selection screen (length and so on) are
  not numbers but per-car text maps (see
  [Car selection screen](graphics.md#car-selection-screen)).

### Character car table

Status: Confirmed.

0x080A4B68. Performance of the rival cars and of the Free Battle normal cars.
Nine entries of 32 bytes (u32 × 8). The index is the slot (rivals) or the car
number (normal cars); the ninth entry (8) is Bunta Fujiwara's AE86 (not shown
on the selection screen). The values are in [cars.csv](../data/cars.csv).

| Offset | Item | Copied to (runner struct) |
| --- | --- | --- |
| +0x00 | Brake | +0x80, +0x84 |
| +0x04 | Tire | +0x78, +0x7C |
| +0x08 | Power | +0x50 |
| +0x0C | p60 | +0x60 |
| +0x10 | p64 | +0x64 |
| +0x14 | p5C | +0x5C |
| +0x18 | Spirit | +0x70, +0x74 |
| +0x1C | (to +0x20) | +0x20 |
| (index & 7) | Car | +0x10 |

- Copy routine: 0x080A4A08 (ARM; the index is [0x03004A24]) and 0x080A4A14.
  These are two entries to the same routine: 0x080A3EE4 and 0x080A4194 call
  0x080A4A08, and 0x080A4C98 calls 0x080A4A14. The address of the table is
  built with `add pc` at 0x080A4A14. Code follows the table directly.
- Stronger than the story base table (the AE86 is equivalent to 210 ps, for
  example). Bunta's AE86 has brake 1450, tire 1350 and spirit 40000.
- Also confirmed in an emulator: the values of Iketani's S13 in Free Battle
  are the same as the S13 in this table.

### Story base table

Status: Confirmed.

0x080A4E8C. Performance of the story car and the saved cars before parts are
installed. Eight entries of 32 bytes (in car order); the first six values are
[brake, tire, power, p60, p64, p5C]. Code follows the table directly.

| Car | Brake | Tire | Power (horsepower) | p60 | p64 | p5C |
| --- | --- | --- | --- | --- | --- | --- |
| AE86 | 850 | 750 | 750 (130 ps) | 800 | 810 | 980 |
| S13 | 810 | 650 | 1040 (180 ps) | 800 | 790 | 695 |
| BNR32 | 710 | 600 | 1618 (280 ps) | 900 | 750 | 630 |
| EVOIII | 810 | 700 | 1560 (270 ps) | 800 | 830 | 820 |
| FD3S | 830 | 800 | 1530 (265 ps) | 800 | 870 | 880 |
| FC3S | 835 | 850 | 1213 (210 ps) | 800 | 870 | 930 |
| SILEIGHTY | 780 | 800 | 1184 (205 ps) | 800 | 830 | 780 |
| EG-6 | 830 | 650 | 982 (170 ps) | 800 | 840 | 960 |

- Power = horsepower × 5.776 (the "max output 232 ps" on the custom screen
  matches a tuned AE86 with power 1340).
- The horsepower on the garage and custom screens is the base horsepower table
  0x0809BE6C (u32 × 8: 130, 180, 280, 270, 265, 210, 205, 170) plus +0xC of
  the part effects (horsepower increase) (0x0809BE8C).
- Tendencies of each car (Speculative, from the rating formulas): the AE86 has
  one of the lowest power values but the highest p5C, which enters all three
  ratings. The BNR32 has the highest power and p60 but low tire, brake and
  p5C.

### How the player car's performance is built

Status: Confirmed.

0x080A4CEC–0x080A4E4C.

```text
if (Free Battle and 0x03004A2C < 8, that is, a normal car)
    stats = character car table[car]   (copied by 0x080A4A14; spirit is also
                                        the table value; the level counts as 0)
else {  // story, or a saved car in Free Battle
    stats = story base table[car]
    for each installed part: stats += part effect table[car][entry]
                                        // adds s16 × 6 (0x080A4F8C)
    max spirit = 10000 + 200 × level (0x03004600)
}
```

- Also confirmed in an emulator: with the tuned AE86 in save slot 1 (parts
  01 02 02 03 00 02 02 03, level 118), the six stats and spirit 33600 match
  the values in RAM.

### Other per-car tables

Status: Confirmed.

| Table | Address and layout | Entries | Notes |
| --- | --- | --- | --- |
| Start RPM thresholds | 0x0863E348 + car × 20 (u32 × 5) | 8 | Read in 6 places. Values in [Start](race-mechanics.md#start) |
| Part effects | 0x080A36B0 + car × 0x100 (16 entries × 16 bytes) | 8 | See [Parts](#parts). Code follows at 0x080A3EB0 |
| Part prices | 0x0845A4D4 + car × 64 | 8 | Same values for all eight cars |
| Colors (palettes) | Table at 0x0802CDF4 → 0x200 bytes each (color number × 64) | 10 | Read in 7 places (`add pc`: 0x0802CD0C, 0x0802CD4C, 0x0802CD84, 0x0802CDC4, 0x0802CE24; `ldr`: 0x0802E1D0, 0x0802F284). The tenth (0x0802DE5C) is used only for Seiji's car by script opcode 58. There is another table at 0x0802E25C (read at 0x0802E21C) |
| Number of colors | 0x0854C34C ([position, number of colors − 1] × 8) | 8 | AE86 and S13: 3 colors; BNR32, EVOIII, FC3S and SILEIGHTY: 5; FD3S: 6; EG-6: 8. Read in 3 places (one is `add pc` at 0x0854C278) |
| Engine sound (driving) | 0x08646F88 + car × 4 (s16 × 2; the second and third sound effect numbers) | 8 | Read in 5 places. See [Engine sound](#engine-sound) |
| Engine sound (before the start) | 0x0853AAB8 (1 byte × 8; the first sound effect number) and the values that turn RPM into pitch at 0x0853A9A8 (× 8: 80000, 90000, 90000, 60000, 80000, 100000, 90000, 80000) | 8 | See [Engine sound](#engine-sound) |
| Lateral position of the car in the 「すきま Nセンチ!!」 "N cm gap!!" scene | 0x08643B38 and 0x08643B88 + car × 8 (16.16, [start x, end x]) | 8 each | Each read in 2 places (inside the start of animations 42 and 43: 0x086342C2, 0x086342D4, 0x0863433A, 0x0863434C). See [Display position and dimension tables](#display-position-and-dimension-tables) |
| Car dimensions | 0x08644A3C + (car + 1) × 12 ([length, width, height]; number 0 is all 0) | 8 | Read in 6 places, all of them [0] (length) only (0x0863517C, 0x0863519C, 0x086356E6, 0x08635702, 0x086357CA, 0x086357E6). See [Display position and dimension tables](#display-position-and-dimension-tables) |
| EG-6-only animations | 0x086442E0 and 0x0864452C if the player's car is 7, otherwise 0x08643E48 and 0x08644094 | – | Branches in 4 places (two each in 0x08634948 and 0x08634A30). Reads of the tables: 0x086442E0 1, 0x0864452C 1, 0x08643E48 3 (0x0862C3A4 and 0x08634768 read it regardless of the EG-6), 0x08644094 1 |
| Car images and the car selection screen | See [Car selection screen](graphics.md#car-selection-screen) | 8 | |

- Every table has entries for the eight cars (some have 9 or 10), followed
  directly by code or other data (only the drive type table has 4 bytes of
  padding after it).

#### Display position and dimension tables

Status: Confirmed (use) / Speculative (meaning of width and height).

**0x08643B38, 0x08643B88**: in the 「すきま Nセンチ!!」 "N cm gap!!" scene
(common records '[' and 'Z'; see
[The last corner segment](race-mechanics.md#the-last-corner-segment)), the
start and end lateral positions of the close-up of the player's car that
slides in from the side.

| Car | 0x08643B38 ('Z', right corner, animation 42) | 0x08643B88 ('[', left corner, animation 43) |
| --- | --- | --- |
| 0 AE86 | 312 → 160 | −72 → 80 |
| 1 S13, 3 EVOIII, 6 SILEIGHTY | 304 → 168 | −64 → 72 |
| 2 BNR32 | 324 → 172 | −84 → 68 |
| 4 FD3S | 328 → 176 | −88 → 64 |
| 5 FC3S, 7 EG-6 | 308 → 164 | −68 → 76 |

- Read only at the start of animations 42 and 43 (0x086342BC, 0x08634334),
  which pass them to 0x08633FE0(start, end, direction −1 or +1, state 6 or 4,
  sprite 0x08552CD8). The end position is shifted by "end − direction × gap
  (0x030060F8) × 2" pixels, so the larger the gap, the farther from the edge
  of the road the car stops.
- For every car, the values of the two tables add up to 240 (the screen
  width), so they are mirror images about the center of the screen
  (x = 120). For a right corner the car enters from beyond the right edge
  (304–328), for a left corner from beyond the left edge (−64 to −88). The
  per-car differences probably match the size of each car image
  (Speculative).

**0x08644A3C**: car dimensions. [0], [1] and [2] are consistently
proportional to the real cars' length, width and height (about 28 = 1 m;
the width is capped at 48), so they are taken to be length, width and height
(Speculative, strong evidence). The real dimensions are commonly known values
and are not in the ROM.

| Car | [0] | [1] | [2] | Real car (length × width × height, mm) × 0.028 |
| --- | --- | --- | --- | --- |
| 0 AE86 | 116 | 46 | 38 | 4205 × 1625 × 1335 → 118, 46, 37 |
| 1 S13 | 127 | 48 | 36 | 4470 × 1690 × 1290 → 125, 47, 36 |
| 2 BNR32 | 128 | 48 | 38 | 4545 × 1755 × 1340 → 127, 49, 38 |
| 3 EVOIII | 121 | 48 | 39 | 4310 × 1695 × 1420 → 121, 47, 40 |
| 4 FD3S | 121 | 48 | 35 | 4285 × 1760 × 1230 → 120, 49, 34 |
| 5 FC3S | 121 | 48 | 36 | 4335 × 1690 × 1270 → 121, 47, 36 |
| 6 SILEIGHTY | 126 | 48 | 36 | 4520 × 1690 × 1290 → 127, 47, 36 |
| 7 EG-6 | 114 | 48 | 38 | 4070 × 1695 × 1350 → 114, 47, 38 |

- Every read uses [0] (length) only. Nothing reads [1] or [2].
  - Win and loss, 0x08635174 (0x0863517C, 0x0863519C): compares the fronts of
    the cars (see [Win and loss](race-mechanics.md#win-and-loss)).
  - Per-frame routines of animations 60 and 61 (common records '5', '6'),
    0x086356A8 (0x086356E6, 0x08635702) and 0x0863578C (0x086357CA,
    0x086357E6): when the side views of the two cars (0x03004FFC, 0x03005000)
    overlap at x ± scale × length ÷ 2, the x is set back to the value before
    the move (so the car images do not overlap). The car is taken from the
    upper 4 bits of the sprite number (0x1000 × (car + 1)).
- In the units of the displayed longitudinal position, 128 = 0x20000 = one
  car length, which equals the length of the BNR32 (supporting the guess that
  0x20000 = one car length).
- The numbers of reads count `ldr` (including conditional ones) in Thumb and
  ARM, `add rX, pc, #…` in ARM and Thumb, and `bl` and `b`. Reads of other
  tables: story base table 0x080A4E8C 1 (`add pc` at 0x080A4D2C;
  0x080A4CEC is the entry of the routine), character car table 0x080A4B68 1
  (`add pc` at 0x080A4A14), part effects 0x080A36B0 and prices 0x0845A4D4 2
  each, drive types 0x0863F6CC 1, base horsepower 0x0809BE6C 1 (`add pc` at
  0x0809BE94), car selection specifications 0x08542A74, body colors
  0x08545014 and confirmation 0x08549B54 1 each, car selection palettes
  0x08542974 4 (0x085428E8, 0x0854C234, 0x0854D7C0, 0x0854E06C).

### Engine sound

Status: Confirmed (static analysis).

- Each car has three engine sound effects (each is one looping or long
  waveform). Table 0x0853AAB8 holds the first, and the s16 × 2 at
  0x08646F88 + car × 4 hold the second and third.

| Car | First (before the start) | Second (start of animations) | Third (animations 34, 35 and others) | Instruments |
| --- | --- | --- | --- | --- |
| 0 AE86 | 48 | 49 | 50 | 10, 11, 12 |
| 1 S13 | 58 | 59 | 60 | 70, 64, 65 |
| 2 BNR32 | 53 | 54 | 55 | 19, 15, 16 |
| 3 EVOIII | **53 (same as BNR32)** | 81 | 82 | 19, 76, 77 |
| 4 FD3S | 68 | 69 | 70 | 71, 66, 67 |
| 5 FC3S | 73 | 74 | 75 | 72, 68, 69 |
| 6 SILEIGHTY | 58 (same as S13) | 59 (same) | 60 (same) | 70, 64, 65 |
| 7 EG-6 | 85 | 86 | 87 | 73, 74, 75 |

- For the EVOIII's first sound, sound effect 80 has no address (it is empty
  in the sound effect table), so table 0x0853AAB8 points to the BNR32's 53.
  The S13 and the Sileighty share all three.
- All the waveforms are 2,500 Hz (about a quarter of the 10,512 Hz of the
  other sound effects). The first is a short loop of 0.15–2.2 seconds, the
  second a long loop of 14–28 seconds, the third a one-shot of 7.5–11.3
  seconds.
- **Only the player's car has an engine sound** (every place indexes by the
  car of the player's runner, +0x10). There is no engine sound for the
  rival's car.

| Which | Played by | Situation |
| --- | --- | --- |
| First | 0x0853AA68 (in the sprite routine before the start, 0x0853A948; reads the player's runner 0x03004650) | Before the start (record type 0x01: where the two cars line up and wait). After it starts, the pitch follows the RPM every frame (0x0853A964–: pitch = (runner +0x30 − 600) × 65536 ÷ per-car value (0x0853A9A8) → 0x08000AB0 → m4a's MPlayPitchControl (0x0863D068); the unit is 1/256 semitone) |
| Second | The routine that starts an animation, 0x08639814 (only for animations with bit 0 of flag [3] set in the animation table) | 39 animations have bit 0 set: 8, 11, 13–16, 26–31, 42–45, 54–61 (straights), 75–77, 86, 87, 90, 96, 97, 100, 106, 107, 110, 118, 119, 125 |
| Third | Start of animations 34 and 35 (0x08633A18, 0x08633AC0; records '=' and '>'), 0x086325CC (from 0x08632742 and 0x08632786), 0x08633DD8 (when the progress is 2) | The pitch is not changed |

- Only the first sound changes pitch (0x0853A994 is the only caller of
  0x08000AB0). While driving, the second and third play the recorded
  waveforms as they are.
- Car scenes in the script (opcodes 19, 20, 49 and 57 in the
  [opcode list](text-and-script.md#opcode-list)) give the engine sound
  numbers directly: opcode 49 (Nakazato's R32) uses 55 and opcode 57
  (Ryosuke's FC3S) uses 75, which match the cars. **Opcodes 19 and 20 (Sudo's
  EVOIII) use 87 and 86 (the EG-6 set)**, not the EVOIII's 81 and 82.
  Confirmed (numbers) / Not investigated (whether this is intentional).
- The script also branches on the car: at the start, 0x084F9F84– jumps to the
  scene for car 0–7 (the AE86 scene, 0x084FA084, if none matches). There are
  13 EG-6 branches (`[0x03004A20] == 7` / `!= 7`).

## Parts

### Names and installed bytes

Status: Confirmed.

The installed state is the 8 bytes at 0x030045D8 (categories 0–7). Saved at
save slot +0x3E8.

| Category | Name (value 1, bit 0) | Name (value 2, bit 1) | Form | Effect table entries |
| --- | --- | --- | --- | --- |
| 0 Engine | Engine tuning (エンジンチューニング) | Complete engine (コンプリートエンジン) | Level (value 1 or 2) | 8, 9 |
| 1 Turbo | Turbine kit (タービンキット) | High-power turbine kit (ハイパワータービンキット) | Level | 6, 7 |
| 2 Intake and exhaust | Lightweight sports muffler (軽量スポーツマフラー) | Ultra-light titanium muffler (超軽量チタンマフラー) | Level | 4, 5 |
| 3 Drivetrain | Reinforced clutch (強化クラッチ) | Mechanical LSD (機械式LSD) | Bits (both can be installed at once) | 10, 11 |
| 4 Brakes | Pads (パッド) | Brake kit (ブレーキキット) | Level | 0, 1 |
| 5 Tires | Sports tires (スポーツタイヤ) | S tires (Sタイヤ) | Level | 2, 3 |
| 6 Suspension | Reinforced springs (強化スプリング) | Coilover kit (車高調サスキット) | Level | 12, 13 |
| 7 Other | Strut tower bar (ストラットタワーバー) | Bucket seat (バケットシート) | Bits (both can be installed at once) | 14, 15 |

- The names were read by rendering the shop description screens (16 maps of
  30 × 15 at 0x08455E04 + (category × 2 + k) × 0x388).
- The category numbers are in the same order on the shop description screens,
  in the price table, in the purchased marks and on the custom screen.
- The displayed max output (0x0809BE8C) and the performance calculation
  (0x080A4F8C) use the first effect for bit 0 and the second for bit 1 in
  every category.

### Effects

Status: Confirmed.

- Part effect table 0x080A36B0 + car × 0x100 + entry × 16: s16 × 6 [brake,
  tire, power, p60, p64, p5C] and a u16 at +0xC (horsepower increase;
  power ÷ horsepower ≈ 5.78). The table is read at 0x080A4D24 and
  0x0809BEA0.
- Only the power (and horsepower) increase differs by car; the other effects
  are the same for every car. The values are in
  [parts.csv](../data/parts.csv).
- Examples: complete engine (AE86) power +347 (+60 ps) and p5C +150.
  Reinforced clutch p60 +50, mechanical LSD +100. Strut tower bar p64 +20 and
  p5C −10, bucket seat p64 +50 and p5C +20.

### Prices and purchases

Status: Confirmed.

Price table 0x0845A4D4 + car × 64 + category × 8 + k × 4 (k = 0 is the first
part). The values are the same for every car.

| Category | First | Second |
| --- | --- | --- |
| Engine | 2000 | 6000 |
| Turbo | 1500 | 3000 |
| Intake and exhaust | 200 | 800 |
| Drivetrain | 400 | 850 |
| Brakes | 250 | 1000 |
| Tires | 600 | 1500 |
| Suspension | 300 | 900 |
| Other | 100 | 600 |

- The shop is screen mode 31 (0x084542C4), opened with 「パーツを手に入れる」
  "Get parts" from the gas station manager. The cursor is 0x030047E0
  (category) and 0x030047E8 (k).
- Purchase (0x084557D8–; after A is pressed, 0x084557E0–): if the purchased
  mark 0x03004818 + category × 2 + k is not 0, a buzzer sounds (0x084558C8).
  If the points 0x03004A6C are less than the price, another screen is shown
  (0x08459684). Otherwise the confirmation screen (0x0845A020) follows, the
  price is subtracted from the points and the purchased mark is set.
  - **The second part (level 2) can be bought without the first.**
- Custom screen (screen mode 16, 0x08098DE4)
  - Row 0x030045D0 = category (`and #7`); selected value 0x030045CC = 0
    (none), 1 or 2. Left and right (0x0809BD3C, 0x0809BDD4) cycle through
    0 → 1 → 2, but only through parts that have been bought. When the row
    changes, 0x0809BFA0 builds the selected value from the installed byte
    (0 = 0, 1 if bit 0 is set, otherwise 2).
  - Confirming (0x08099BC0– → 0x0845A6D8) writes to the work copy
    0x030045E0 + category and then copies it to 0x030045D8. Categories 0, 1,
    2, 4, 5 and 6 store the selected value as it is (one of the two).
    **Categories 3 (drivetrain) and 7 (other) flip the bit of the selected
    value (`eor`)**, so selecting toggles a part on or off and both can be
    installed together. A selected value of 0 removes both.

### Shop stock (unlocking by chapter)

Status: Confirmed.

For each category, the shop checks a bit of the unlock marks at 0x03006750
(0x084556D0–, 0x0845A738–). Without the bit, the level selection is fixed at
0 and A is ignored (the part cannot be bought). The first and second parts
are unlocked together.

| Chapter | Category that becomes available | Bit | Script (the manager's place) |
| --- | --- | --- | --- |
| 5 | Brakes | bit 0 | 0x0846F5DC |
| 8 | Intake and exhaust | bit 2 | 0x0847E9C8 |
| 11 | Suspension | bit 6 | 0x08490BD4 |
| 12 | Drivetrain | bit 5 | 0x084953E4 |
| 13 | Turbo | bit 3 | 0x0849E6D0 |
| 17 | Tires | bit 1 | 0x084A7388 |
| 18 | Engine | bit 4 | 0x084ABA78 |
| 19 | Other | bit 7 | 0x084B09E0 |

- Only script opcode 35 (0x0862B76C: 0x03006714 = the current value,
  0x03006750 |= 1 << n) sets the bits. It is in a block of dialogue that is
  called without conditions from the manager's place (person 16) on the
  chapter map (0x084D2FD8–0x084D32BC). The manager's place in other chapters
  (4, 7, 9, 15, 20, 22 and 23) only has the normal dialogue (0x084D2EB8).
- A new game sets 0x03006750 = 0 (initialization at 0x0854D39C and
  0x085560AC). **Nothing can be bought until chapter 4.** A chapter does not
  advance until every place on the map has been visited, so an unlock cannot
  be missed (see [Chapter progression](story.md#chapter-progression)).
- **On entering the shop, the cursor starts on the category that was just
  unlocked** (there is no display of "new items"). Confirmed.
  - 0x03006714 = the unlock marks last reported to the shop (the previous
    value). Opcode 35 stores the value of 0x03006750 from before it sets the
    bit. Cleared by the new game initialization (0x0862A0C4) and saved and
    loaded together with the script state.
  - Shop entry (screen mode 31, 0x08454308–): if the difference
    (0x03006750 XOR 0x03006714) is not 0, it sets 0x03006714 = 0x03006750
    and sets the cursor (category 0x030047E0) from the bit of the
    difference: bit 0 → 4 (brakes), bit 1 → 5 (tires), bit 2 → 2 (intake and
    exhaust), bit 3 → 1 (turbo), bit 4 → 0 (engine), bit 5 → 3
    (drivetrain), bit 6 → 6 (suspension), bit 7 → 7 (other). If the
    difference is 0, the cursor stays where it was. This is the only place
    that reads 0x03006714.
  - In normal play: opcode 35 runs at the manager's place → the manager's
    menu (0x084D2EFC–; 「おっ、欲しいのか？」 "Oh, you want some?" leads to
    the shop). On entering the shop, the cursor is on the category just
    unlocked. If the player chooses small talk and does not enter the shop,
    the cursor moves there the next time the shop is entered (if another
    opcode 35 runs before then, only the newer category).
  - When the difference has two or more bits (for example when the
    development menu unlocks the eight categories in a row): each opcode 35
    overwrites 0x03006714 with the previous value, so the difference is only
    the last bit. The check goes through the bits up to bit 7 and uses the
    last match (the highest bit).
  - The rest of the entry routine: caps the points at 999999, stores them at
    0x03004A6C and 0x03004A70, calls 0x08540B7C and returns to mode 2 (the
    shop screen itself runs as three routines driven by 0x080AF768:
    0x084554C0, 0x08455414, 0x08455478).
- The blocks that set all eight bits (0x0845ABA8–, 0x0845AC2C–, 0x0851E904–)
  are in parts of the script not reached in normal play.

## Course records

### Course table and record format

Status: Confirmed.

- Course table 0x08759EA8: 0 Akina 0x08640AE4, 1 Myogi 0x08641154, 2 Akagi
  0x08641D18, 3 Irohazaka 0x086416D8. Entries 4 and up are the
  [common record lists](#common-record-lists). The table is read in 34
  places, but only 0x08623130 (FUN_08623120; called from 0x08622D0C,
  0x08622FE0 and 0x08623026) indexes it by the course number (argument); the
  others use a fixed common record number or a record number. Reads of other
  per-course tables: scene lists 0x08759F68, starting row of the AI
  0x0875A190 and course maps 0x0844AA7C (0x0844E3EC) are read in one place
  each, the course unlock flags 0x03004058 in 10 places, and the course music
  (course + 3) in 2 places (0x080004D4 and 0x080A5200).
- Records are 16 bytes; the first byte is the type. Main fields:

| Offset | Content |
| --- | --- |
| +0x00 | Type (see [Record types and handlers](#record-types-and-handlers)) |
| +0x01 | In a check record ('C'–'F'), 1 = a corner with a gutter (also confirmed in an emulator: matches the menu) |
| +0x04 | 7 × 8 image in the small window on the left (course shape diagram). A field common to every type (see [Common fields](#common-fields)) |
| +0x08 | 13 × 6 message. A field common to every type |
| +0x0C | Length of a straight (× 0x4000). In 'h', km/h added to the speed |
| +0x0D | Top speed of a straight (km/h). In 'h', the speed cap (km/h) |
| +0x0E | Time limit (seconds) of the menu shown by the record (see [Menu time limit](race-mechanics.md#menu-time-limit)) |
| +0x0F | Corner type (0–3). 0 is gentle and 3 is tight |

- Each course has 12 corners. Total straight length: Akina 2748, Myogi 1903,
  Akagi 2404, Irohazaka 2403.
- A straight of length 1 is a speed-limit mark just before a corner (for
  example, length 250 with top speed 100, followed by length 1 with top speed
  85). Apart from these marks, every straight has a length of 94 or more.
- The pointer to the current corner record is 0x03005FB4 (written only by
  the start of a corner, 0x086255B0).
- The course number is 0x030047B8. In the story, script opcode 33
  (0x0862B6EC; stores it at 0x03006758 and 0x03006710) → the battle setup
  (0x080A3EB0) copies it to 0x030047B8. Opcode 33 is used in 43 places (19
  Akina, 10 Myogi, 8 Akagi, 6 Irohazaka). In Free Battle, the cursor routine
  0x080AAEB0 of the course selection (screen mode 18; 0x080AAB68) changes
  0x030047B8 directly (see mode 18 in [Screen modes](story.md#screen-modes)).
  At the start of a battle (0x08622C4C), the record list, the scene list and
  the starting row of the rival AI are chosen from 0x030047B8.

### Record types and handlers

Status: Confirmed.

Handler table 0x0863FFEC + type × 12: [start handler, per-frame handler,
animation number]. The routine that steps through the records is 0x08622E04.

| Type | Role | Handlers |
| --- | --- | --- |
| 0x00, 0x09, 0x11, 0x19 | Scene before the start (shows the two cars; the per-frame animation handler 0x08634C18 normally takes 120 frames) | 0x086236A4 / 0x086236D0 |
| 0x01, 0x0A, 0x12, 0x1A | Scene that lines up the two cars. The countdown "5, 4, 3, 2, 1, GO" (sprite 0x080AF16C driven by animation 0x08634CE8), the player's RPM control and the engine sound (sprite 0x0853A948). Waits until 0x0300464C becomes 1 (see [Start sequence](race-mechanics.md#start-sequence)) | 0x0862323C / 0x08623250 (both empty) |
| 0x02, 0x0B, 0x13, 0x1B | Start (length 200. The top speed stays at the initial value 0xF9C00, so there is no cap). The rival's start type, both cars' acceleration and the message of the start check | 0x0862378C / 0x08623874 |
| 0x03, 0x0C, 0x14, 0x1C | Line at the start (line 0 or 1, depending on whether the rival is ahead) and position update | 0x08623950 / 0x086239A0 |
| 0x04, 0x0D, 0x15, 0x1D, 0x05 (Akina only) | Position update (rest of the start) | 0x08623A4C / 0x08623A70, 0x086239E4 / 0x08623A08 |
| 0x06, 0x0E, 0x16, 0x1E | Preparation before the goal (clears 0x03004008, 0x03004CEC and 0x03004CF0) | 0x08628500 / 0x08628534 |
| 0x07, 0x0F, 0x17, 0x1F | Run to the goal. The start handler calls the win and loss calculation (0x08629A34, 0x0862E4F0). Plays a voice at the goal mark 0x030069F0 | 0x08628548 / 0x08628584 |
| 0x08, 0x10, 0x18, 0x20 | After the goal. Chooses a voice by the result and ends the battle screen after 240 frames (see [Win and loss](race-mechanics.md#win-and-loss)) | 0x086285BC / 0x086285E4 |
| ')' '*' | Straight. Driven with sim_straight (with blocking); if the order of the cars changes, a common record scene is shown (see [Straight scenes](#straight-scenes)) | 0x08623BE4 (sim_straight) |
| '+' ',' | Straight (with look-ahead). Only on straights right after a corner: '+' where the next corner is a left, ',' where it is a right ('+' 3 on Myogi and 2 on Akagi; ',' 4 on Akina, 1 on Myogi, 2 on Akagi and 5 on Irohazaka) | 0x08623DC4 |
| 'h' | Between two corners. Speed += +0xC km/h, then capped at +0xD km/h | 0x086232C0 (the speed is written by 0x086232A8) |
| '9' ':' | Left and right corner | 0x086255B0 |
| '7' '8' | Line selection ('7' before a left corner, '8' before a right corner; 「○コーナー前 走行ラインは!?」 "Before the ○ corner: your line?!"). The next record is always a corner in the same direction ('7' → '9', '8' → ':') | 0x08624958 / 0x086249C4 (animation 0x10) |
| 'C'–'F' | Check (+0x01 = 1 means a gutter). 'C' = left, 'D' = right; 'E' = left and 'F' = right lead directly into a corner in the opposite direction without a straight (a switchback followed by 'f' and 'h'. The exception is the 'E' of Irohazaka corner 12, which is followed by the goal records) | 0x086264D0 |
| 'G'–'L' | The three menus at the corner entry, called from the check records 'C'–'F' (G and H = gutter, I and J = corner driving techniques, K and L = techniques. See ['G'–'L': menus at the corner entry](#gl-menus-at-the-corner-entry)) | Start 0x08626614, 0x08626914, 0x08626C0C; per frame 0x086266A4, 0x086269A8, 0x08626C64 |
| 'e' | 「MAP表示」 "MAP display" (the scene where SELECT shows the course map). Skipped in Link battles | 0x086246F0 / 0x0862478C (animation 0x10) |
| 'f' | Advances the row of the rival AI table by one | 0x08631558 |
| '!' '#' '$' | Messages for changes of section ('!' middle, '#' '$' final) | '!' 0x086282D8 / 0x0862833C; '#' '$' 0x086283EC / 0x08628450 |
| 'i' | Shows the command names of both cars; L and R show everyone's lines in battle in turn (probably a development check; Speculative) | 0x086233EC |
| 0xFF | End (the 0x1E in the middle of Irohazaka is not the goal) | – |

- The records of each course start with 00–05 (Akina), 09–0D (Myogi), 11–15
  (Akagi) and 19–1D (Irohazaka), and end with 06, 07, 08, FF (Akina), 0E, 0F,
  10, FF (Myogi), 16, 17, 18, FF (Akagi) and 1F, 20, FF (Irohazaka). These
  types point to the same handlers; only the animation numbers differ by
  course (Akina 0x48–, Myogi 0x53–, Akagi 0x5D–, Irohazaka 0x67–).

- The start handlers of straights (0x08623BF2, 0x08623BFC, 0x08623DD2,
  0x08623DDC) write the section top speed (BS +0x44).
- +0x02 of the check records 'C'–'F': bit 0 selects the animation on success
  ('V' 'W' or 'X' 'Y' at 0x086275C8). **Bit 1 marks a corner where the
  「すきま Nセンチ!!」 "N cm gap!!" scene (common records '[' and 'Z') may be
  shown at the exit** (used only by 'C' and 'D'; for the conditions see
  [The last corner segment](race-mechanics.md#the-last-corner-segment)).
  Confirmed (code).
  - Corners with bit 1 set ('E' and 'F' are all 0): Akina 1, 3–8, 12 (not
    set: 2, 9, 10, 11), Myogi 11, 12 (not set: 1, 2, 4, 5, 6, 9), Akagi 1,
    3–6, 9–12 (not set: 8), Irohazaka 1–9 (not set: 10).
  - For reference, bit 0 is set on Akina 2, 9, Myogi 8–12, Akagi 1, 6–9 and
    Irohazaka 1, 11, 12.
  - No common feature of the corners without bit 1 has been found (probably
    places where something on the outside of the road would not fit the gap
    scene; Speculative).
- Some types read one scene number in their start handler (see
  [Course scenes](graphics.md#course-scenes)).

### Common fields

Status: Confirmed.

+0x04 and +0x08. The record start routine 0x0862303C checks +0x04 and +0x08
for every record type and shows them if they are not 0.

| Offset | Content | Routine |
| --- | --- | --- |
| +0x04 | 7 × 8 image in the small window on the left (course shape diagram). 0 keeps the previous one | 0x0862303C → 0x0863D9A4 (→ ARM 0x08001BAC; stored at 0x03004020) |
| +0x08 | 13 × 6 message. 0 shows nothing | 0x0862303C → 0x0863D9AC (→ ARM 0x08001BE0; drawing queue 0x03004010). Also stored at 0x03005F48 |

- +0x08 of the corner records is 0x0800A5D8 「ブレーキングは!?」 "Braking?!"
  (only Irohazaka 12 uses 0x0800C798 「3つめの橋前!! ブレーキングは!?」
  "Before the third bridge!! Braking?!").
- The 14 images of 7 × 8 (0x08009580–0x08009B64) are not faces but **course
  shape diagrams** (the names below describe how they look):

| Address | Diagram | Address | Diagram |
| --- | --- | --- | --- |
| 0x08009580 | Straight | 0x08009920 | Left-to-right S-bend |
| 0x080095F4 | Turns right, with more turns after | 0x08009994 | Right hairpin |
| 0x08009668 | Turns left, with more turns after | 0x08009A08 | Left hairpin |
| 0x080096DC | Right corner (gentle) | 0x08009A7C | Right 90-degree corner |
| 0x08009750 | Left corner (gentle) | 0x08009AF0 | Left 90-degree corner |
| 0x080097C4 | Consecutive right hairpins | 0x08009B64 | Gentle S-bend |
| 0x08009838 | Consecutive left hairpins | 0x080098AC | Right-to-left S-bend |

- The corners without a line selection (Myogi 4, 8, 9, 11; Akagi 3, 8;
  Irohazaka 12) all follow the previous corner without a straight (after
  record 'h'), the same as the "corners where the reverse drift can appear"
  in [Differences between courses](race-mechanics.md#differences-between-courses).
  For these corners the diagram is in +0x04 of the corner record '9' ':'
  (Irohazaka 12 also has 「3つめの橋前!!」 "Before the third bridge!!" in
  +0x08).

### 'e' (0x65): MAP display

Status: Confirmed.

Handlers: start 0x086246F0, per frame 0x0862478C, animation 0x10. Found only
in the course records (not in the common record lists).

| Offset | Value | Meaning |
| --- | --- | --- |
| +0x00 | 0x65 | Type |
| +0x04 | 0x08009580 or 0 | Common image (straight diagram). 0 from the second on Irohazaka (the previous record shows the same image, so it looks the same) |
| +0x0E | 3 | Time limit (seconds) |
| Others | 0 | Unused |

1. Start: increments the count 0x030060EC (cleared at the start of the
   battle, 0x08622D70). Time remaining = 3 seconds (not counting yet). The
   scene number is read from the entry after next in the list
   (0x03005F3C[0x03005FBC + 1]) **without advancing the read position** (the
   next '7'/'8' reads [0x03005FBC] and advances it, so 'e' uses the same
   scene number as the corner '9' ':' after it).
2. After 50 frames it shows 「MAP表示」 "MAP display" (0x0800C838) and starts
   counting (0x08624808).
3. It ends when the time runs out or on B (B plays sound effect 3; 0x0863D9DC
   → 0x08000740). Pressing **SELECT** sets 0x030047C0 = 0x030060EC (which
   'e' this is) and ends it (0x08624880).
4. While 0x030047C0 is not 0, 0x0844E2CC, called from the per-frame battle
   routines (0x080A3F28, 0x080A41D8), shows the **course map screen** (see
   [Course map screen](graphics.md#course-map-screen)). The time remaining is
   set to 0.
5. Then, after 50 frames, the next record follows. The per-frame handler
   (0x0862478C) returns 0 (go to the next record) only in state 3, 50 frames
   after the time-out, B or SELECT. Animation 0x10 never ends, so the scene
   animation cannot cut it short (see
   [Conditions for moving to the next record](race-mechanics.md#conditions-for-moving-to-the-next-record)).
- **In Link battles (0x030027AC = 0x19), the per-frame handler returns 0 at
  once, so the MAP display scene is skipped** (0x0862479E).

- Number of 'e' records: Akina 8, Myogi 4, Akagi 5, Irohazaka 6.
- 'e' appears only before line selections with a 3-second time limit (never
  before those with 1 second). Some 3-second line selections have no 'e'
  (Akina 10, Akagi 12, Irohazaka 4, 6, 8, 10).
- On Akagi, only the line selection before the last corner (record 80, '8',
  「最終コーナー前」 "Before the last corner") has no 'e'. The arrow table of
  the map screen has one more entry than there are 'e' records only for
  Akagi, and the sixth entry is at a position just before the last corner
  (12) → probably a trace of a removed 'e' (Speculative).

### '7' (0x37) and '8' (0x38): line selection

Status: Confirmed.

Handlers: start 0x08624958, per frame 0x086249C4, animation 0x10. For the
behavior, see [Line selection](race-mechanics.md#line-selection).

| Offset | Meaning |
| --- | --- |
| +0x00 | 0x37 = before a left corner, 0x38 = before a right corner |
| +0x04 | Course shape diagram (table in [Common fields](#common-fields)) |
| +0x08 | 「○コーナー前 走行ラインは!?」 "Before the ○ corner: your line?!". ○ = right (0x08009EF8), left (0x08009F98), S-bend (0x0800A038), gentle S-bend (0x0800A0D8), 1 (0x0800A358), five hairpins (0x0800A3F8), on the bridge (0x0800A498), last (0x0800A538) |
| +0x0E | Time limit (seconds). 3 or 1 |
| Others | 0 |

- The type '7' / '8' is also used by rival motions 4, 5, 8 and 9
  (0x0862FD04, 0x0862FF1C, 0x08630590, 0x086307F4) to decide which way to
  move (±0x7F, ±0x3F).

### '!' (0x21), '#' (0x23) and '$' (0x24): section change messages

Status: Confirmed.

| Type | Start | Per frame | Animation | Message |
| --- | --- | --- | --- | --- |
| '!' | 0x086282D8 | 0x0862833C | 0x2E | Middle section (0x0862E3B0) |
| '"' (on no course) | Same | Same | 0x2F | Middle section |
| '#' | 0x086283EC | 0x08628450 | 0x2E | Final section (0x0862E450) |
| '$' | Same | Same | 0x2F | Final section |

- Only the type byte of the record is used; +0x01–+0x0F are all 0 on the four
  courses. The start handler does not read the record and decides the image
  (0x08009580, the straight diagram) and the message (chosen by the gap; see
  "section changes" in
  [Where the messages appear](text-and-script.md#where-the-messages-appear))
  in code.
- The start handler reads and advances one scene number. The per-frame
  handler waits 240 frames (0xF0), then removes the message and ends.
  Animations 0x2E and 0x2F have the "do not stop when the motion ends" flag
  (bit 1 of [3] in animation table 0x086463E4 + animation × 16;
  0x08639A1C), so the length is decided by these 240 frames.
- Animations 0x2E and 0x2F have the same code and differ only in the scene
  table (0x086462B0 / 0x086462D4).

| Course | Middle section | Final section |
| --- | --- | --- |
| Akina | '!': after corner 3 (right, check 'D') | '$': after corner 7 (left, 'C') |
| Myogi | '!': after corner 4 (right, 'D') | '#': after corner 9 (right, 'D') |
| Akagi | '!': after corner 6 (right, 'D') | '$': after corner 9 (left, 'C') |
| Irohazaka | '!': after corner 2 (right, 'D') | '$': after corner 8 (left, 'C') |

- Animation 0x2E ('!', '#') follows a right corner and 0x2F ('$') a left
  corner (in all eight places; the record types '!' '#' and '$' in the data
  decide this).
- **The two animations differ only in the overlaid white light (mirrored)
  and the direction it scrolls; the background (image A) is the same.**
  Confirmed (static analysis; rendering).
  - Scene tables 0x086462B0 (0x2E) and 0x086462D4 (0x2F). All eight places
    use scene 0 (scene 1 is an empty scene with 0 for both images A and B
    and is unused). Motion 7, drawing method 3 (battle tiles; only the
    offset of image B is set).
  - Image A is the same 0x081CEE66 (60 × 10; blue scenery streaming by) and
    does not move. Image B is 0x081CF5F2 for 0x2E (a white light on the
    left, with a jagged right edge) and 0x081CF33A for 0x2F (a white light
    on the right, with a jagged left edge), mirror images of each other
    (30 × 11).
  - Horizontal offset of image B: 0x2E starts at 0 and adds +20 every frame
    (the light moves left); 0x2F starts at 240 and adds −20 (it moves
    right). It repeats with a width of 240.
  - → The direction in which the light moves matches the direction of the
    previous corner. Confirmed (data and code) / Speculative (intent).

### 'G'–'L': menus at the corner entry

Status: Confirmed.

- The per-frame handler of the check records 'C'–'F' (0x08626510) calls, once,
  'G' 'H' (0x03004D14 = 0) if the conditions for the gutter menu (the gutter
  row in [All menus](race-mechanics.md#all-menus)) are met, and otherwise 'I'
  'J' (0x03004D14 = 1).
- G, I and K are for the left ('C', 'E'), H, J and L for the right ('D',
  'F'). All of them are common records (20–25, 0x08759EA8 + 0x50–0x64) with
  animation number 0 (the background keeps the animation of 'C'–'F').

| Record | Menu (start) | Message | After a choice |
| --- | --- | --- | --- |
| 'G' 'H' (0x08626614 / 0x086266A4) | Gutter 0x0862EE00 | 「インにミゾがある!! 進入ラインは!?」 "There's a gutter on the inside!! Entry line?!" (0x0800A718) | 24 goes to 'I' 'J' |
| 'I' 'J' (0x08626914 / 0x086269A8) | Corner driving techniques 0x0862EEC0 | 「コーナーへの進入ラインは!?」 "Entry line into the corner?!" (0x0800A678) | 0 goes to 'K' 'L' |
| 'K' 'L' (0x08626C0C / 0x08626C64) | Techniques 0x0862EE90 ([12, 11, 15]) | Unchanged | – |

- Start handler: builds the menu (→ 0x0862E98C → sorted by 0x0862E76C) and
  sets the time remaining = check record +0x0E × 3000 + 1 (not counting yet).
- Per-frame handler (state 0x03004CF0, counter 0x03004CEC):
  - 'G' 'H': state 0 = 100 frames (A skips) → state 1 = starts counting at
    once (no wait, because 0x03004D14 = 0; a leftover of the same form as 'I'
    'J') → state 2 = cursor with up and down on the D-pad (0x0862E8A0;
    0x03004F8C, sound effect 1); A or the time-out moves on → state 3 = sound
    effect 2, 50 frames of blinking (0x0862E820), the selected command goes
    to runner +0x6C and the success check runs (0x0862EB34) → state 4 =
    rival AI and checks → end.
  - 'I' 'J': state 0 = 100 frames (A skips; no wait when coming from the
    gutter menu). If no menu is shown (0x030068D4 = 0), go to 'K' 'L';
    otherwise start counting → state 1 = cursor → state 2 = confirm →
    state 3 = rival AI and checks.
  - 'K' 'L': state 0 = resets the time remaining and starts counting at once
    (no wait and no message) → state 1 = cursor → state 2 = confirm →
    state 3 = rival AI and checks.
  - On a time-out, the item under the cursor is chosen (the same flow as the
    confirm button). 0x0862E8A0 always returns 1, so the "if 0, move on"
    branch of the cursor state is never taken.
- "Rival AI and checks" (state 4 at 0x086268BA for 'G' 'H'; state 3 at
  0x08626BB2 and 0x08626E06 for 'I' 'J' and 'K' 'L'): the rival's corner AI
  (0x08631AB0) and the rival's success check → time remaining set to 0 →
  corner check 0x0862631C (resolve_corner for both cars, the check results
  and the segment tables) → 0x08626238 (→ 0x086274F0: calculates segment 1
  first and calls common records 26 'M' and 27 'N') → the record ends. **The
  rival chooses after the player has decided in the menu.** In Link battles
  (0x030027AC = 0x19), the rival AI is not called; a wait at 0x0863D9FC is
  inserted instead.
- What follows: 'M' 'N' (message of the check result, 0x0862E138; segment 1)
  → after the check, 0x086275C8 chooses the records of segment 2 ('O' 'P',
  'V'–'Y', '`' 'a', 'b' 'c', '^' '_') → 0x08627E88 runs 'Q' 'R' (exit
  message 0x0862E2A8; segment 3) → 0x08627F44 runs segment 4 (see
  [The last corner segment](race-mechanics.md#the-last-corner-segment)).

### Straight scenes

Status: Confirmed.

')' '*' '+' ','.

- ')' '*' (0x08623BE4): after driving with sim_straight (with blocking), a
  scene is shown if the order of the cars changed (results 4 and 6 of the
  order change routine 0x08629B1C → common records '1' '2'; 5 and 8 → '3'
  '4'. For the result numbers, see
  [How the order of the cars changes](race-mechanics.md#how-the-order-of-the-cars-changes)).
- '+' ',' (0x08623DC4): applies the block once at the beginning (if the
  lines overlap and the cars are within one car length, the rear car is
  placed one car length behind the front car), then drives with the
  look-ahead without blocking, 0x08628E5C (from 0x08623ED4). Only when the
  order changes (4, 5, 6, 8) does it show the common records '-' or '.'
  (「立ち上がり加速をいかし 後ろにせまる！！ 走行ラインは！？」 "Using your exit
  speed, you close in from behind!! Your line?!" / 「くいつかれた！！ 走行ラインは！？」 "They're right on you!! Your line?!") and '/' or '0' (line
  selection on a straight).
  - At the end of the line selection (0x08624028), if the lines overlap, the
    rear car is placed one car length behind the front car (a block);
    otherwise the position from the look-ahead is used. Then, by the order:
    3 and 7 (unchanged = blocked) → '5' '6'; 4 and 6 → '1' '2'; 5 and 8 →
    '3' '4'. The start of '5' '6' (0x08624644) places the rear car exactly
    one car length behind the front car.
  - → On '+' ',' straights too, the cars swap places (or end up side by side)
    only when they chose different lines in the line selection. The
    look-ahead without blocking only checks whether a swap is likely; if
    nothing changes, its result is used as it is.
- Left and right versions of the scenes: the common records come in pairs
  that differ only in the animation number ('-' 54 / '.' 55, '1' 56 / '2'
  57, '3' 58 / '4' 59, '5' 60 / '6' 61; '/' and '0' have the same code and
  the same animation 0x10). Even animations use scene table 0x08644DB0 (road
  scroll speed −10) and odd ones 0x08644F48 (+10), so the road scrolls in
  opposite directions.
- How the version is chosen: the ')' '*' handler calls the first version if
  the record type is ')' (0x29) and the second otherwise. The '+' ','
  handler (0x08623F28) and the end of the following line selection
  (0x08624170, 0x08624198, 0x086241C0) also compare the record type with
  ')' (the same form as the ')' '*' handler). '+', ',', '/' and '0' are
  never ')', so the second version ('.' '0', '2', '4', '6') is always chosen.
  Confirmed (code).
  - → Common records 4 ('-' '/') and 10 ('5'; animation 60) are never used
    ('1' and '3' are used from ')' straights). On '+' straights (before
    corners 5, 6 and 12 on Myogi and corners 4 and 5 on Akagi), the version
    for the same direction as ',' is shown.
  - This does not affect the race (speed, position, result, rival AI).
    Confirmed. Whether it is intentional cannot be decided, so it is not
    treated as a bug.
  - **Within a scene, the picture is consistent.** Confirmed (static
    analysis; rendering). Each version pairs the scrolling of the scenery
    with the direction of the cars. The first version (even animations 54,
    56, 58, 60; table 0x08644DB0) starts at horizontal offset 480 and adds
    −10 every frame (the scenery moves right), and 0x08635480 sets the car
    direction from table 0x08646360 (+0x14 = 0x30 = direction 48, facing
    left). The second version (odd 55, 57, 59, 61; table 0x08644F48)
    starts at 0 and adds +10 (the scenery moves left), with table 0x08646378
    (0x10 = direction 16, facing right; 0x086354B0). The image is the road
    seen from the side (90 × 10; trees and a guardrail), and each scene
    chooses a different pair of images for the two versions.
  - Straight records and the direction of the next corner (four courses):
    all 13 ')' are followed by a left corner, all 5 '+' by a left corner,
    all 12 ',' by a right corner, and '*' by a right corner 17 times and a
    left corner 8 times. → ')' (first version = facing left) and '+'
    (second version because of the mix-up = facing right) both come before
    a left corner, yet the cars face opposite ways. However, '*' also uses
    the right-facing version in the 8 places before a left corner, so "match
    the direction of the next corner" is not followed consistently in the
    data either.

### Common record lists

Status: Confirmed.

- Entries 4 and up of 0x08759EA8 are common records called from the middle
  of a course (FUN_086231dc calls 0x08759EA8 + a fixed offset; used for
  animations). The code calls offsets 0x10–0xB8.
- List 47 (0x08640AA4) contains record 'i' but is never called (unused).
- Animations after the check: lists 32 and 33 'X' 'Y' (animations 40, 41)
  are called by the check result routine 0x086275C8 when the result is
  「ラインにのった」 "on the line" and bit 0 of check record +0x02 is 0;
  lists 36 and 37 '^' '_' (animations 48, 49) when a gutter run succeeds
  (result −1). Both are "tire close-up" animations (see
  [Tire close-ups](graphics.md#tire-close-ups)). Records '\' ']' (animations
  44, 45) have handlers but appear in no course record and no common record
  (unused).
- The routine of the last corner segment, 0x08627F44, calls list 46 'U'
  (0x08640A84) if the check record is 'E' or 'F', and lists 42 and 43 'S'
  'T' or 44 and 45 '[' 'Z' if it is 'C' or 'D' (for how it chooses, see
  [The last corner segment](race-mechanics.md#the-last-corner-segment)). The
  start handler of 'U', 0x08627414, sets the mark 0x03006058 "the previous
  corner was taken with a drift" (see
  [How the menus are built](race-mechanics.md#how-the-menus-are-built)).
- Also: lists 4–11 are the straight scenes ('-' '/', '.' '0', '1'–'6'; see
  [Straight scenes](#straight-scenes)), 20–25 are the corner entry menus
  ('G'–'L') and 26 and 27 are 'M' 'N' (messages of the check result).

## Characters

### Three kinds of numbers

Status: Confirmed.

| Number | Range | Used for | Examples |
| --- | --- | --- | --- |
| Character ID | 0–14 (15 is the Link battle opponent) | Rival runner struct +0x04. Indexes the AI, lines in battle, points and level tables. The same person has different IDs in different situations | Iketani 0, 1; Nakazato 2, 3, 4; Mako & Sayuki 5; Shingo 6; Keisuke 7, 8, 9; Sudo 10, 11; Ryosuke 12; Takumi 13; Bunta 14 |
| Person number | 1–15 (× 16 in the script) | Speaker, dialogue faces, name tags, and opcodes for phone calls, challenges and so on | 1 manager, 2 Iketani, 3 Itsuki, 4 Keisuke, 5 Kenji, 6 Kyoichi (Sudo), 7 Mako, 8 Nakazato, 9 Natsuki, 10 Ryosuke, 11 Sayuki, 12 Shingo, 13 Takumi, 14 Bunta, 15 Seiji |
| Slot | 0–8 | Free Battle opponents, the rival car performance table, unlock flags, battle records | 0 Takumi, 1 Iketani, 2 Nakazato, 3 Sudo, 4 Keisuke, 5 Ryosuke, 6 Mako & Sayuki, 7 Shingo, 8 Bunta |

- Conversion tables: character ID → person number × 16 (0x0863E8CA),
  character ID → slot (0x0863E8AC), person number → slot (0x0863E88C), slot
  → character ID (0x08450260, for Free Battle: 13, 1, 4, 11, 9, 12, 5, 6,
  14), person number → value for 0x03004A10 (0x0863E928). Each is read in
  one place (0x08450260 with `add pc`), except person number → slot
  (0x0863E88C), which is read in 6 places (0x0862B442, 0x0862B4B8,
  0x0862B510, 0x0862B582, 0x0862B73A, 0x0862B80A).
- Person number → slot (0x0863E88C) is used by the phone and challenge
  opcodes (24, 34, 38 and others). Takumi is slot 0, and the manager,
  Itsuki, Kenji, Natsuki and Seiji also point to slot 0. 16 is slot 1.
- Contents of 0x0863E8CA: character IDs 0, 1 → 32 (Iketani), 2–4 → 128
  (Nakazato), 5 → 176 (Sayuki), 6 → 192 (Shingo), 7–9 → 64 (Keisuke), 10,
  11 → 96 (Sudo), 12 → 160 (Ryosuke), 13 → 208 (Takumi), 14 → 224 (Bunta).
- Person number × 16 values in the script: 32 Iketani, 64 Keisuke, 96 Sudo,
  112 and 176 Mako and Sayuki, 128 Nakazato, 160 Ryosuke, 192 Shingo, 208
  Takumi, 224 Bunta.
- Dialogue face number (the face opcodes in the script) = face type × 0x1000
  + person number × 16 + expression.
- Seiji (person number 15) has a name tag and dialogue faces and speaks in the
  scene before the race with Sudo in chapter 19 (script 0x084B0DB4–). Around
  0x0851E4D0 there is a development expression test (not reached in normal
  play). He has no battle settings (character ID, AI, slot, car, battle face
  and lines). The animation in chapter 19 (script opcode 58) shows a special
  front view of the EVO III as Seiji's car (see
  [Cars in the race](graphics.md#cars-in-the-race)).
- Bunta (person number 14) shows neither a face nor a name tag in dialogue in
  normal play (see
  [Dialogue faces and name tags](graphics.md#dialogue-faces-and-name-tags)).

### Tables by character ID

Status: Confirmed.

| Table | Address and layout | Entries | Reads |
| --- | --- | --- | --- |
| Rival AI | 0x08759FB8 + ID × 0x18: six pointers [start type, line selection × 3, braking, corner]. One character is 4 + 0x240 × 2 + 0x6C0 + 0x5100 × 2 bytes (about 44 KB). The tables are packed with no gaps at 0x0875A1A0–0x087FC89B (see [Detailed ranges](rom-map.md#detailed-ranges)). The entry for ID 15 points into the Thumb code and is not a table | 15 | 6 places |
| Start type | Function table at 0x086428F4 (see [Start](race-mechanics.md#start)) | 5 | 1 place |
| Lines in battle | 0x08759F78 + ID × 4 → 14 entries × [line (13 × 6 map), palette (32 bytes) + face (7 × 8 map)]. The table for ID 15 (0x08642864) is 14 commentary lines and all its faces are 0 (see [Battle messages](text-and-script.md#battle-messages)) | 16 | 3 places (plus 8 in the check routine of record 'i') |
| Tuning points | 0x08540C4C + ID × 4 (win, loss; u16) | 15 | 1 place |
| Level progression | 0x08540C00 + ID × 2 (win, loss; u8) | 16 | 1 place |
| ID → person number, ID → slot | 0x0863E8CA, 0x0863E8AC (u16) | 15 each | 1 place each (script opcode 68) |

- IDs with special handling: 2 and 10 (the player leaves first and the rival
  chases from behind), 3 and 7 (the rival leaves first and the player chases
  from behind) (see [Start](race-mechanics.md#start)), and 15 (when
  0x030027AC is 0x19 = a Link battle). Nine routines branch on 2, 3, 7 and
  10: 0x08622C4C, 0x086236D0, 0x0862378C, 0x08623950, 0x0862DEC0,
  0x0862DFC4, 0x08634C18, 0x08635858 (start of animation 72: changes how the
  two cars are placed for ID 2) and 0x08636314 (start of animation 103:
  ID 10). Animations 72 and 103 are the animations of the scene before the
  start (record types 0x00 and 0x19) on Akina and Irohazaka (see
  [Special handling of character IDs 2, 10, 3 and 7](race-mechanics.md#special-handling-of-character-ids-2-10-3-and-7)).
  No other ID (0 and so on) gets special handling.

#### Code that branches on character ID 15

Status: Confirmed.

The Link battle opponent. **Character ID 15 changes only the lines in battle
(they become commentary). The rival AI tables (the entry for ID 15 points
into code) are not read at all in Link battles.**
- Where ID 15 is set: the battle start 0x08622C4C (0x08622D1A) calls
  0x0863150C(15, course) if 0x030027AC = 0x19 (screen mode 25 = Link
  battle), otherwise 0x0863150C(rival runner +0x04, course). → Only
  0x03004F94 (the character ID used for the AI and the lines) becomes 15. In
  single-player games it only takes 0–14. The rival runner +0x04 itself is
  not set to 15 (the Link battle setup at 0x080A4290– receives the rival's
  runner struct from the connected opponent).
- Reads of 0x03004F94 (10 places; of the 12 hits of the reference scan,
  0x086312A0 and 0x086313D4 are false positives in literal pools) and what
  happens in Link battles:

| Place | Routine | Link battle |
| --- | --- | --- |
| 0x0862F2E6, 0x0862F304, 0x0862F322 | Lines in battle (0x0862F2DC; table 0x08759F78 [ID]) | **Read → the ID 15 table 0x08642864 = 14 commentary lines** |
| 0x0862F49E | Rival start type (0x0862F490) | Not called (replaced by a wait at 0x0863D9BC from 0x0862389C) |
| 0x0863159C, 0x08631694 | Line selection tables 1 and 2 (0x08631580, 0x08631678) | Not called (replaced by 0x0863D9CC at 0x086243FE) |
| 0x086317EA | Line selection table 3 (0x08631770) | Not called (replaced by 0x0863D9CC at 0x08624C26) |
| 0x08631A6A | Braking (0x08631960) | Not called (replaced by 0x0863D9FC at 0x086258D8 and 0x08625B50; the rival's success check is not called either) |
| 0x08631B92 | Corner technique (0x08631AB0) | Not called (replaced by 0x0863D9FC in 'G'–'L' at 0x08626894, 0x08626B8C, 0x08626DE0) |
| 0x08631516 | 0x0863150C (where it is set) | – |

- The Thumb battle code checks for a Link battle (0x030027AC = 0x19) in 16
  places. Besides the replacements of the AI (7 places) and where ID 15 is
  set (1), they are waits at the start of records: 0x0863D9C4 ('/' '0' at
  0x08624300, '7' '8' at 0x08624A0C), 0x0863D9EC ('9' ':' at 0x086256F0,
  'C'–'F' at 0x08626518), 0x0863DA04 ('!' '"' at 0x08628390, '#' '$' at
  0x086284A4), and 0x0862479E, which skips 'e' (MAP display). The wait
  functions (0x0863D9BC–0x0863DA04) are veneers from Thumb to ARM.
- Tables with an entry for ID 15 are the lines in battle (16 entries) and the
  level progression (0x08540C00, 16 entries). The level, tuning point,
  person number and slot tables are indexed by rival runner +0x04, so they
  are never indexed with ID 15.
- Start types (AI table +0x00): [0, 2, 0, 1, 3, 2, 3, 1, 3, 3, 0, 3, 4, 3, 4]
  (IDs 0–14).
- Character IDs by situation (from script opcode 68 and the Free Battle
  table):

| Person | Character IDs and situations |
| --- | --- |
| Iketani | 0 (chapter 0: the first battle of a new game; Akina; 0x084FB500), 1 (chapter 1 0x08460F88, phone, challenges, Free Battle) |
| Nakazato | 2 (chapter 5: Akina; when 「バトルを申し込む」 "Challenge him" is chosen in the menu; 0x0846F864), 3 (start of chapter 6: when 「やり過ごす」 "Let him pass" was chosen in chapter 5; 0x0847A654), 4 (chapter 18, phone, challenges, Free Battle) |
| Mako & Sayuki | 5 (chapter 8, phone, Free Battle) |
| Shingo | 6 |
| Keisuke | 7 (chapter 12: Akagi; 0x084956A0), 8 (chapter 13 0x084A1B04, chapter 15 0x084A3E04, phone and challenges before chapter 19), 9 (chapters 22 and 23, phone from chapter 19, Free Battle) |
| Sudo | 10 (chapter 19: Irohazaka 0x084B0D40; chapter 20 0x084B91D8 when the course value 0x03006710 is 3), 11 (phone, challenges, Free Battle) |
| Ryosuke | 12 (chapter 24, Free Battle) |
| Takumi | 13 |
| Bunta | 14 (Free Battle) |

- Free Battle uses only IDs 1, 4, 5, 6, 9, 11, 12, 13 and 14. The other IDs
  (0, 2, 3, 7, 8, 10) are used only in fixed story situations.
- The development script not reached in normal play (0x0851D5B4–0x0851FCFB)
  has a 「CPUバトル」 "CPU battle" menu that tests IDs 0, 2, 3, 7, 8 and 10
  directly (0x0851F0D4–; see
  [Script not reached in normal play](story.md#script-not-reached-in-normal-play)).
- Example of the differences between two IDs of the same person (Iketani's 0
  and 1): start type (0 and 2), two of the start lines in battle (for ID 0,
  lines 0 and 1 are the same line, 0x080034C0; lines 2–13 are the same),
  the points and level tables, and the AI tables (line selection tables 1 and
  2 are the same, table 3 differs only in the 12 rows for Akina, and the
  braking and corner tables differ on all four courses). The person, slot and
  car are the same.

### Tables by slot

Status: Confirmed.

| Item | Address and layout | Entries | Notes |
| --- | --- | --- | --- |
| Rival car performance | Character car table 0x080A4B68 + slot × 32 | 9 | The slot number is the car table index |
| Rival car | slot & 7 | – | Bunta (slot 8) drives an AE86 |
| Free Battle opponent selection | The D-pad cycles through slots 0–8 (0x08453F44–). The upper limit "8" is written directly in the code in 3 places (`cmp #8` at 0x08454090, `movmi #8` at 0x084540AC, `cmp #8` at 0x08454260 = the check for Bunta in slot 8). Only slot 8 checks Bunta's unlock flag. The character ID is byte[0x08450260 + slot] at 0x08450218 | – | Screen mode 22 (0x084501A8) |
| Background of the selection screen | Map 0x084502B4 + slot × 0x4B2 (a full-screen image, 30 × 20), palette 0x08452D44 + slot × 0x200. The tiles are copied from the 256-color tile store (see [256-color tile store](graphics.md#256-color-tile-store)) | 9 | Both tables are addressed with `add pc` and followed directly by code |
| Unlock flags | 0x03004050[slots 0–7], 0x030047D8 (Bunta) | 9 | Saved in the header |
| Battle records | Story 0x030048B8 + slot × 16, Free Battle (saved car) 0x03004958 + slot × 16, and others (see [Battle records](#battle-records)) | 10 | 10 slots are saved |
| Scripts by slot | 0x03006770 (registered by opcode 34; 8 slots, slots 0–6 initialized; 0x03006790 right after it is the current challenge script), 0x03006730 (opcode 38; 8 slots; 0x03006750 right after it holds the shop unlock marks) | 8, 8 | Only 8 words of each are saved (0x0862A260). The challenger draw (0x0862B840) checks bits 0–31 of the phone book and reads 0x03006730 + i × 4, but only 8 slots hold meaningful values |
| Phone book and people called today | 0x03006754 (phone book; also the candidates for challenge calls), 0x030067A8 | 32 | |
| Ending | Switches the image by the total number of losses against 8 people (0x080A7FB4) | 8 | |

- Story battle setup (0x080A3EB0): rival +0x10 = 0x03004A24 = 0x030067B0
  (slot), rival +0x04 = 0x03006760 (character ID from opcode 68).

### Battle records

Status: Confirmed.

There are four sets, each with entries of 16 bytes (u32 × 4) in the same
layout: **[battles, wins, losses, battles without a result]**.

| Set | Location | Saved | Updated by |
| --- | --- | --- | --- |
| Story | 0x030048B8 + slot × 16 (10 slots) | Save slot +0x250– (written at 0x0801B67C, read at 0x0801BA0C) | 0x0853FDF8– (result screen, mode 23) |
| Free Battle (saved car) | 0x03004958 + slot × 16 (10 slots) | Save slot +0x400– (0x0801B780, 0x0801BB10) | 0x085409DC– (mode 28) |
| Free Battle (normal car) | 0x02030040 + car × 0x90 + slot × 16 (8 cars × 9 slots; inside the save header) | Header (SRAM 0x0040–) | The same routine; it writes here when the car selection cursor 0x03004A2C is below 8 |
| Link battle | 0x03004A00 (one entry) | **Not saved** (see the note below) | 0x08540180– (mode 33) |

- How they are updated (the same form in all three places): if battles + 1
  exceeds 999, no field is incremented. Otherwise the new number of battles
  is stored and 1 is added to one field chosen by the result 0x03004648. →
  Wins, losses and the fourth field all stop at 999 together with the number
  of battles.

| Result 0x03004648 | Story (0x0853FE0C–) | Free Battle (0x08540A1C–) and Link battle (0x085401BC–) |
| --- | --- | --- |
| 1 | Wins | Wins |
| 2 or more | Losses | Losses |
| 0 or less | Losses | Fourth field (`bmi` after `cmp #1`; 0x08540A80, 0x0854021C) |

- **The fourth field counts "battles whose result was still 0 when the result
  screen was reached".** The story records have no code that adds to the
  fourth field, so it is always 0.
- The result is cleared to 0 by the battle setup and set to 1 or 2 by the
  goal routine (see [Win and loss](race-mechanics.md#win-and-loss)). **In
  normal play there is no way to reach the result screen with a result of 0,
  so the fourth field never increases.** Confirmed (static analysis):
  1. Only the end of the battle screens (mode 1 0x080A3EB0, 24 0x080A4190,
     25 0x080A4210; at 0x080A3F38, 0x080A41E8, 0x080A4274) moves to the
     result screens (modes 23, 28, 33) (the whole ARM range was searched for
     `mov rN, #0x17 / #0x1C / #0x21`; the 0x1C at 0x080A4790 is a link data
     type. The values requested by script opcode 10 do not include 23, 28 or
     33).
  2. The three battle screens call 0x080A51A8 (which clears the result) at
     the start, repeat every frame until the mark that ends the screen,
     0x030027B0, is set, and then move to the result screen.
  3. Eight instructions in the whole ROM write 0x030027B0: 0x0800048C
     (clears it), 0x080004BC (sets it; called from load 0x080B1100, Link
     battle car selection 0x0854DE8C and the garage 0x0854F8F4), the save
     screen 0x0801F46C, the end of a fade 0x08028BD0 (only when fade +0x10
     is 1), the data exchange before a Link race 0x080A44A8 (to leave its
     small loop 0x080A4290; it is cleared again with 0x0800048C afterwards)
     and the script stop 0x0862A520, 0x0862A548.
  4. Four routines set fade +0x10 to 1: 0x08028EF0, 0x08028F00, 0x08028F54
     and 0x08029038 (0x08029030). Only 0x08028F54 is called from battle
     code, and only by the last record of a course (0x08628670 →
     0x0863DA0C). 0x08028F00 (48 places) and 0x08028EF0 (9 places) are
     called by menus, result screens and the like, not by battle code.
     0x08029030 is used only as the script stop routine (0x03006700), and
     the script does not run during a battle. Nothing holds the three as
     values either.
  5. 0x0844E2CC, called by the story and Free Battle loops, is the MAP
     display (when 0x030047C0 ≠ 0 it draws the course map, waits for A, B,
     SELECT or START, sets 0x030047C0 = 0 and 0x030047C4 = 2 and returns)
     and does not end the screen.
  6. Before the last record is reached, the goal animation that decides the
     result has always ended (see
     [Win and loss](race-mechanics.md#win-and-loss)). → The result is always
     1 or 2 when the result screen is reached.
  7. A link error goes to mode 34 (Link Error) through 0x0800046C, not
     through the result screen. A soft reset goes to the title.
  - No screen shows it either, so it is probably an unfinished field for
    "draws" (Speculative: intent) (among the sprites after the goal there is
    also an unused "Draw", 0xFD4; see
    [Win and loss](race-mechanics.md#win-and-loss)).
- Reads and writes of the fourth field: only 0x08540A98 and 0x08540234 add
  to it. It is cleared by the initializations (0x0854D318–, 0x0855608C–,
  0x0854D51C–, 0x0801B33C–, 0x08025B24–). It is copied as it is by saving and
  loading, by the backup in the ending (0x080A7E88–0x080A7ECC; see
  [Ending](story.md#ending)) and by mode 20 (see the note below). As an
  exception, the "start from the beginning" initialization at 0x08556120–
  fills 0x03004958 with the value of the experience remainder (bug 8 in
  [known-bugs.md](known-bugs.md); the experience remainder is always 0, so
  the result is 0).
- None of the places that read and display the records reads the fourth
  field: the result screen (0x0853BD58–; shared by the story, Free Battle and
  Link battles) and mode 30 (0x08550318–) show battles, wins and losses; the
  Free Battle opponent selection (0x084540D4–) shows wins and losses; the
  image switch in the ending (0x080A7F78–) uses the total story losses over
  8 slots.
- 0x0854D51C– clears 9 slots of 0x03004958 to 0 when a normal car is chosen
  in the Free Battle car selection.
- The only constants that point into the four sets are 0x030048B8,
  0x030048C0 (losses for the ending), 0x03004948, 0x03004958, 0x03004A00 and
  0x02030040.
- **The Link battle record (0x03004A00) is not saved.** Confirmed. It is a
  running total since power-on (or the last soft reset) and exists only in
  RAM.
  - Only two instructions point to 0x03004A00: the display on the result
    screen (0x0853BD08) and the update after a Link battle result
    (0x085401B8; mode 33). Saving (0x0801B5E0–) and loading (0x0801B940–)
    only copy fixed ranges, the story records (10 slots from 0x030048B8) and
    the Free Battle records (10 slots from 0x03004958, up to 0x030049F7),
    and do not reach 0x03004A00. The header-only save (0x0801B554) does not
    include it either.
  - Nothing clears it either (not the full initialization at 0x0854D314, nor
    "start from the beginning" at 0x08556038). It becomes 0 only when IWRAM
    (0x03002080–0x03007EEF) is cleared at boot and on a soft reset. Loading
    data (including the three loads when entering the car selection) does not
    change it, so it keeps increasing while the players choose "once more".
- **Backup of slot 9 in mode 20 (Link battle car selection)**
  (0x0854DD10–0x0854DD3C). Confirmed (behavior) / Speculative (reason): around
  0x0854CDF4, which loads save slots 1–3 when entering the car selection (see
  [New game initialization](story.md#new-game-initialization)), the 16 bytes
  at 0x03004948 (slot 9 of the story records, 0x030048B8 + 9 × 16) are pushed
  and restored. The load overwrites all 10 slots, so only slot 9 returns to
  its value from before (slots 0–8 keep the values of the last save slot
  loaded). Mode 19 has no such code.
  - Nothing uses slot 9: this is the only instruction that points to
    0x03004948. The places that index the story records by slot (result
    screen 0x0853BCEC, update 0x0853FDF8–, the battle record screen) use the
    slots 0x03004A24 and 0x03004A80 (0–8), and the ending uses 8 slots. Only
    saving and loading (10 slots) and the initializations (clearing to 0)
    touch slot 9.
  - → A pointless backup. Probably a leftover from a stage of development
    when the Link battle record (now 0x03004A00) was kept in slot 9 of the
    story records (Speculative). If so, the code protected it from being
    erased by the loads.
