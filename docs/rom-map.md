# ROM Map

What is where in the ROM (8 MB). Addresses are bus addresses (0x08…). The
contents of tables and data are described in the document for each topic.
Status labels are explained in the [README](../README.md#status-labels).

## Overview

- The size is 8 MB (0x800000). The last 2,800 bytes (0x087FF510–) are 0xFF
  padding. Confirmed.
- Overall layout (the ranges are contiguous, with no gaps):

| Range | Content | Status |
| --- | --- | --- |
| 0x08000000–0x080000BF | ROM header (see [Target ROM](../README.md#target-rom)) | Confirmed |
| 0x080000C0–0x08001E1F | ARM code (boot, interrupts, screen dispatch, drawing) and the sources copied to IWRAM at boot. The last instruction is at 0x08001E18; 0x08001E1C–0x08001E1F is its literal (0x03004008) | Confirmed |
| 0x08001E20–0x0800C8D7 | Maps of the battle messages (297 entries: 24 faces with palettes, 231 of 13 × 6, 28 of 13 × 2, 14 of 7 × 8. The first is Bunta's battle face at 0x08001E20. Includes the command names at 0x08008F98– and the "MAP表示" image at 0x0800C838) | Confirmed |
| 0x0800C8D8–0x0800CD37 | Seven tachometer dials, one per car (13 × 6, palette 13). Table 0x0853AAE0 selects the dial from the car (S13 and SILEIGHTY share one). Drawn through the message queue (0x08001BB8) | Confirmed |
| 0x0800CD38–0x0800D023 | ARM code (see [Code at 0x0800CD38– and 0x0800D2CC–](#code-at-0x0800cd38-and-0x0800d2cc)) | Confirmed |
| 0x0800D024–0x0800D2A3 | Name tag maps (16 entries × 0x28; 6 × 3, palette 14; drawn by 0x0800CF48) | Confirmed |
| 0x0800D2A4–0x0800D2C3 | 7 × 2 map of the seven characters 「・！。？、（）」 (seven tiles for the upper row and seven for the lower row). The table of characters that stop the voice and the mouth animation in dialogue (see [Dialogue text](text-and-script.md#dialogue-text)). Pointed to by the dialogue routines at 0x080019EC and 0x08001B08 | Confirmed |
| 0x0800D2C4–0x0800D2CB | 1 × 2 map [0x17, 0x17] (blank tile). Compared as the mark where the main character's name is inserted (0x0800161C); 0x08001550 also fills the message area (0x0600F850–) with this tile | Confirmed |
| 0x0800D2CC–0x0800D47B | ARM code (see [Code at 0x0800CD38– and 0x0800D2CC–](#code-at-0x0800cd38-and-0x0800d2cc)) | Confirmed |
| 0x0800D47C–0x0801B25B | Dialogue font (1,775 tiles) | Confirmed |
| 0x0801B25C–0x0801B27B | Save signature `INITIAL-D Another Stage for GBA` | Confirmed |
| 0x0801B27C–0x0802FB27 | ARM code (save and load, sprite drawing, fades and more), sources copied at boot (0x0802625C, 0x080266BC, 0x08026D34, 0x0802F588), dialogue face palettes (0x080290C4–0x0802CD03) and car colors (0x0802CDF4–) | Confirmed (boundaries in [Boundaries between code and tables](#boundaries-between-code-and-tables)) |
| 0x0802FB28–0x08096D47 | Battle tiles (4bpp) | Confirmed |
| 0x08096D48–0x080B1537 | ARM code and tables (garage, custom, battle setup, car tables, course selection, loading screen, title, GAME OVER, ending and more) | Confirmed (boundaries in [Boundaries between code and tables](#boundaries-between-code-and-tables)) |
| 0x080B1538–0x081786B7 | 4bpp tiles of the race backgrounds and illustrations (25,484 tiles) | Confirmed |
| 0x081786B8–0x081CF8A9 | Illustrations (426; the first, at 0x081786B8, is an empty image) | Confirmed |
| 0x081CF8AA–0x081CF8AB | Padding (2 bytes) | Confirmed |
| 0x081CF8AC–0x083048EB | Small sprite tiles (256 colors) | Confirmed (start) / Not investigated (the highest tile number used, and whether the end is really 0x083048EB) |
| 0x083048EC–0x083D86EB | Large sprite tiles (256 colors, about 13,600 tiles) | Confirmed |
| 0x083D86EC–0x0844AA7B | Sprite table (0x9000 pointers, up to 0x083FC6EB) and composition data (numbers 0–0xFFF at 0x083FC6EC–0x0841B579, cars at 0x0841B57A–0x0844AA7A) | Confirmed (ranges) / partly Not investigated (some of the composition data for numbers 0–0xFFF; see [Small sprite numbers](graphics.md#small-sprite-numbers)) |
| 0x0844AA7C–0x0844E2CB | Course maps (4 × 0xE14) | Confirmed |
| 0x0844E2CC–0x0845A91B | Code and tables for the course map screen (0x0844E2CC), Link, link error, opponent selection, shop, part prices, the entry of the chapter map (0x0845A814) and more | Confirmed (boundaries in [Boundaries between code and tables](#boundaries-between-code-and-tables)) |
| 0x0845A91C–0x0852CB67 | Script and dialogue maps (3,072 maps at 0x0845AD24–0x0852CB67) | Confirmed |
| 0x0852CB68–0x0852CB87 | 32 bytes of 0 | Confirmed |
| 0x0852CB88–0x0853A947 | Second font (8 × 8, 4bpp, colors 1 and 2, 1,774 tiles; kana first, then kanji). Nothing loads it | Confirmed (range; no pointers) / Speculative (unused) |
| 0x0853A948–0x0853B867 | Code and tables for the tachometer sprite before the start (revving) (see [Tachometer before the start](#tachometer-before-the-start)) | Confirmed |
| 0x0853B868–0x08556B0B | Code and images for results, points, level, garage, car selection, name entry, mode select and more | Confirmed (boundaries in [Boundaries between code and tables](#boundaries-between-code-and-tables)) |
| 0x08556B0C–0x08622C4B | 256-color tile store (numbers 0–13060; images for dialogue backgrounds, title, car selection, opponent selection, results, course selection, ending and other screens) | Confirmed |
| 0x08622C4C–about 0x0863DAC3 | Thumb code compiled from C (battle, script VM, rival AI, sound driver at about 0x0863B000–0x0863D300). The end, 0x0863D9A4–0x0863DAC3, is veneers called from ARM | Confirmed |
| 0x0863DAC4–0x0864835B | Battle and script tables (opcode table, cost table, record handler table, course records, per-car tables, scene tables, animation table and more). 277 addresses are pointed to (see [Boundaries between code and tables](#boundaries-between-code-and-tables)) | Confirmed |
| 0x0864835C–0x08759CF3 | Sound (instrument table, drum kit, player table, song table, 73 waveforms, song and sound effect data) | Confirmed |
| 0x08759CF4– | Save type string `SRAM_V112` | Confirmed |
| 0x08759E10–about 0x0875A19F | Tables for menus, courses, rival AI, lines in battle and more | Confirmed |
| 0x0875A1A0–0x087FC89B | Rival AI tables (15 characters, IDs 0–14) | Confirmed |
| 0x087FC89C–0x087FDFCF | Arguments of the scene tables (lists of illustration addresses, scroll values and more) and values pointed to from 0x08643BF8– and 0x086344D0– | Confirmed |
| 0x087FDFD0–0x087FF273 | Tables (0x087FDFD0 shape table for the overlap of the two cars, 0x087FF1D0 car direction snapping, 0x087FF250 four step handlers for motion scripts, 0x087FF260 five scene drawing methods) | Confirmed |
| 0x087FF274–0x087FF50F | Leftover from an older build (668 bytes; not pointed to from anywhere; see [Free space](#free-space)) | Confirmed (no pointers) / Speculative (older build) |
| 0x087FF510–0x087FFFFF | Free (0xFF) | Confirmed |

- The entropy (per 64 KB) is high in 0x08670000–0x0871FFFF (7.4–7.9 bits per
  byte; 8-bit PCM waveforms) and 0x081B0000–0x081CFFFF (7.1–7.4; the
  illustrations). Confirmed. Nothing looks like a block of compressed data
  (see [Compression](#compression)).

### Detailed ranges

Status: Confirmed.

| Range | Content |
| --- | --- |
| 0x080B1538–0x081786B7 | Illustration tiles (0x080B1538 + number × 32). The highest number used by the maps of the 426 illustrations is 0x638B, and the area ends exactly at 0x081786B8 |
| 0x081786B8–0x081CF8A9 | Format of an illustration: "palette (32 bytes) + [w, h, ?, 0] + u16[w × h]". Widths are 30, 35, 38, 40, 60, 64, 74, 90 and 120; heights are 10–32. 418 illustrations are pointed to by scene table arguments (0x087FC89C–) or script opcodes 41, 42 and 71. The 8 below are not pointed to from anywhere |
| 0x0817F422, 0x0817FD76, 0x08181FAA, 0x081828FE, 0x08182F36, 0x0818356E, 0x0818832A, 0x08188962 | Illustrations not pointed to from anywhere (38 × 10, 796 bytes each; their addresses appear nowhere, aligned or not). Probably unused (Speculative) |
| 0x0864835C–0x0864895B | Instrument table (128 entries × 12 bytes) |
| 0x0864895C–0x08648B07 | Drum kit instruments (keys 36 and up). Instrument 127 (type 0x80) points to 0x086487AC and is indexed by key × 12, so keys 0–35 overlap the end of the instrument table and key 36 onward is here. Points to 13 waveforms (0x0872EB5C–) |
| 0x08648B08–0x08648B37 | Player table (4 entries) |
| 0x08648B38–0x08648DF7 | [song header address, player number] × 88. Read by the sound driver (0x0863C080 and others). Unused numbers point to 0x08648DF8 (an empty song). That this is the song table is Speculative |
| 0x08648DFC–0x087538AB | 73 waveforms (60 for the instrument table = 0x08648DFC–0x0872EB5B, 13 for the drum kit = 0x0872EB5C–0x087538AB), packed with no gaps |
| 0x087538AC–0x08759CF3 | Song and sound effect data (tracks and headers; for example, the header of song 3 is at 0x08754F44) |
| 0x0875A1A0–0x087FC89B | Rival AI tables. 44,356 bytes per character = start type (4) + line selection tables 1 and 2 (576 × 2) + table 3 (1,728) + braking (20,736) + corner (20,736). The order is IDs 14, 0, 1, 7, 8, 9, 10, 11, 5, 2, 3, 4, 12, 6, 13. The entry for ID 15 (0x08759FB8 + 15 × 0x18) points into the Thumb code and is not a table |
| 0x0852CA74–0x0852CB67 | The last dialogue map (20 × 6) |
| 0x087FDFD0–0x087FF1CF | Shape table for the overlap of the two cars (64 directions × 0x48). A 104 wide × 256 long rectangle (256 long is in units of twice the longitudinal position, where 0x20000 = one car length) rotated by each direction: [0] half width, [1] half length (bounding box), [2, 3] leftmost corner, [4, 5] rightmost corner, [6, 7] front corner, [8, 9] rear corner (all x, y). The values match the rotation (Confirmed). [10–17] are the slopes of the edges (× 65536) (Speculative). For how it is used, see [Overlap of the two cars in a corner](race-mechanics.md#overlap-of-the-two-cars-in-a-corner) |
| 0x087FF250–0x087FF25F | Four step handlers for motion scripts: 0x08639C30 (set a value), 0x08639BD0 (add), 0x08639D24 (ease toward), 0x08639E18 (set a position). Read by the routines that advance a motion script, 0x08639E58 and 0x08639F28 (0x08639EB4, 0x08639FD4) |

### Code at 0x0800CD38– and 0x0800D2CC–

Status: Confirmed.

ARM code whose addresses are stored in IWRAM function pointers at the start of
a battle (0x08629EF0–0x08629F22) and called from the Thumb battle code.

| Address | Stored at | Content |
| --- | --- | --- |
| 0x0800CD38 | 0x030066C8 | Highlights a menu row |
| 0x0800CE1C | 0x030066E8 | Calls 0x080015B0 with 0x0600F850 and sets a flag to 1 (what the flag means is Not investigated) |
| 0x0800CE44 | 0x030066D0 | Removes the highlight from all rows |
| 0x0800CF30 | 0x03006704 | Stores the name tag number at 0x03004004 (if 0, 0x0800CEDC removes the name tag) |
| 0x0800CF48 | – | Draws the name tag (map 0x0800D024 + (number − 1) × 0x28). Called with `bl` from the message routines (0x08000D78, 0x08000E10) |
| 0x0800D2CC | 0x030066F8 | Copies OBJ palette 0 from 0x0802D45C |
| 0x0800D2FC | – | Blinking routine (a version that is not used anywhere) |
| 0x0800D3AC | – | Blinking routine (shows sprite 0xFEB at (232, 152)). Used from 0x0800166C |

### Tachometer before the start

Status: Confirmed.

0x0853A948–0x0853B867 holds the routine for the tachometer sprite shown
before the start (record type 0x01; revving the engine), 0x0853A948, and its
tables: pitch 0x0853A9A8, engine sound number 0x0853AAB8, y 0x0853AAC0, dial
map table 0x0853AAE0, fall rate 0x0853AB54, rise rate 0x0853AC14, ceiling
0x0853AC34, rev limit per car 0x0853AC54 (8000, 8000, 8000, 7500, 8500,
7500, 8000, 9500), return rate 0x0853ACA0, needle tiles 0x0853ACB0 (32 ×
64 bytes), composition 0x0853B4B0, palettes 0x0853B6FC and 0x0853B708, needle
angle 0x0853B80C (scale 0x0853B848, offset 0x0853B858). If bit 1 of byte 0 of
the parts (the complete engine) is set, the faster rise and fall rates are
used.

### Boundaries between code and tables

Status: Confirmed.

- The ARM ranges were split into instructions, literals and unreachable bytes
  by following branches from the entry points (0x080000C0, the 12 pieces
  copied to IWRAM, the screen mode dispatch and candidate function pointers).
  Bytes (instructions / literals / unreachable):

| Range | Instructions | Literals | Unreachable |
| --- | --- | --- | --- |
| 0x080000C0–0x0800D47B | 7,304 | 584 | 46,316 (mostly battle messages) |
| 0x0801B27C–0x0802FB27 | 17,692 | 1,268 | 65,180 |
| 0x08096D48–0x080B1537 | 23,336 | 2,016 | 83,176 |
| 0x0844E2CC–0x0845A91B | 7,128 | 676 | 42,964 |
| 0x0853A948–0x08556B0B | 27,376 | 2,320 | 85,444 |

- Each of the 139 unreachable areas was annotated with what points to it and
  what the documents say about it. Almost all of them are per-screen images
  (tiles, maps, palettes) and tables. The 47 areas not described in the
  documents are also per-screen images.
- **ARM instructions not pointed to from anywhere** (unused code):
  - 0x08000E64 (16 bytes), 0x08000F04 (12; an entry that jumps to
    0x03000B00, used only by the routine that is never called, 0x080AA354)
  - 0x0800D2FC (12), 0x0800D30C (4): the unused blinking routine
  - 0x08028DE4, 0x08028E24 (4 each), 0x08028FA4 (64; sets BLDCNT and more)
  - 0x080A4164–0x080A4177: a third entry in the same form as "Lose" and
    "Win" (sprite 0xFD4; see [Win and loss](race-mechanics.md#win-and-loss))
  - 0x080A4FC0 (112): a debug display that prints the numbers at 0x03004798
    to 0x0600F800–
  - 0x080AD930 (48) and 0x080ADB1C (96), which it calls
  - 0x0844F53C (84)
  - 0x0855562C (56): redraws background 7 (the routine that is never called
    in [256-color tile store](graphics.md#256-color-tile-store)). Table
    0x085557A8 (8 bytes) is used only by it
  - Other fragments of 4–12 bytes (0x080A4504, 0x0854CEFC, 0x0854DCB8,
    0x0854DDC0, 0x0854E6AC, 0x0854F92C). Some may be reached by jumps the
    tracing tool cannot follow (such as calls through tables) (Speculative)
- **Unused data**: 0x080285F0–0x08028AC3 (a 30 × 20 map of
  「データがありません。」 "There is no data." and the palette at 0x08028AA4).
- Table area 0x0863DAC4–0x0864835B (277 addresses that are pointed to, and
  the number of bytes to the next one):
  - There are several "blocks of constants" that consist only of addresses
    and are not pointed to from anywhere (0x0863DAC4–0x0863E347,
    0x08642908–0x08642AD7 and others). Addresses mentioned in the documents,
    such as 0x0863E4AC, are copies inside these blocks. Probably literal
    pools left by the compiler (Speculative; which functions they belong to
    has not been determined).
  - Strings "542123" (0x0863DBE4) and "432123" (0x0863E3FC).
  - Small tables: 0x0863E648 (slot → person, 16 entries), 0x0863EAA8,
    0x0863EBC4, 0x0863F474 and 0x0863F480, 0x0863F4FC (positions of the
    places on the chapter map [person number]).
  - The record handler table, the common record lists, the order of course
    records and scenes, the dialogue tables, the animation data and the order
    of the scene tables can also be traced in this list.
  - The last two: **0x08648084–0x08648113 = the source of the sound driver
    jump table** (36 entries; 0x0863B7B4 copies it to RAM 0x030079D0–) and
    **0x0864832C–0x0864835B = the table of extended music commands** (12
    entries; [0] and [3] are the same; used by 0x0863D3A4. Probably m4a's
    xcmd table; Speculative (name)).
- These three lists are tables of addresses made from the ROM, so they are
  not distributed.

## Boot and copies to IWRAM

Status: Confirmed.

- The entry point is 0x080000C0. The bottom of the user stack is 0x03007F00
  (set at boot, 0x080000F0–).
- At boot (0x08000128–) the 12 pieces below are copied to IWRAM. The
  destinations are packed with no gaps and fill 0x03000000–0x0300207F. In some
  cases more bytes are copied than the routine needs (the extra bytes are
  probably unused; Speculative).

| Destination | Source | Size | Content |
| --- | --- | --- | --- |
| 0x03000000 | 0x08000ADC | 0x100 | Interrupt entry |
| 0x03000100 | 0x0802625C | 0x500 | Small sprite drawing |
| 0x03000600 | 0x0800133C | 0x300 | Background drawing (race scenes, illustrations). Collects tile addresses in the list at EWRAM 0x02000000– |
| 0x03000900 | 0x08000FFC | 0x200 | Copies the tiles in that list to VRAM by DMA during V-blank |
| 0x03000B00 | 0x08000F10 | 0x200 | A version of the 256-color background loader that copies each tile only once (unused; see [256-color tile store](graphics.md#256-color-tile-store)) |
| 0x03000D00 | 0x08001C08 | 0x200 | Battle message drawing (0x03000D7C = ROM 0x08001C84) |
| 0x03000F00 | 0x0802F588 | 0x200 | 4bpp background (battle tiles) drawing |
| 0x03001100 | 0x080266BC | 0x680 | Large sprite drawing |
| 0x03001780 | 0x0800157C | 0x600 | Dialogue text drawing |
| 0x03001D80 | 0x08001D4C | 0x100 | – |
| 0x03001E80 | 0x08026D34 | 0x100 | Drawing of sprites with negative numbers (dispatched from 0x080260A0) |
| 0x03001F80 | 0x08000E88 | 0x100 | 256-color background drawing (the base constant of the tile store is at 0x03001FF8) |

## Code

Status: Confirmed.

- Hand-written ARM assembly: engine, screens, drawing, saving and more. The
  screen mode dispatch is at 0x080002E8 (see
  [Screen modes](story.md#screen-modes)).
- Thumb code compiled from C (without optimization): about
  0x08622C4C–0x0863DAC3. The first function is the battle start
  (0x08622C4C). Battle, script VM (0x0862D038) and rival AI (0x086318C0–).
  - 0x08622000–0x08622C4B is the end of the 256-color tile store, not code
    (used by the image of the all-wins ending; no `bl` or address points into
    this range). In a Ghidra decompilation, FUN_086221e8, FUN_086221ea,
    FUN_086221ee and FUN_08622220 are functions that Ghidra created inside
    these tiles.
- Sound driver: MusicPlayer2000 (about 0x0863B000–0x0863D300; see
  [Music](text-and-script.md#music)).
- Many tables are read with PC-relative addresses, and code often follows a
  table directly. Some places build the address of a table with ARM
  `add rX, pc, #…`; for those tables, the ROM contains no constant that points
  to them.

## Tables and data

The main table addresses. The contents are in the linked documents.

### Cars and parts

| Address | Content | Document |
| --- | --- | --- |
| 0x0809BE6C | Base horsepower (u32 × 8) | [Story base table](data-structures.md#story-base-table) |
| 0x080A36B0 | Part effects (car × 0x100) | [Parts](data-structures.md#parts) |
| 0x080A4B68 | Character car table (32 bytes × 9) | [Character car table](data-structures.md#character-car-table) |
| 0x080A4E8C | Story base table (32 bytes × 8) | Same as above |
| 0x0845A4D4 | Part prices (car × 64) | [Prices and purchases](data-structures.md#prices-and-purchases) |
| 0x08455E04 | Shop description screens (0x388 bytes × 16) | [Screen images](graphics.md#screen-images) |
| 0x0863E348 | Start RPM thresholds (u32 × 5 × 8) | [Start](race-mechanics.md#start) |
| 0x0863F6CC | Drive types "00110002" | [Car numbers and drive types](data-structures.md#car-numbers-and-drive-types) |
| 0x08643B38, 0x08643B88, 0x08644A3C, 0x08646F88 | Per-car display and sound tables | [Other per-car tables](data-structures.md#other-per-car-tables) |
| 0x0853AAB8, 0x0853A9A8 | Engine sound numbers before the start (1 byte × 8) and the values that turn RPM into pitch (× 8) | Same as above |
| 0x08542974–0x0854C0F3 | Palettes, specifications, body colors and confirmation of the car selection screen | [Car selection screen](graphics.md#car-selection-screen) |
| 0x0854C34C | Number of colors ([position, number of colors − 1] × 8) | Same as above |

### Battle

| Address | Content | Document |
| --- | --- | --- |
| 0x0863F6EC | Command cost table (24 bytes × 32) | [Cost table and how it is applied](race-mechanics.md#cost-table-and-how-it-is-applied) |
| 0x0863F9EC | Segment table (command × 0x30) | Same as above |
| 0x0863FFEC | Record handler table (type × 12) | [Record types and handlers](data-structures.md#record-types-and-handlers) |
| 0x08640AC4 | Corner speed limits per corner type [fast side, slow side] × 4 | [Corner check](race-mechanics.md#corner-check) |
| 0x08759E38–0x08759E98 | Menu tables for braking and techniques | [How the menus are built](race-mechanics.md#how-the-menus-are-built) |
| 0x0875A120 | Motion table for the rival's line selection ([start, per frame] × 14) | [Line selection](race-mechanics.md#line-selection) |
| 0x0862E15C, 0x0862E20C, 0x0862E2CC, 0x08759E10 | Battle message tables | [Where the messages appear](text-and-script.md#where-the-messages-appear) |

### Courses

| Address | Content | Document |
| --- | --- | --- |
| 0x08759EA8 | Course table (0–3) and common record lists (4 and up) | [Course records](data-structures.md#course-records) |
| 0x08640AE4, 0x08641154, 0x08641D18, 0x086416D8 | Records of Akina, Myogi, Akagi and Irohazaka | Same as above |
| 0x08640AA4 | Common record list 47 (unused) | Same as above |
| 0x08009580–0x08009B64 | Course shape diagrams (14 maps of 7 × 8) | [Common fields](data-structures.md#common-fields) |
| 0x08759F68 | Scene lists [course] | [Course scenes](graphics.md#course-scenes) |
| 0x086463E4 | Animation table (animation × 16; numbers 0–125) | Same as above |
| 0x08644B28–0x08646328 | Scene tables (57) | Same as above |
| 0x08647204, 0x087FF260 | Tables of scene motion types (12) and drawing methods (5) | Same as above |
| 0x087FF1D0 | Car direction snapping (64 entries) | [Cars in the race](graphics.md#cars-in-the-race) |
| 0x0875A190 | Starting row of the rival AI [course] | [Rival AI](race-mechanics.md#rival-ai) |
| 0x0844AA7C, 0x080AF530 | Course maps and the arrow table of the map screen | [Course map screen](graphics.md#course-map-screen) |
| 0x0853DDA8, 0x0853BED8, 0x080AAFFC, 0x080AB00C | Images for the result screen and course selection | [256-color tile store](graphics.md#256-color-tile-store) |

### Characters and rival AI

| Address | Content | Document |
| --- | --- | --- |
| 0x08759FB8 | Rival AI (character ID × 0x18) | [Tables by character ID](data-structures.md#tables-by-character-id) |
| 0x086428F4 | Table of start type functions (5 entries) | Same as above |
| 0x08759F78 | Lines in battle (character ID × 4) | Same as above |
| 0x08540C4C, 0x08540C00 | Tuning point and level progression | [race-mechanics.md](race-mechanics.md) |
| 0x0863E8CA, 0x0863E8AC, 0x0863E88C, 0x0863E928, 0x08450260 | Number conversion tables | [Three kinds of numbers](data-structures.md#three-kinds-of-numbers) |
| 0x0863F044 | Dialogue face numbers (person × 0x3C) | [Dialogue faces and name tags](graphics.md#dialogue-faces-and-name-tags) |
| 0x080290C4–0x0802CD03 | Dialogue face palettes (set × 0x200) | Same as above |
| 0x084502B4, 0x08452D44 | Backgrounds (slot × 0x4B2) and palettes (slot × 0x200) of the Free Battle opponent selection | [256-color tile store](graphics.md#256-color-tile-store) |

### Text, lines and script

| Address | Content | Document |
| --- | --- | --- |
| 0x0800D47C | Dialogue font (tile × 32) | [Dialogue text](text-and-script.md#dialogue-text) |
| 0x0845AD24–0x0852CB67 | Dialogue maps (20 × 6, 3,072) | Same as above |
| 0x0863EEA8 | Script opcode table (74) | [Script](text-and-script.md#script) |
| 0x0845A91C– | Script (new game and more) | Same as above |
| 0x0852AD50 | Standard phone reply (placeholder text) | Same as above |
| 0x0809D670, 0x080A11B4 | Map and palette tables of the dialogue backgrounds (19 entries) | [256-color tile store](graphics.md#256-color-tile-store) |
| 0x0863EA48, 0x0863EA50 | Background numbers "before the battle" and "after the battle" for each course (opcodes 52 and 53) | [Opcode list](text-and-script.md#opcode-list) |
| 0x08001E20–0x0800C8D7 | Battle messages (297) | [Battle messages](text-and-script.md#battle-messages) |
| 0x08008F98 | Command names (command × 0x38) | [Command numbers and names](race-mechanics.md#command-numbers-and-names) |
| 0x0801B25C | Save signature `INITIAL-D Another Stage for GBA` | [sram-map.md](sram-map.md) |

### Graphics and sprites

| Address | Content | Document |
| --- | --- | --- |
| 0x0802FB28 | Battle tiles | [Battle tiles](graphics.md#battle-tiles) |
| 0x080B1538, 0x081786B8 | Illustration tiles and illustrations (the first is an empty image) | [Illustrations](graphics.md#illustrations) |
| 0x081CF8AC | Small sprite tiles | [Drawing sprites](graphics.md#drawing-sprites) |
| 0x083048EC | Large sprite tiles | Same as above |
| 0x083D86EC | Sprite table (0x9000 entries) | Same as above |
| 0x0802CDF4 | Car colors | [Cars in the race](graphics.md#cars-in-the-race) |
| 0x08556B0C | 256-color tile store (up to 0x08622C4B) | [256-color tile store](graphics.md#256-color-tile-store) |

### Sound

| Address | Content | Document |
| --- | --- | --- |
| 0x080005A4 | Song table (12 entries) | [Music](text-and-script.md#music) |
| 0x08000758 | Sound effect table (88 entries) | [Sound effects](text-and-script.md#sound-effects) |
| 0x08648B08 | Player table (4 entries) | [Playback settings and instruments](text-and-script.md#playback-settings-and-instruments) |
| 0x0093D700 (a value, not an address) | Sound quality setting (the value used at 0x0863C03C) | Same as above |
| 0x0864835C | Instrument table (128 entries) | Same as above |
| 0x0864895C | Drum kit instruments (keys 36 and up) | Same as above |
| 0x08648DFC–0x087538AB | Waveforms (73) | Same as above |
| 0x087538AC–0x08759CF3 | Song and sound effect data | [Music](text-and-script.md#music) |

## Compression

Status: Confirmed (static analysis).

- **The ROM data is not compressed.** Neither the BIOS decompression routines
  (LZ77, Huffman, run-length, difference filters) nor a custom decompressor
  is used. Space is saved by reusing tiles by number (maps plus tile stores,
  horizontal flip with bit 15, and reuse of the upper and lower halves of
  characters).
- Evidence:
  - Nothing calls the BIOS decompression. The ARM code contains no SWI
    instruction at all. The SWIs in the Thumb code are four small functions
    consisting of `swi; bx lr` only (0x0863D4C8 = CpuSet, 0x0863D4CC =
    DivArm, 0x0863D4D0 = ObjAffineSet, 0x0863C3A8 = 0x2A). Only CpuSet is
    called, from four places in the sound driver (0x0863BFE2 and others; the
    copy of SoundMain and clearing the work area). The "SWI patterns" found
    elsewhere in the ROM (such as `11 DF`) are chance byte sequences inside
    images and waveforms.
  - There is no sign of a custom decompressor. The ARM code has no
    instruction that reads back from where it has written (`ldrb` or `ldrh`
    with a negative offset). The Thumb decompilation has no byte loads that
    read backward either.
  - The main data loaders copy the ROM data as it is by DMA: 256-color
    backgrounds (0x08000E88), race backgrounds and illustrations
    (0x0800133C → 0x08000FFC), 4bpp backgrounds (0x0802F588), sprites
    (0x080266BC, 0x0802625C), the dialogue font, the battle tiles and the
    dialogue face palettes (0x0802E0F0).
  - The waveform headers have only the types 0x00000000 and 0x40000000
    (loop); there is no mark of a compressed waveform.
  - A scan found no data that decompresses correctly as BIOS LZ77 (header
    0x10) to 0x100 bytes or more.
- The loaders of some data (such as the second font) were not checked one by
  one, but since the code has no instruction pattern usable for
  decompression, the conclusion is that nothing is compressed.

## Free space

- The end, 0x087FF510–0x08800000 (2,800 bytes of 0xFF). Confirmed.
- There are 12 other places where the same byte repeats for 1 KB or more,
  about 29.7 KB in total (all 0x00). Confirmed. The two largest are both data
  and cannot be used as free space (Confirmed):
  - 0x0872587B–0x08727E2A (9,648 bytes): the silent second half of the phone
    ringing waveform (0x08723914; instrument 107 of sound effect 7)
    (0x0872587B–0x08727E24, 9,642 bytes) + 3 bytes of padding to a 4-byte
    boundary (0x08727E25–0x08727E27) + the first 3 bytes of the header of the
    next waveform at 0x08727E28 (`00 00 00` of type 0x40000000). This
    waveform is 17,665 bytes from 0x08723924 and loops. The silence starts
    8,023 bytes (0.76 seconds) from the beginning.
  - 0x081786DA–0x081796D9 (4,096 bytes): the map of the empty illustration at
    0x081786B8, used "when there is no image". 0x081786B8–0x081786D7 is the
    palette (32 bytes, all 0), 0x081786D8 is [w = 64, h = 32, 0, 0] and the
    map starts at 0x081786DC (tile 0 only). The run of zeros starts at
    0x081786DA (bytes 3 and 4 of the header).
    - The map should have 64 × 32 = 2,048 entries, but the next illustration
      starts at 0x081796DA, so the last entry (2 bytes) overlaps the start of
      the next illustration's palette (value 0x18DF). The drawing routine
      reads only "31 × 11 from the scroll position (31 × 13 in mode 32)", so
      whether it ever reaches the bottom-right corner is Not investigated.
      Confirmed (overlap) / Not investigated (effect).
- Data probably not used in normal play. Confirmed (no pointers, never
  reached) / Speculative (unused):
  - 0x087FF274–0x087FF50F (668 bytes): the same sequence as the preceding
    0x087FEFD8–0x087FF273 (only nine function addresses at the end differ:
    0x08639E6D, 0x08001418 and others, which are shifted from the current
    0x08639BD1, 0x080012C0 and others), and not pointed to from anywhere.
    Probably the end of an earlier build that was never overwritten.
  - The 8 illustrations not pointed to from anywhere (796 bytes each; see
    [Detailed ranges](#detailed-ranges)).
  - The development scripts (0x0845A928–, 0x0851D5B4–0x0851FCFB) and the
    dialogue maps used only by them (0x0845AD24–0x0845AF0C,
    0x0851FCFC–0x0852AD4F) (see
    [Script not reached in normal play](story.md#script-not-reached-in-normal-play)).
  - The routine that is never called, 0x080AA354, and its map 0x080AA364 (see
    [256-color tile store](graphics.md#256-color-tile-store)). The preceding
    0x080AA300–0x080AA353 is 0.
  - The second font (0x0852CB88–0x0853A947).
  - The fragments of ARM code not pointed to from anywhere, and the
    「データがありません。」 map at 0x080285F0–0x08028AC3 (see
    [Boundaries between code and tables](#boundaries-between-code-and-tables)).
- There is no free space inside the 256-color tile store
  (0x08556B0C–0x08622C4B); all numbers 1–13060 are used. Confirmed.
- No large free area that is safe to use was found.

## References beyond 8 MB

Status: Confirmed.

- In the code areas (0x08000000–0x08030000, 0x08090000–0x080B0000,
  0x08530000–0x08548000, 0x08620000–0x08642000), neither the constants loaded
  by instructions nor the values built from immediates and shifts include
  0x08800000–0x09FFFFFF. Every value in the 0x02000000 range is an EWRAM
  address, and 0x01000000 is a constant such as a fixed-point value.
- There is no routine that checks the ROM size and no sign of a checksum over
  the whole ROM.
- Expanding the ROM will probably work (Speculative). Not confirmed in an
  emulator.
