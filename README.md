# Initial D: Another Stage (GBA) – Technical Documentation

Technical documentation and a telemetry script for *Initial D: Another Stage*
(頭文字D Another Stage), a Japan-only racing game for the Game Boy Advance.

> **No ROM data is included.** You need your own copy of the game.

## Version

1.1 (see [CHANGELOG.md](CHANGELOG.md)). The documents were translated from
the author's Japanese research notes, which are included in
[japanese/](japanese/README.md). Corrections and additions are welcome (see
Contributing).

## Contents

| File | Description |
| --- | --- |
| [docs/rom-map.md](docs/rom-map.md) | ROM layout, boot, code ranges, addresses of tables and data, free space |
| [docs/ram-map.md](docs/ram-map.md) | EWRAM and IWRAM variables, stack and interrupts |
| [docs/sram-map.md](docs/sram-map.md) | Layout of the save data (32 KB SRAM), save and load routines |
| [docs/data-structures.md](docs/data-structures.md) | Runner and battle structs, car tables, parts, course records, character numbers and tables |
| [docs/race-mechanics.md](docs/race-mechanics.md) | Ratings, start, straights, menu time limits, line selection, braking sections, corners, commands, rival AI, Link battle races, win and loss, points, level |
| [docs/story.md](docs/story.md) | Screen modes (mode select, Link battles), a story day (garage, phone, challenges), hidden character conditions, flags, the development menu |
| [docs/text-and-script.md](docs/text-and-script.md) | Dialogue text and character tables, the 74 script opcodes, battle messages, music and sound effects, sound driver (m4a) part names |
| [docs/graphics.md](docs/graphics.md) | Sprite drawing and numbers, dialogue faces and name tags, cars and tire close-ups, screen images, the 256-color tile store, illustrations, the course map screen, course scenes |
| [docs/known-bugs.md](docs/known-bugs.md) | Bugs and possible bugs in the original game |
| [docs/glossary.md](docs/glossary.md) | Japanese–English glossary used throughout the documents |
| [data/cars.csv](data/cars.csv) | Car values (character cars and story base) |
| [data/parts.csv](data/parts.csv) | Tuning part names, prices, effects and the chapter where each becomes available |
| [tools/telemetry.lua](tools/telemetry.lua) | mGBA script that shows the race state while playing |
| [japanese/](japanese/README.md) | The original Japanese documents (日本語版). The same content as `docs/` and `data/`, which were translated from them |

## Key findings

