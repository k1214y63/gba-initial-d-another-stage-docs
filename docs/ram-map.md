# RAM Map

Addresses and meanings of variables in RAM. The contents of structs are in
[data-structures.md](data-structures.md). Values without a name are shown as
"–". Status labels are explained in the [README](../README.md#status-labels).
Everything is Confirmed unless noted otherwise.

## EWRAM (0x02…)

- Only the four areas below are used (about 44 KB at most in total).
  Confirmed (static analysis). EWRAM is not cleared at boot (only IWRAM
  0x03002080–0x03007EEF and VRAM are cleared).

| Range | Content |
| --- | --- |
| 0x02000000–0x02000C97 | List of tile addresses for the backgrounds (race scenes and illustrations). Written by the drawing routine (ROM 0x0800133C → IWRAM 0x03000600; also 0x080A8144 for the ending) and copied to VRAM by DMA during V-blank (0x08000FFC, 0x080A8220; the count is 0x030037F8). At most 2 layers × 31 × 13 = 806 entries × 4 = 3,224 bytes |
| 0x02010000–0x02017FFF | Sprite tile buffer. Written by the drawing routine (0x080260A0–) and copied to OBJ VRAM 0x06010000 at 0x08026DD4 (the amount is 0x03004090). Nothing checks the number of entries; the limit is the size of OBJ VRAM (32 KB = 1024 tiles) |
| 0x02020000–0x020201FF | Image of the main character's name (4bpp; one character = 8 × 16 pixels = 64 bytes; room for 8 characters). The name entry screen builds it in VRAM 0x06007E00 and copies it here (0x085517D8–). Dialogue copies this image where the main character's name appears (0x0800179C–). Saved at save slot +0x020– |
| 0x02030000–0x02032007 | Image of the SRAM (0x2004 bytes) and the flags at [0x02032004] (table below) |

| Address | Content |
| --- | --- |
| 0x02030000– | Image of the SRAM. Save slot n starts at 0x02030000 + (n + 1) × 0x800; its saved values start at +0x220 ([sram-map.md](sram-map.md)) |
| 0x02030040 + car × 0x90 | Free Battle records for each normal car (in the header; 8 cars, 9 slots × 16 bytes each. Layout in [Battle records](data-structures.md#battle-records)) |
| 0x02032000 | Checksum (sum of all bytes in SRAM 0x0000–0x1FFF; recalculated at 0x0801B4C8 on every write) |
| 0x02032004 | Flags that are never written to SRAM. Bit 0: SRAM was usable at the boot check or initialization (0x0801B410; if a write fails, the bit stays clear and saving and loading do nothing). Bits 1–3: the first word of save slot 1–3 is not 0 (the slot has a signature) |

- Ranges with no references: **0x02000C98–0x0200FFFF (62,312 bytes),
  0x02018000–0x0201FFFF (32,768), 0x02020200–0x0202FFFF (65,024),
  0x02032008–0x0203FFFF (57,336)**. 217,440 bytes (about 212 KB) in total.
  Confirmed (static analysis).
  - Method: collected every literal loaded by `ldr` in the ARM code, every
    address built from immediates with `mov`, `add`, `orr` and `sub`, every
    place that adds 0x02000000–0x02030000 to a register, and every literal
    loaded by `ldr` in the Thumb code. Only the four areas above point into
    EWRAM.

## IWRAM (0x03…)

### Overall layout

| Range | Content | Status |
| --- | --- | --- |
| 0x03000000–0x0300207F | 12 pieces of code copied from the ROM at boot (see [Boot and copies to IWRAM](rom-map.md#boot-and-copies-to-iwram)) | Confirmed |
| 0x03002080–0x0300279F | Task table (0x60 bytes × 19; initialized at 0x0802F2E0 and called in order from 0x0802F354) | Confirmed |
| 0x030027A0–0x030027D7 | Screen variables (0x030027AC screen mode and others) | Confirmed |
| 0x030027D8–0x030037D7 | Table that avoids loading the same tile twice: 4-byte entries [ROM tile number, VRAM number] ending with 0 (background loaders 0x08000F10 and 0x0802F588 = IWRAM 0x03000B00 and 0x03000F00; cleared at 0x08000FE8). The next free entry is 0x030027D0. Nothing checks the number of entries; it holds at most 1,023 entries plus the end mark | Confirmed |
| 0x030037D8–0x030037FF | Background drawing variables | Confirmed |
| 0x03003800–0x03003B3F, 0x03003C00–0x03003F3F | Map work areas for the two background layers (0x40 bytes × 13 rows) | Confirmed |
| 0x03003B40–0x03003BFF | Not free: used by the ending (0x080A8124 builds 21 rows and 0x080A825C copies up to 0x03003DFF) and by the V-blank copy in mode 32 (reads up to 0x03003B7F) | Confirmed |
| 0x03003F40–0x03003F7F | Only read in mode 32 | Confirmed |
| 0x03003F80–0x03003FFF | No references found (128 bytes) | Confirmed (static analysis) |
| 0x03004000–0x0300409F | Variables | Confirmed |
| 0x030040A0–0x0300449F | OAM buffer (1 KB; copied to OAM by DMA at 0x08026DA8) | Confirmed |
| 0x030044A0–0x0300521F | Variables (story, car, parts and more; tables below) | Confirmed |
| 0x03005220–0x03005B2F | Tracks of the music players (10, 8, 10 and 1 tracks × 0x50; player table 0x08648B08) | Confirmed |
| 0x03005B30–0x03005F2F | Copy of the sound driver's main routine (SoundMain; 1 KB; 0x0863BFE2; m4a's SoundMainRAM copy) | Confirmed |
| 0x03005F30–0x03006A1F | Variables (battle, script and more) | Confirmed |
| 0x03006A20–0x030079CF | Sound driver work area (0xFB0; cleared at 0x0863C454; m4a's gSoundInfo) | Confirmed |
| 0x030079D0–0x03007A5F | Sound driver jump table (36 words; copied from ROM 0x08648084 by 0x0863B7B4; m4a's gMPlayJumpTable) | Confirmed |
| 0x03007A60–0x03007B5F | The four CGB sound channels (0x40 each; m4a's gCgbChans. m4aSoundInit 0x0863BFD4 passes it to MPlayExtender 0x0863C290) | Confirmed |
| 0x03007B60–0x03007C1F | Music players 1–3 (0x03007B60, 0x03007BA0, 0x03007BE0; 0x40 each; m4a's MusicPlayerInfo) | Confirmed |
| 0x03007C20–0x03007C2F | Sound driver work area (m4a's gMPlayMemAccArea. m4aSoundInit stores it at +0x18 of the four music players; only ply_memacc 0x0863D24C uses it) | Confirmed |
| 0x03007C30–0x03007C6F | Music player 4 | Confirmed |
| 0x03007C70–0x03007EFF | User stack (grows down from 0x03007F00; 656 bytes. For the estimated depth, see [Stack and interrupts](#stack-and-interrupts)) | Confirmed (use) / Speculative (depth) |
| 0x03007F00–0x03007FFF | Interrupt and SWI stacks and the BIOS area (0x03007FF0 address of the sound driver work area = m4a's SOUND_INFO_PTR, 0x03007FFC interrupt entry) | Confirmed |

- There is no large free area. Confirmed (static analysis). The only range
  with no references found is 0x03003F80–0x03003FFF (128 bytes).
- 0x03002080–0x03007EEF is cleared to 0 by 0x0802604C at boot and after a
  soft reset (see [New game initialization](story.md#new-game-initialization)).

### Runners and battle

| Address | Content |
| --- | --- |
| 0x03004650 | Player's runner struct (0xA0 bytes) |
| 0x030046F0 | Rival's runner struct |
| 0x03006110 | Battle context. +0x04 player's battle struct (0x03006114), +0x8C rival's (0x0300619C) |
| 0x03006104 | Player's runner, as read by the engine sound routine (car at +0x10) |
| 0x03004F94 | Character ID used for the AI and the lines (copy of the rival's runner +0x04; 15 in Link battles. See [Code that branches on character ID 15](data-structures.md#code-that-branches-on-character-id-15)) |
| 0x03004D14 | Whether the gutter menu was shown at the corner entry (0 = shown, 1 = not shown; changes how 'G'–'L' wait) |
| 0x03004CD0 | Menu choices (array of command numbers) |
| 0x03004F80 | Pointer to the labels in display order (= start of cost table[cmd]) |
| 0x03004E98 | Random seed |
| 0x03005F34 | Previous command |
| 0x03006058 | Mark that the previous corner was taken with a drift (set at the start of record 'U', 0x08627414, in 'E' and 'F' corners) |
| 0x03005F30 | Whether the two cars were side by side at the exit of the first corner of an S-bend ('E', 'F') (copy of 0x030060E8. Written only at the end of 0x08627F44 → 0x086298D0 and read only by the pre-braking menu at 0x0862ECA6) |
| 0x030060E8 | In the corner animation, mark that the two cars overlap front to back (are side by side). When the two car images collide, it decides whether to push them apart sideways or move one back (see [Overlap of the two cars in a corner](race-mechanics.md#overlap-of-the-two-cars-in-a-corner)) |
| 0x03006920, 0x030069F8 | Front car and rear car of the corner animation (decided by 0x08637E24). Directions at 0x03006938 and 0x030068FC, shape table entries at 0x030069EC and 0x03006914, amount of overlap at 0x0300691C, sideways push at 0x03006910, mark that the car was moved back to the previous frame at 0x03006930, mark for the first frame of the animation at 0x03006924 |
| 0x030068D4 | Whether to show the current menu (0 if the only choice is "don't use") |
| 0x03005FC0 | Final tiebreaker when deciding which car is ahead (same position and same line) |
| 0x03006470 | Saved state of the processing of one corner |
| 0x03006918 | End of the corner segment animation. The start of the animation (0x0863948C) sets it only for animations 7–0x21 (except 0x10); for the others it is 0 |
| 0x03006960, 0x0300699C | Base sprite number of the cars (0x1000 × (car + 1); player and rival). The two car sprites are 0x030068F0 and 0x030068F4 (see [Cars in the race](graphics.md#cars-in-the-race)). Structs of the two cars in the corner animation (0x3C bytes each): +0x04 direction (low 6 bits of >>16; 64 directions), +0x08 and +0x10 lateral position (line + 0x7F), +0x0C and +0x14 longitudinal position (same value as runner +0x18 = position ÷ 1024), +0x38 pointer to the runner struct (0x03006104, 0x03006108) |
| 0x03005124, 0x03005128, 0x0300512C | Tire animation frame: 0x03005128 advances by 0x0300512C (normally 0x8000 = 0.5) every frame and wraps to 0 at 3. Stops when 0x03005124 is 0 |
| 0x03006928 | Number of the start animation |
| 0x030068C0 | Result of the hint right after braking |
| 0x03005F4C, 0x03005FB8 | Result of the corner check (player, rival) |
| 0x030060F8 | Room to the edge of the road (0x7F − line + random) |
| 0x030068C4 | Battle result code |
| 0x03004648 | Result of the last battle (1 = win, 2 = loss. Cleared to 0 by the battle setup at 0x080A5228; the goal at 0x08635174 sets 1 or 2) |
| 0x0300464C | Wait for the scene that lines up the two cars before the start (the countdown sprite sets it to 1 after showing "GO"; the scene waits until it becomes 1) |
| 0x03004890 | Mark that the start countdown has finished (set to 1 at 0x080AF30C, at the same time as sound effect 10) |
| 0x03004798– | Values for the HUD (speed >> 10 and more) |
| 0x03006230 | Copy of positions and other values for display |

### Course and battle progress

| Address | Content |
| --- | --- |
| 0x030047B8 | Course number (0–3) |
| 0x03006758, 0x03006710 | Course set by script opcode 33 |
| 0x03005FB4 | Pointer to the record of the current corner |
| 0x03005F44 | Pointer to the current check record ('C'–'F') |
| 0x03005F58, 0x03005F70 | Call depth and return addresses of the course records |
| 0x03005F3C | Scene list |
| 0x03005FBC | Read position in the scene list |
| 0x030060FC | Scene number |
| 0x030066A8 | Scene drawing function (from scene table +8; also used by script opcode 41) |
| 0x030051E0 | Per-frame function of the scene motion type |
| 0x030051E8, 0x030051EC | Scene image A and image B |
| 0x03006A08, 0x03006A0C | Horizontal and vertical offset of the scene image |
| 0x03005200 | Image switching position of the scene (motion type 1 adds 0x4000 every 4 frames) |
| 0x03004AC0 | Sprite number shown by scene motion type 11 |
| 0x03005F48 | 13 × 6 message shown by a record |
| 0x030045B8 | Menu time remaining (3000 = 1 second; set to record +0x0E × 3000 + 1) |
| 0x030045C0 | Whether the time is counting down (while > 0, decreased by 50 every frame; −1 when time runs out) |
| 0x030045BC–0x030045BE | The three digits of the time display (seconds, 1/10 s, 1/100 s) |
| 0x030060EC | Index of the current 'e' (MAP display) in this battle (cleared at the start of the battle, 0x08622D70) |
| 0x030047C0 | Number of the 'e' that opens the course map screen (pressing SELECT stores 0x030060EC here; 0 = closed) |
| 0x030047C8 | First row drawn on the course map |
| 0x030044C2 | Vertical offset of the course map (0–0xB0) |
| 0x03006A00, 0x03006A04 | Scene table of the current animation and the scene number (set by the scene selection routine 0x0863AA78; 0 for an empty entry). 0x08632B40 and others compare it with scenes 16 and 17: scenes 16 and 17 appear in animations 7, 10, 21, 24, 25, 117, 122 and 124, and during them the car sprites get priority 2 (sprite +0x18 = OAM priority) |
| 0x030069DC | Animation progress |

### Player's car, parts, points and level

| Address | Content |
| --- | --- |
| 0x03004A20 | Player's car |
| 0x03004A28 | Color of the player's car |
| 0x03004A24 | Index used when copying from the character car table |
| 0x03004A2C | Cursor of the car selection (Free Battle: 0–7 normal cars, 8–10 saved cars) |
| 0x03004A38– | [car, color] of the saved cars (3 entries) |
| 0x03004A50 | Selected save slot number + 1 (saved car in Free Battle) |
| 0x030045D8–0x030045DF | Installed parts (8 bytes) |
| 0x030045E0– | Work copy of the installed parts (custom screen) |
| 0x030045D0, 0x030045CC | Row and selected value on the custom screen |
| 0x03004818 + category × 2 + k | Purchased marks |
| 0x030047E0, 0x030047E8 | Shop cursor (category, k) |
| 0x03006750 | Unlock marks for each shop category |
| 0x03006714 | The last value seen of the shop unlock marks |
| 0x03004A6C | Tuning points (max 999999) |
| 0x03004600 | Player level (max 120) |
| 0x03004630 | Experience remainder (every branch adds 0, so it is always 0 in normal play) |
| 0x0300679C | Learned driving technique flags (bit n = command n) |
| 0x03004A54 | Learned flags saved when entering the Free Battle car selection (restored to 0x0300679C by the battle setup for a normal car) |

### Story, script and flags

| Address | Content |
| --- | --- |
| 0x03004838 | Chapter number (0–25; 0 = the first scene of a new game) |
| 0x030067D0 | Script position |
| 0x030068B8 | Script stop (the script runs while it is −1; when stopped, it holds a screen mode number) |
| 0x03006700 | Routine called when the script stops (0x08029030) |
| 0x030066A4–0x030066FC | Addresses of the routines called by script opcodes (set by the initialization at 0x08629EBC). 0x030066D4 sound effect (0x08000654), 0x030066DC music (0x080004E0), 0x030066D8 background (0x0809D5BC), 0x030066B0 and 0x030066EC fade in and out (0x08028EA4, 0x08028FE4), 0x030066A4 translucent overlay (0x0802E0CC), 0x030066FC car color (0x0802CD04) |
| 0x03004D3C | Number of frames to wait for opcode 13 |
| 0x03004D70 | Menu type (1 by opcode 14, 0 by opcode 12) |
| 0x03004DA8 | Car sprite used by the script (opcodes 19, 48, 20, 43) |
| 0x030068A4 | Speaker (person number; 16 = blank name tag) |
| 0x03004888 | Destination of the random value in the phone scripts |
| 0x03006794 | Opponent of the battle arranged for the day (person number × 16; 0 = none) |
| 0x03006760 | Character ID for opcode 68 |
| 0x030067B0 | Slot of the opponent with an appointment (−1 = none) |
| 0x030067A8 | Bits of the people called today |
| 0x030067A4 | Person currently on the phone |
| 0x03006718 | Slot chosen on the phone (−1 = moved on without choosing) |
| 0x03006720 | Mark that a person who can make an appointment was called from the phone screen. When an appointment is made, it is used to go through the auto save (screen mode 6) before returning to the garage (see [Script and screen changes](story.md#script-and-screen-changes)) |
| 0x03006790 | Phone or challenge script to run |
| 0x03006798 | Saved position of the main script |
| 0x030067B4 | Script used when a call leads nowhere (set by opcode 72; 0x084D7D44 in normal play; the initial value is a placeholder text at 0x0852AD50). Saved |
| 0x0300675C | Script run when the garage time ends |
| 0x03006770 | Phone script for each slot (8 slots) |
| 0x03006730 | Challenge script for each slot (8 slots; 8 words are saved) |
| 0x03006754 | Bits of the people in the phone book (also the candidates for challenge calls) |
| 0x03004A10 | Person who makes a challenge call that day (−1 = none) |
| 0x03004A14 | Routine of the challenge call screen |
| 0x03004EA0 + i × 0x14 | Places on the chapter map (up to 7. [enabled, visited, x, y, place script]; i is decided by the person number) |
| 0x03004F30, 0x03004F50, 0x03004F54 | Cursor on the chapter map screen: list, cursor and count of the places not yet visited |
| 0x03004634 | Background number of the chapter map |
| 0x03004840 | Flag for the "small talk" with the manager in chapter 24 |
| 0x030047D8 | Flag that makes Bunta appear in Free Battle |
| 0x03004050–0x03004057 | Free Battle opponent unlock flags (slots 0–7) |
| 0x03004058–0x0300405B | Free Battle course unlock flags |
| 0x03004874 | Mark that Shingo's cell phone number was obtained (while 0, Shingo makes a forced challenge) |
| 0x03004864 | Mark that Shingo's forced challenge call came |
| 0x03004870 | Mark that the player has raced Shingo for the first time |
| 0x03004868 | Mark that limits Nakazato's call to once |
| 0x03004844 | Mark that the player beat Nakazato in chapter 5 (set to 1 at 0x08470288. Read at the start of chapter 8, 0x0847E184, to skip the conversation in which the player is asked about beating Nakazato) |
| 0x03004848–0x0300485C | Random conversation records (opcode 73; 0x03004848, 0x0300484C, 0x03004854 and 0x03004858 are used in the main story) |
| 0x0300488C | Random conversation record for development use |
| 0x0300483C | Dump for values (only written by opcode 37; nothing reads it) |
| 0x0300671C | Opcode 23 sets bits here. Saved, but nothing reads it |
| 0x030067E0–0x0300689F | 48 words that are saved, loaded and cleared by the full initialization, but nothing else reads or writes them (the script does not use them either). The new game initialization at 0x08556038 does not clear them |
| 0x030067CC | Number of snowflakes (opcode 61; max 13) |
| 0x030068B0 | Mark that removes the snow and wind-blown snow (set to 1 by opcodes 62 and 67) |
| 0x030048B8 + slot × 16 | Story battle records [battles, wins, losses, battles without a result] (the fourth is always 0 in the story. See [Battle records](data-structures.md#battle-records)) |
| 0x03004958 + slot × 16 | Free Battle records (saved car; same layout; 10 slots are saved) |
| 0x03004A00 | Link battle record (one entry; same layout). Not saved; a running total until power-off or a soft reset |
| 0x03004A80 | Slot of the record shown in mode 30 |
| 0x03004A90 | Length of the main character's name (save slot +0x220) |
| 0x03004AA0– | 8 words = u16 × 2 (top, bottom) × 8 characters. Horizontal flip marks for the top and bottom tiles of each name character (0x400 = the horizontal flip bit of a BG map entry, or 0). Set from the keyboard map when a character is chosen on the name entry screen (0x085519EC–), and added when the name is drawn in dialogue (0x08001768–, 0x080019F8–) and on the name entry screen (0x085526C4, 0x08552790) (save slot +0x230–). Nonzero only when the name uses one of the 7 characters that the keyboard draws flipped (small ォ, T, j, f, l, 1, （) (see [Dialogue text](text-and-script.md#dialogue-text)) |

### Screen, input and sound

| Address | Content |
| --- | --- |
| 0x030027AC | Current screen mode |
| 0x030027A8 | Mark for waiting for the end of the frame (the wait routine sets it to 0xFF. The V-blank handler copies the face palettes and more only while it is set) |
| 0x030027B0 | Mark that ends the current screen |
| 0x030027B4 | Address of the current song (−1 or 0 when stopped; used to avoid restarting the same song) |
| 0x03004A5C | Next screen mode |
| 0x030044D8– | Fade state (+0xC type = 0x030044E4, +0xD and +0xE frames per step, +0xF brightness; per-frame routine 0x08028AC4) |
| 0x030044EC | Screen mode to go to after the fade (0x030044D8 + 0x14) |
| 0x030047B4 | Offset of the screen mode to go to after the garage time (mode 2 + this value) |
| 0x03004060 | Current save slot number (0 = none) |
| 0x030044CC | Option: message speed (0 fast, 1 normal, 2 slow) |
| 0x030044CD | Option: voice SE (0 ON, 1 OFF; when OFF, sound effects 0x0B–0x0F are not played) |
| 0x030044CE | Option: auto save (0 ON, 1 OFF) |
| 0x030044CF | Value of header +0x23 (not used) |
| 0x030044AC | Buttons held |
| 0x030044AE | Buttons newly pressed this frame |
| 0x03004A60 | Cursor of the garage menu |
| 0x03004564 | Cursor of SAVE/LOAD |
| 0x03004AC4 | Cursor of the mode select (title menu) (0 = Story) |
| 0x03004AD0 | Cursor of the confirmation screen for "start from the beginning" |
| 0x03004088, 0x03004089 | Source and destination save slots of the Back Up "copy" |
| 0x03004090 | Amount of sprite tiles (copied to OBJ VRAM) |
| 0x030037F8 | Number of entries in the background tile address list |
| 0x030047D0 | Slot drawn last on the Free Battle opponent selection |
| 0x03004010, 0x03004014 | Drawing queue of battle messages (the message at record +0x08 goes to 0x03004010) |
| 0x03004020 | 7 × 8 image of a record |
| 0x03004028 | Dialogue text struct (+0x00 BG map (nothing is drawn if 0), +0x04 speed, +0x06 wait, +0x08 stage, +0x1C voice and mouth counter; see [Dialogue text](text-and-script.md#dialogue-text)) |
| 0x03004000 | Signal to remove the end-of-text marker (▼, sprite 0xFEB). Set to 1 by 0x0800CE1C, which clears the dialogue box, and by the menu line highlighting (0x0800CD38, 0x0800CE44); the marker routine 0x0800D3AC sees it, removes itself and sets it back to 0 (see [Code at 0x0800CD38– and 0x0800D2CC–](rom-map.md#code-at-0x0800cd38-and-0x0800d2cc)) |
| 0x0300405C | Mark that shows the "auto save complete" banner. Set to 1 by mode 6 when it auto-saves, cleared by the garage sprite routine (0x0854F6D8) when it shows the banner (see [Garage time](story.md#garage-time)) |
| 0x030044F8 | List of sprites numbered below 0x200 (dialogue faces). Each frame the drawing routine writes the numbers, and during V-blank the palette of that set is copied (see [Dialogue faces and name tags](graphics.md#dialogue-faces-and-name-tags)) |
| 0x030044A8 | Number of entries in the list at 0x030044F8 |
| 0x03007B60, 0x03007BA0, 0x03007BE0, 0x03007C30 | Music players for songs and sound effects (work areas 0x03005220, 0x03005540, 0x030057C0, 0x03005AE0) |

## Stack and interrupts

Status: Confirmed.

- The bottom of the user stack is 0x03007F00 (set at boot, 0x080000F0–;
  screen mode 6 also resets sp).
- The only interrupts enabled are V-blank and cartridge (at boot IE = 0x2001,
  DISPSTAT = 8, IME = 1).
- The interrupt entry (IWRAM 0x03000000 = ROM 0x08000ADC) switches to system
  mode, does `push {r4-r11, lr}` (36 bytes) on the user stack and then calls
  the handler (table 0x08000B8C: link 0x08000B9C, V-blank 0x08000BA4; the
  others do nothing).
- The V-blank handler runs the per-screen routine (0x08000C98 in screen modes
  1 and 24) → 0x08000E14 (key input 0x08026E54) → 0x08000E18 (0x0863DA70 →
  sound driver), in this order. When the main loop has set the end-of-frame
  mark 0x030027A8, 0x08000BC4 also calls 0x08028AC4 (fade) → 0x0802E0F0
  (dialogue face palettes).
- **Depth of the user stack** (Speculative; estimate): estimated by adding
  up the first `push` and `sub sp` of each Thumb function, chained along
  `bl` calls and calls through these function pointer tables: the record
  handler table 0x0863FFEC (start and per-frame), the animation table
  0x08646CBC (including 0x0300515C, called by the animation step
  0x08639634), the rival AI table 0x0875A120 (14 entries) and the table at
  0x08647204 (18 entries; 0x030051E0, called by 0x0863AB54). The battle call
  tree has 264 functions. The deepest path is 0x08622E04 → 0x086266A4 (or
  0x086269A8, 0x08626C64) → 0x08626238 → 0x086274F0 → 0x0862989C →
  0x08629690 → 0x08639634 → 0x08638EB4 → 0x0863812C (172), at 376 bytes
  (counting the function pointers does not change it).
  - Indirect calls with unresolved targets remain in 6 functions
    (0x086255B0, 0x0862F490, 0x0863A250, 0x0863A640, 0x0863A8C0,
    0x0863AA78; the targets are ARM routines such as 0x030066D4 = sound
    effect 0x08000654). Even assuming the deepest sound effect call (12 bytes
    of its own, 60 in the sound driver 0x0863C78C), those paths reach at
    most 264 bytes, less than 376. Calls from Thumb into ARM routines reach
    at most 124 bytes. Deep calls inside ARM routines (other than sound
    effects) were counted only by their first push, and recursion was
    counted once.
  - Interrupts add about 192 bytes on top: entry 36 + 0x0863C04C 4 +
    SoundMain 64 + SoundMainRAM 8 + 0x0863BCA0 80 (including what it calls).
    The total, about 568 bytes, reaches down to about 0x03007CC8 and fits in
    the 656 bytes available (0x03007C70–0x03007EFF), leaving about 80–90
    bytes. An overflow would corrupt 0x03007C20–0x03007C6F below (the sound
    driver work area and music player 4).
- The per-frame battle loop waits in the end-of-frame wait routine
  (0x080003E8) without pushing anything on the stack. Values written by the
  V-blank handler that runs during the wait therefore remain in stack slots
  that later code uses before initializing them (bug 6 in
  [known-bugs.md](known-bugs.md)).
- **The slot used by bug 6 is 0x03007EC4.** Confirmed (static analysis).
  - The rival's corner AI 0x08631AB0 starts with `push {r7, lr}; sub sp,
    #0x20; mov r7, sp`, so the uninitialized variable [r7+0x14] is "sp on
    entry − 0x14". The call path is the battle loop (modes 1 and 24; sp =
    0x03007F00) → race routine 0x08622E04 (push 8 + sub 8 → sp 0x03007EF0)
    → per-frame record handler (0x086266A4 for 'G' 'H', 0x086269A8 for 'I'
    'J', 0x08626C64 for 'K' 'L'; each push 12 + sub 12 → sp 0x03007ED8) →
    0x08631AB0. → [r7+0x14] = 0x03007ED8 − 0x14 = 0x03007EC4. All three
    records call the AI right after entering the state that calls it (no
    other call before it). 'G'–'L' have animation number 0, so 0x08622E04
    does not call the animation routines. 0x08629D54, called earlier, is a
    leaf function and uses only 0x03007ED0–0x03007EEF.
  - What is written there: the V-blank interrupt that arrives while
    0x080003E8 waits (sp = 0x03007F00). The entry pushes r4–r11 and lr on
    the user stack (sp = 0x03007EDC); the key input routine 0x08026E54
    leaves r4 = (previous ^ current) & current (upper 16 bits 0xFFFF) =
    0xFFFF0000 + newly pressed buttons; then 0x0863DA70 → 0x0863C04C
    (`push {lr}` → sp 0x03007ED8) → `push {r4, r5, r6, r7, lr}` in
    SoundMain 0x0863B324 writes r4 to 0x03007EC4. → The value the AI reads
    later in the same frame is always negative.
  - Exceptions: when the processing is heavy and V-blank arrives in the
    middle of a frame, or when SoundMain returns at its entry (the sound
    driver's busy mark), the value is different (how this changes the
    behavior has not been traced).