| Topic | Summary | Where |
| --- | --- | --- |
| Initial car performance | The first car chosen makes a clear difference. The AE86 has the highest p5C (lightness); the BNR32 has the highest power and p60 | [Story base table](docs/data-structures.md#story-base-table), [cars.csv](data/cars.csv) |
| Parts | 8 categories × 2 parts. Only the power increase depends on the car. More expensive parts have larger effects. The shop stock grows by category from chapter 5 to chapter 19 | [Parts](docs/data-structures.md#parts), [parts.csv](data/parts.csv) |
| Battle checks | The ratings S1–S3 include the current tire and brake values. A command always succeeds if spirit is at least its cost. A corner is decided by "entry speed − speed limit", and S3 has almost no effect. The level only affects the maximum spirit | [race-mechanics.md](docs/race-mechanics.md) |
| Rubber banding | Yes. When the gap exceeds 5 cars, the car behind is pulled along. A car on the same line cannot pass. The car behind recovers more spirit | [Blocking and rubber banding](docs/race-mechanics.md#blocking-and-rubber-banding) |
| Hidden characters | Bunta: the "small talk" with the manager in chapter 24 plus a win in the final battle. Ryosuke: appears in Free Battle after one race in the story. In the story, the player races him in chapter 24 if no battle is arranged with anyone that day | [story.md](docs/story.md) |
| Driving techniques | Only the gutter runs (corners with a gutter) and the reverse drift (the corner after a switchback without a straight; none on Akina) are limited by the course. The others depend on the corner type | [Commands](docs/race-mechanics.md#commands) |

## Target ROM

| Item | Value |
| --- | --- |
| Internal title | `INIDAS` |
| Game code | `AINJ` |
| Maker code | `BF` |
| Header checksum | `0xEF` |
| Size | 8 MiB (8,388,608 bytes) |
| CRC32 | `23110A94` |
| SHA-1 | `ABC8A136E00E38132BF07D38CF28E52A2719FAB9` |
| Save type | 32 KB SRAM (`SRAM_V112`) |

## Conventions

### Status labels

Items in the documents carry one of these labels. When a section says
"Status: Confirmed", everything in it is Confirmed unless noted otherwise.

| Label | Meaning |
| --- | --- |
| Confirmed | Verified by reading the code and data. This includes values checked in an emulator or in the author's race logs |
| Speculative | There is evidence, but it is not conclusive |
| Not investigated | Not examined yet |

- "Also confirmed in an emulator" marks items that were also checked while the
  game was running.
- "Not confirmed in an emulator" marks important items that have only been
  checked by static analysis.

### Addresses

- ROM addresses are GBA bus addresses (`0x08000000` and up).
  File offset = address − `0x08000000`.
- RAM addresses: EWRAM `0x02000000` and up, IWRAM `0x03000000` and up.
- Addresses are written in hexadecimal with `0x` and 8 digits, for example `0x0863FFEC`.
- Offsets inside a struct are written as `+0x44`.
- "Thumb" code is compiler output and "ARM" code is hand-written assembly.
  Names such as `FUN_0862989c` are the ones Ghidra assigned.
- Units of speed and position are in
  [Units](docs/race-mechanics.md#units).

### In-game text

In-game text is quoted in Japanese followed by an English translation, for
example 「ブレーキングは!?」 "Braking?!". The translations are for reference
only. Full transcriptions of the game's text are not included.

## Telemetry script

`tools/telemetry.lua` shows the state of both cars while you race. It only
reads memory and never changes the game.

1. Use mGBA 0.10 or later.
2. Start the game, then open **Tools > Scripting**.
3. In the scripting window, choose **File > Load script** and select
   `tools/telemetry.lua`.
4. Start a race. Two buffers appear in the scripting window:
   - **Race status**: speed, top speed, corner speed limit, the selected and
     active commands, tire, brake and spirit, ratings, the gap and the last
     corner check result. Updated every 4 frames.
   - **Corner log**: one summary per corner (braking, entry speed, limit,
     result, exit speed and the gap before and after).

The gap is in car lengths; a positive value means you are ahead.
"diff" is speed minus the corner speed limit (km/h). "accel at" is the point
in the corner where the car starts accelerating.

## How this was researched

- Static analysis with Ghidra and Capstone-based scripts.
- Dynamic analysis in mGBA 0.10 (GDB stub watchpoints and Lua scripting).
- Values shown on the in-game HUD were compared with the values in memory.
- Much of the later research is static analysis only. Items that were also
  checked in an emulator are marked as such.

## Use of AI

This documentation was produced with the help of a large language model
(Claude by Anthropic). The model performed much of the analysis, drafted the
notes and translated them from Japanese into English.

The author played test races in mGBA and checked the race behavior described
here with the telemetry script. The author reviewed the documents but did not
verify each item independently.

## License

- Documentation (`README.md`, `docs/`, `data/`, `japanese/`): [CC BY-SA 4.0](LICENSE).
  Code snippets inside the documents are covered by the same license.
- Tools (`tools/`): [GPL-3.0-or-later](tools/LICENSE).

## Contributing

Corrections and additions are welcome through Issues and Pull Requests.
Please do not attach ROMs, save files, save states or any other game data.

## Disclaimer

This project is not affiliated with the copyright holders of *Initial D* or of
the game. All trademarks belong to their respective owners.
