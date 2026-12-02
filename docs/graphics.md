# Graphics and Sprites

How sprites and screen images work. The text fonts are in
[text-and-script.md](text-and-script.md). Status labels are explained in the
[README](../README.md#status-labels).

## Drawing sprites

Status: Confirmed.

### Dispatch (0x080260A0)

- Called every frame from the main loop. It clears the count 0x030044A8 of
  the list at 0x030044F8 and then draws the sprites in turn. The routine
  depends on the sprite number:

| Number | Routine |
| --- | --- |
| Negative | 0x03001E80 (copied from ROM 0x08026D34 at boot) |
| 0–0x1FF | Writes the number at 0x030044F8 + count × 2 and increments the count (0x08026114–), then goes to the small sprite routine (for the colors of the dialogue faces; see [Dialogue faces and name tags](#dialogue-faces-and-name-tags)) |
| 0x200–0xFFF | Small sprites (0x03000100 = ROM 0x0802625C). Numbers below 0x400 use the routine at 0x080264F8 |
| 0x1000 and up | Large sprites (0x03001100 = ROM 0x080266BC) |

- Sprites are drawn with the sprite table 0x083D86EC (0x9000 = 36,864
  pointers) passed in r5. The address of the table is read in one place
  (0x080260C0). The table ends after 0x9000 entries and is followed directly
  by the composition data.
- If bit 27 of the number is set (a ROM address, 0x08000000 or more), that
  address is used as the composition data.
- No routine loads images (tiles) into VRAM in advance. Every time a sprite is
  drawn, its ROM tiles are copied by DMA to the sprite tile buffer (EWRAM
  0x02010000–), which 0x08026DD4 copies to OBJ VRAM 0x06010000 (see
  [EWRAM](ram-map.md#ewram-0x02)).
- For numbers without an image, the table entry points to the same
  composition as "the next number that has an image".

### Small sprites (0x0802625C)

- Drawn in IWRAM 0x03000100 (copied from ROM 0x0802625C at boot; 0x500
  bytes).
- Composition: sprite table[number] → a u16 number of parts, then for each
  part an 8-byte header (+0 shape and size (OAM shape, size), +1 and +2
  offsets for scaling, +3 number of tiles, +4 y (s16), +6 x (s16); the
  position from the origin) followed by that many u16 tile numbers.
- Tiles are at 0x081CF8AC + number × 64 (256-color 8 × 8, one byte per pixel;
  16-bit numbers).

### Large sprites (0x080266BC)

- Drawn in 0x03001100 (copied from ROM 0x080266BC at boot; 0x680 bytes). Each
  tile of the composition (u16 × 64 = 64 × 64 pixels) is copied by DMA from
  0x083048EC + number × 64 (256-color 8 × 8).
- Tile numbers are 16 bits, so they reach only 4 MB from 0x083048EC (up to
  0x087048AC). The current tiles are 0x083048EC–0x083D86EB (about 13,600
  tiles, about 850 KB).

### Small sprite numbers

Status: Confirmed (static analysis; rendering).

- Every number 0x000–0xFFF of the sprite table 0x083D86EC was followed
  (grouped into ranges that point to the same composition), and every number
  with an image of its own was rendered. "Used by" lists what was found by
  searching the whole ROM for instructions that build the number (immediates
  and literals in ARM and Thumb, including combinations of two or three
  instructions such as mov → add/orr). "–" means nothing was found
  (probably unused).
- The compositions are at 0x083FC6EC–0x0841B579 (509 of them). The highest
  tile number used by a composition is 0x4D40 (19776), and the tile store
  ends exactly at 0x083048EC (the start of the large sprite tiles). Among
  0–0x4D40, 33 tiles are used by no composition (see
  [Overview](rom-map.md#overview)).

| Number | Content | Used by / document |
| --- | --- | --- |
| 0x10–0x1FA | Dialogue faces (number ÷ 16 = set) | [Dialogue faces and name tags](#dialogue-faces-and-name-tags) |
| 0x1FB–0x301 (including 0x200) | No image of their own; all point to the composition of 0x301 (0x08407246; color numbers 1–8) = a small face with a 「店長」 "manager" name tag. This is also why Takumi casual expressions 1 and 2 and Seiji casual become this mark | No instruction or table that builds 0x200 or 0x301 was found. Confirmed (not found) / Speculative (unused). See [Faces not shown in normal play](#faces-not-shown-in-normal-play) |
| 0x301–0x306 | Six small faces with name tags (0x301 manager, 0x302 Takumi, 0x303 Iketani, 0x304 Kenji, 0x305 Itsuki, 0x306 Natsuki) | – (nothing points to them) |
| 0x307–0x30C | Four hand-shaped marks (0x309, 0x30A, 0x30B, 0x30C; 0x307 and 0x308 are the same as 0x309) | – (nothing points to them) |
| 0x371–0x377 (0x370 + rival) | Name bands of the rivals (池谷浩一郎 Koichiro Iketani, 中里毅 Takeshi Nakazato, 須藤京一 Kyoichi Sudo, 高橋啓介 Keisuke Takahashi, 真子&沙雪 Mako & Sayuki, 真子&沙雪 Mako & Sayuki, 庄司慎吾 Shingo Shoji) | The challenge call screen (0x370 + 0x03004A10 − 1; 0x08541CA4) and the phone screen (0x0809801C–0x0809831C) |
| 0x380 (also 0x378–) | A circled S mark | The phone screen (0x08098370) |
| 0x400–0x403 | Images of a few snow grains (0x400 has 8 grains in 32 × 32, and so on) | – |
| 0x404, 0x405 | Snowflakes of the snow and wind-blown snow (0x404 = a 2 × 2 pixel grain, 0x405 = a single pixel; color number 116) | Script opcodes 61, 66 ([Snow and wind-blown snow](text-and-script.md#snow-and-wind-blown-snow)) |
| 0x406–0xBDF | No images (all the same composition as 0xBE0) | – |
| 0xBE0–0xC5F | Tires of the tire close-ups (0xBE0, 0xC00, 0xC20, 0xC40 + car × 4 + frame) | [Tire close-ups](#tire-close-ups) |
| 0xD80–0xDFF | No images (the same composition as 0xE00) | – |
| 0xE00–0xE0F | Car bodies of the tire close-ups (set A) (0xE00, 0xE08 + car) | [Tire close-ups](#tire-close-ups) |
| 0xE10–0xE1F | Car bodies of the front wheel close-up (0xE10 + car and 0xE18 + car for left and right) | Same (front wheel close-up) |
| 0xE20–0xE2F | No images (the same composition as 0xE30) | Same |
| 0xE30–0xE3F | Car bodies of the tire close-ups (sets B, C) (0xE30, 0xE38 + car) | Same |
| 0xE40–0xE4F | Close-up of the front of the car (around the headlights; 0xE40 + car and 0xE48 + car for left and right) | States 0 (animation 39 'W'; 0x0863419C) and 2 (animation 38 'V'; 0x08634144) of 0x08552CD8 |
| 0xE50–0xE57 | Close-up of the car from behind (0xE50 + car) | States 4 and 6 of 0x08552CD8 (animations 43 '[' and 42 'Z' = the "N cm gap!!" scene; see [The last corner segment](race-mechanics.md#the-last-corner-segment)) |
| 0xE58–0xE67 | Close-up of the car diagonally from behind (around the tail lights; 0xE58 + car and 0xE60 + car for left and right) | [Tire close-ups](#tire-close-ups) (the same parent as the front wheel close-up) |
| 0xE80–0xE8F | Shadows of the tire close-ups (set A) (0xE80, 0xE88 + car) | Same |
| 0xE90–0xE9F | Shadows of the front wheel close-up. The compositions of 0xE80–0xE8F in a different order (0xE90–0xE96 = 0xE88–0xE8E, 0xE97 = 0xE87, 0xE98–0xE9E = 0xE80–0xE86, 0xE9F = 0xE8F) | Same |
| 0xEA0–0xEAF | Shadows of the tire close-ups (sets B, C) (0xEA0, 0xEA8 + car) | Same |
| 0xF41–0xF45, 0xFD8–0xFDB | Single-color shapes (colors 144–159; the edges get brighter in steps). 0xF44 and 0xF45 are pointed arcs (about 24 × 40, a mirrored pair), 0xFDA and 0xFDB thin diagonal bands (about 24 × 24, a mirrored pair) | Overlaid translucently by scene motion type 11 ([Course scenes](#course-scenes)). 0xF44, 0xF45, 0xFDA and 0xFDB in the "N cm gap!!" scene |
| 0xF50–0xF5B (0xF46– are the same as 0xF50) | Name bands of the 12 driving techniques (line-cross attack, feint motion, left-foot braking, handbrake drift, braking drift, zero-countersteer drift, inertia drift, tuck-in, reverse drift, gutter run (entry focus), F-drift, gutter run (exit focus)) | 0x0809CEE0–0x0809D108 |
| 0xF5C–0xF5E | 「メッセージスピード」 "message speed", 「ボイスSE」 "voice SE", 「オートセーブ」 "auto save" | 0x08028240–0x080282A8 |
| 0xF60 (also 0xF5F), 0xF61–0xF64, 0xF65–0xF68 | The phone screen frame; four images of the cell phone and arrows; 「発信」 "calling", 「着信」 "incoming", 「通話中」 "talking", 「通話終了」 "call ended" | 0x08097A98, 0x08098498–0x080985E8 |
| 0xF6C (0xF69–)–0xF6F | "1P Win", "1P Lose", "2P Win", "2P Lose" | 0x08540198 |
| 0xF70–0xF78 | Bands of 1 to 9 blue squares | 0x08098660, 0x080986B4, 0x08541D10 |
| 0xF7F (0xF79–) | The 「改」 "modified" mark | 0x0854CF8C (car selection) |
| 0xF87 (0xF80–) | Frame with 「セーブできませんでした。」 "Could not save." | 0x0801F40C |
| 0xF8F (0xF88–) | "Master!!" | 0x0809D220 |
| 0xF90–0xF95 | Tire smoke (6 frames) | Created every 6 frames by 0x080AED34 and 0x080AEE44 (children of set A) and 0x080AEF4C and 0x080AF058 (children of the front wheel close-up) |
| 0xFA0–0xFBF | "Direction arrows" on the course map screen (32 directions) | [Course map screen](#course-map-screen) |
| 0xFC0–0xFC7, 0xFC8–0xFCF | Eight images of the tuning part categories and eight name bands (engine, turbo, …, other) | – |
| 0xFD0, 0xFD1 | "Wait" (large, small) | – |
| 0xFD2, 0xFD3 | The "PAUSE" window | 0x080A5140 |
| 0xFD4, 0xFD5 | "Draw" (the third sprite after the goal = a draw display) and "Goal" | 0xFD4 at 0x080A4184 (part of the routine 0x080A4164, which is not pointed to from anywhere); 0xFD5 at 0x080A4158 (in the sprite 0x080A411C shown at the goal on Myogi and Akagi) (see [Win and loss](race-mechanics.md#win-and-loss)) |
| 0xFD6, 0xFD7 | "Lose" and "Win" at the goal | Same |
| 0xFE0–0xFE3 (0xFDC– are the same as 0xFE0) | Bands of 「メッセージスピード」 "message speed", 「ボイスSE」 "voice SE", 「オートセーブ」 "auto save" and 「バックアップ」 "backup" | 0x080AD974– |
| 0xFE4 | Frame with 「データがありません。」 "There is no data." | 0x080257F0, 0x080978EC, 0x080B1400 |
| 0xFE5 | "Level Up !!" on the result screen | [Sound effects](text-and-script.md#sound-effects) |
| 0xFE6–0xFE9 | "OK", two small squares, "PRESS START BUTTON" | 0x085515CC–0x08551B94 (name entry screen), 0x080A5498 (title) |
| 0xFEA | The sprite of script opcode 18 (the same picture of the gas station in the evening as background 7, 240 × 104 pixels; its palette is also the same as background 7) | [Opcode list](text-and-script.md#opcode-list) |
| 0xFEB | The end-of-text marker "▼" (8 × 8; tile 2244) | 0x0800D3AC (see [Code at 0x0800CD38– and 0x0800D2CC–](rom-map.md#code-at-0x0800cd38-and-0x0800d2cc)) |
| 0xFEC–0xFEF | Two × marks, two small squares | – |
| 0xFF0–0xFF5 | Start countdown "GO" and "1" to "5" (0xFF0 + number) | 0x080AF16C ([Start sequence](race-mechanics.md#start-sequence)) |
| 0xFF6, 0xFF7 | The up and down arrows on the course map screen | [Course map screen](#course-map-screen) |
| 0xFF8, 0xFFA–0xFFF | A small square and six small triangular arrows | 0x08099998 and others, 0x0854C170 and others (car selection) |
| 0xFF9 | The "auto save complete" banner (a green band with 「オートセーブ完了」 "Auto save complete"; composition 0x0841B45C; seven 32 × 16 parts and one 16 × 16 part, 240 × 16 pixels) | The garage sprite routine 0x0854F6B8 (see [Garage time](story.md#garage-time)) |

## Battle tiles

Status: Confirmed.

- 0x0802FB28 + (number & 0x7FFF) × 32 (4bpp). Bit 15 is a horizontal flip.
- Used by: lines, faces and name tags in battle (drawing 0x08001C84, name tags
  0x0800CF48), the maps of the car selection screen (0x0854C5B8), the course
  maps, the shop description screens, the background of the garage menu, the
  name entry screen, scene drawing methods 2 and 3 and more.
- They reach 1 MB, 0x0802FB28–0x0812FB27. The highest tile number in use is
  13,200 (up to 0x08096D47); code follows.
- How to read them as text is in
  [Battle messages](text-and-script.md#battle-messages).

## Dialogue faces and name tags

Status: Confirmed.

- Name tags: 0x0800D024 + (person number − 1) × 0x28 (6 × 3 maps). There are
  16; the 16th is blank (used for system text such as 「『…』を覚えた」 "Learned
  '…'"). The speaker number is capped at 16 (script opcode 1). Read in one
  place (`add pc`).

| Person number | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Name tag | 店長 (manager) | 池谷 (Iketani) | 樹 (Itsuki) | 啓介 (Keisuke) | 健二 (Kenji) | 京一 (Kyoichi) | 真子 (Mako) | 中里 (Nakazato) | なつき (Natsuki) | 涼介 (Ryosuke) | 沙雪 (Sayuki) | 慎吾 (Shingo) | 拓海 (Takumi) | 文太 (Bunta) | 清次 (Seiji) |

- The person numbers used in normal play are 1–13, 15 and 16. **Only 14
  (Bunta) is not used** (neither Bunta's face nor his name tag appears in
  dialogue in normal play).
- Dialogue faces: 0x0863F044 + person × 0x3C + type × 0x1E + expression × 6 +
  frame × 2 (16 people; 2 face types × 5 expressions × 3 frames) → sprite
  number → sprite drawing (0x080260A0). Face numbers are 0x10–0x1FA, below
  0x200, so they are recorded in the list at 0x030044F8.
- Face number in the script (opcode 3) = type × 0x1000 + person number × 16 +
  expression. Expression 0 = normal, 1 = laughing, 2 = surprised, 3 = crying
  (Iketani) / flustered (Itsuki, Kenji), 4 = crying (Itsuki). Type 1
  (+0x1000) is casual clothes (Iketani, Itsuki, Natsuki, Takumi, Seiji). The
  expression names come from the text of the development expression test
  script (「池谷笑・・・」 "Iketani laughing..." and so on).
- Battle faces: stored in the table of lines in battle by character ID
  (0x08759F78) as a 32-byte palette and a 7 × 8 map (Bunta's is
  0x08001E20 for character ID 14; for the unused face 0x08002814, see
  [Unused messages](text-and-script.md#unused-messages)).
- The caller on the challenge call screen: sprite 0x370 + 0x03004A10 − 1
  (0x08541CA4).

### How the face images are shown

Status: Confirmed (static analysis).

- No routine loads them into VRAM in advance. Like other small sprites, the
  face sprites are copied from the ROM tiles (0x081CF8AC–) by the per-frame
  sprite drawing (0x080260A0 → 0x0802625C, the routine for numbers below
  0x400 at 0x080264F8).
- The faces use tiles 0x0001–0x3EAF (0x081CF8EC–0x082CA4AB), with pixel values
  0–30 (within 32 colors). For example, Iketani's face 0x20 has 19 parts and
  is about 120 × 120 pixels. All expressions in the face table were rendered
  and checked.
- What is special about numbers below 0x200 is the color (palette):
  1. 0x080260A0: if the number is below 0x200, it writes the number at
     0x030044F8 + count × 2 and increments the count.
  2. When drawing (0x080264F8–): if the face is the k-th in the list (k = 0,
     1, …) and k ≥ 1, it ORs k × 32 into every non-zero pixel of the tiles
     as it copies them (0x080265F4–). → The k-th face uses colors 32k–32k+31
     of the sprite palette.
  3. V-blank (0x08000BA4 → 0x08028AC4 → 0x0802E0F0; only while the main loop
     has set the end-of-frame mark 0x030027A8): reads the list from the start
     until 0 (clearing what it reads), and for the k-th number n copies
     0x080290C4 + ((n & 0x1F0) ÷ 16 − 1) × 0x200 to 0x05000200 + k × 64 by
     DMA. The amount copied is whatever value remains in the DMA count
     register (it is not written here).
     - **On the dialogue screens it is always 16 words = 64 bytes = 32
       colors.** Confirmed (static analysis). 0x0802E0F0, which copies the
       face colors, runs in V-blank only while 0x030027A8 (the end-of-frame
       mark) is set and clears the mark there. The mark is set by 0x080003E8
       (the routine that waits for the next frame). The frame loop of the
       dialogue and phone screens, 0x08540B7C, runs 0x080003E8 (sets the
       mark and waits for V-blank) → 0x0802F354 → 0x080260A0 (sprite
       drawing; it first sets the DMA3 count to 16, and the later sprite
       DMAs do not write the count) → 0x080004AC → 0x080003E8 … → the first
       V-blank after the mark copies the face colors. Between 0x080260A0 and
       the face colors, only the palette requests of 0x08028AC4 in V-blank
       (0x030044D8) write the count, with 16 words (0x0802CE38, 0x0802F290,
       0x080290A4) or 128 words (0x08028D60; called only by the title
       0x080A53D8, where no face appears). The sound driver (Thumb) does not
       use DMA3. The dialogue text (V-blank) and the OAM copy come after the
       face colors, and 0x080260A0 of the next frame sets the count back to
       16.
- Palette store: 0x080290C4–0x0802CD03. 0x200 bytes (256 colors) for each set
  of numbers (every 0x10), of which the first 32 colors are used (the rest is
  0x03E0 padding). The last set, 0x1F (0x0802CCC4–), has only 64 bytes and is
  followed directly by code (0x0802CD04).
- Sets and people: set = sprite number ÷ 16, in the same order as the person
  numbers (1 manager … 15 Seiji). Casual clothes are the set plus 0x10
  (Iketani 0x12, Itsuki 0x13, Natsuki 0x19, Takumi 0x1D, Seiji 0x1F). Bunta
  is set 0x10 (0x100–0x102; the set 0xE of person number 14 is not used).
  The unused sets are 0xE, 0x11, 0x14–0x18, 0x1A–0x1C and 0x1E.
- In terms of colors, up to eight faces can be shown at once (256 ÷ 32).

### Faces not shown in normal play

Status: Confirmed.

- The face table (0x0863F044) holds 66 faces. Compared with the faces shown by
  the script in normal play (opcode 3):

| Category | Faces (script numbers) |
| --- | --- |
| Shown only in the development expression test (10) | Kenji flustered (83), Ryosuke surprised (162), Bunta normal (224), Iketani casual crying (0x1023), Itsuki casual laughing, surprised, crying (0x1031, 0x1032, 0x1034), Natsuki casual normal (0x1090), Takumi casual laughing, surprised (0x10D1, 0x10D2) |
| Shown nowhere (8) | Seiji laughing, surprised (241, 242), Seiji casual normal, laughing, surprised (0x10F0–0x10F2), Iketani expression 4 (36) and Iketani casual expression 4 (0x1024) (both fillers repeating the first frame of "normal" three times), Keisuke expression 3 (67; frames [0, 64, 0], unfinished) |

- The expression test script shows 192 (normal) instead of 194 for Shingo's
  "surprised" (a mistake in the test; the main story uses 194 in two places).
- Many of these have no image of their own and point to the same composition
  as another face (the color is decided by the number's set, so another
  person's shape is shown in the person's own colors). Confirmed (shapes;
  checked by rendering).
- **In the expression test they appear as another person's shape or as a
  mark.** Confirmed (static analysis; rendering). Not confirmed in an
  emulator. The expression test script (0x0851DB7C–) shows all ten faces
  above with face_show, and the path from the face table 0x0863F044 → the
  sprite number → the composition pointed to by the sprite table follows the
  table below. The borrowed images use color numbers 1–30 (1–8 for the
  mark), which fit in the 32 colors of the face's own set. The ten faces were
  rendered in their own colors (for example Kyoichi's shape with Kenji's
  orange jacket, and the "manager" mark in Takumi's casual colors). Seiji's
  laughing and surprised faces (241, 242) and Seiji casual (0x10F0–) are not
  in the test either (the test shows only 240 for Seiji).

| Face | Actual shape |
| --- | --- |
| Kenji expression 3 (flustered; sprites 0x5C, 0x5E) | Kyoichi's (0x60) shape in Kenji's colors |
| Ryosuke expression 2 (surprised; 0xA8, 0xAA) | Sayuki's (0xB0) shape in Ryosuke's colors |
| Seiji expressions 1 and 2 (laughing, surprised; 0xF4–0xFA) | Bunta's (0x100) shape in Seiji's colors |
| Iketani casual expression 3 (crying; 0x12C, 0x12E) | Itsuki casual normal's (0x130) shape in Iketani's casual colors |
| Itsuki casual expressions 1–3 (0x134–0x13C) | All the same single image (a surprised face) |
| Itsuki casual expression 4 (crying; 0x13F) | Natsuki casual's (0x190) shape in Itsuki's casual colors |
| Takumi casual expressions 1 and 2 (0x1D4–0x1DA), all of Seiji casual (0x1F0–0x1FA) | The mark of sprite 0x301 (a small face with a "manager" name tag) |

- Bunta normal and Natsuki casual normal have images of their own.

## Car images

### Cars in the race

Status: Confirmed (static analysis).

- Sprite number = 0x1000 × (car + 1) + **direction × 4 + frame**. The sprite
  table 0x083D86EC ends exactly with the eight cars + 0x9000 entries.
  - **Direction 0–63** (one step = 5.625°): 0 straight from behind, 16 side
    (front to the right), 32 straight from the front, 48 side (front to the
    left), 63 almost from behind. The 64 directions of the S13 were rendered
    and checked.
  - **Frame 0–2**: the three frames of the tire rotation. In side views only
    the tiles at the two tires differ between frames (19 tiles for the S13 at
    direction 16). The views straight from behind and from the front are the
    same in all three frames. Frame 3 is not used (the same composition as
    frame 0 of the next direction).
  - **0x100–0xFFF (the upper 4 bits) are not used.** The table entries point
    to the same composition as the next number with an image (number 0 of
    the next car). The exception is the EVO III below.
- The directions that have images differ by car: only the S13 has all 64. AE86
  26 directions, R32 and EVO III 29, FD, FC, Sileighty and EG-6 26.
  Directions without an image point to the same composition as the next
  direction that has one. → Each car has 78–192 images of its own
  (directions × 3 frames).
- **Exception: 0x4100–0x4FFE of the EVO III (car 3)** all point to one
  special image (composition 0x0843717A). It is a front view of the Lancer
  Evolution and has the right colors with the tenth entry of the car color
  table (0x0802DE5C; used nowhere else). The second car (Seiji's) that script
  opcode 58 shows with 0x44FE in chapter 19 is this image. Confirmed
  (rendered).
- Composition ranges: car 0 from 0x0841B57A, …, car 7 up to 0x0844AA7A. One
  image is 128 × 64 pixels: the composition is u16 × 128 (64 tiles for the
  left half + 64 for the right half). Tiles are 0x083048EC + number × 64
  (256-color 8 × 8). Shown as two 64 × 64 sprites (0x080266BC).
- Colors (palettes): table 0x0802CDF4 → 0x200 bytes per car (color number ×
  64). The color number is runner struct +0x40.
- How the race uses them:
  - The base = 0x1000 × (car + 1) is stored at 0x03006960 (0x0300699C for
    the rival), and two sprites (0x030068F0, 0x030068F4) are created (the
    routine that starts an animation, 0x08639814). The scene motion
    (keyframes) decides the direction, and the sprite number is set to "base
    | direction × 4 | current frame" (0x0863B0AC, 0x0863B150; keyframe +8 ÷
    0x10000 is the direction).
  - Direction snapping: every frame, table 0x087FF1D0 (64 entries) replaces
    the direction with "a direction that has an image" (0x08636CF4). The
    table holds the 26 directions of the FD and others (0, 1, 2, 3, 5, 7, 9,
    16, 23, 25, 27, 29, 31, 32, 33, 35, 37, 39, 41, 48, 55, 57, 59, 61, 62,
    63). The same table is used for the overlap calculation of the two cars
    (0x087FDFD0 + snapped direction × 0x48; see
    [Overlap of the two cars in a corner](race-mechanics.md#overlap-of-the-two-cars-in-a-corner)).
  - Frame: 0x03005128 advances by 0x0300512C (normally 0x8000 = 0.5) every
    frame and wraps to 0 at 3, and its integer part goes into the low 2 bits
    of the number (0x08636C58; stops when 0x03005124 is 0).
- Examples on other screens: the car selection uses 0x1000 × (car + 1) +
  0xC0 (direction 48) and + 0x80 (direction 32 = front). The EVO III in
  chapter 1 uses 0x4044–0x4046 (three frames of direction 17), the R32 in
  chapter 5 0x305C–0x305E (three frames of direction 23), and the FC3S in
  chapter 11 0x6004 → 0x60FC → 0x60F8 … → 0x6000 → 0x601C (turning from
  direction 1 through 63, 62, 61, 59 and back through 0, 1, 2, 3, 5, 7).

### Tire close-ups

Status: Confirmed (static analysis).

- The "tire close-up" race animation is built from small sprites for the car
  body, the turning tires and the shadow, attached as children to a parent
  sprite. There are three sets, and all of them use per-car images (number =
  base + car; tires are base + car × 4 + frame).

| Set | Parent routine | Body | Tires (frames 0–2) | Shadow and others | Used by |
| --- | --- | --- | --- | --- | --- |
| A Start | 0x0854204C | 0xE00 + car (state 0), 0xE08 + car (state 3) | 0xC00 + car × 4, 0xBE0 + car × 4 (child 0x0854214C) | 0xE80 + car, 0xE88 + car (child 0x08542294). Also children 0x080AED34, 0x080AEE44 | Animations 74, 85, 95, 105 (record types 0x02, 0x0B, 0x13, 0x1B = the start check; routines 0x08634948, 0x08634A30). The motion is 0x08643E48 + start animation number 0x03006928 × 0x1C (0x086442E0 for the EG-6) and so on. Also used by script opcode 51 |
| B | 0x0853B868 | 0xE30 + car (state 0), 0xE38 + car (state 2) | 0xC20 + car × 4, 0xC40 + car × 4 (child 0x0853BA74; parent's y + 12) | **0xEA0 + car, 0xEA8 + car** (child 0x0853BB54; x + 16 / −16 and y + 4 from the parent) = the shadow on the ground under the car (a dark band; two kinds, left and right) | Animations 48 and 49 (common records 36, 37 '^' '_'). Called by the check result routine 0x086275C8 for result −1 (a successful gutter run) |
| C | 0x08552954 (created by 0x08633FE0 with a position and direction) | Same as B | Child 0x08552B30 (same numbers as B) | Child 0x08552C38 (same numbers as B) | Animations 40 and 41 (common records 32, 33 'X' 'Y'). Called by 0x086275C8 for result 0 (on the line) when bit 0 of check record +2 is 0 |

- The tire frame advances 0 → 1 → 2 → 0 every 0x03004A18 frames (set by the
  start animation for A; B stores 2).
- States 0 and 2 (0 and 3 for A) differ in the left/right direction (the
  images are mirror images).
- The set C routine is placed near the name entry routine (screen mode 7) but
  has nothing to do with the name entry screen.
- Animations 44 and 45 (records '\' ']') also have routines that create set C
  (0x08634474, 0x086344F8), but '\' and ']' appear in no course record and no
  common record → unused. Confirmed (all records traced).
- States 4 and 6 of set B use 0xE20 + car and 0xE28 + car, but B is only
  created in states 0 and 2. 0xE20–0xE2F have no images and point to the
  same composition as 0xE30.
- **Front wheel and diagonal rear close-ups** (parent 0x085423EC). Confirmed
  (static analysis; rendering). States 0 and 2 show the car body of the
  front wheel close-up, 0xE10 + car and 0xE18 + car (left and right). The
  children are the spinning tire (0x0854250C: 0xC00 / 0xBE0 + car × 4 +
  frame), the shadow (0x08542624: 0xE90 + car, 0xE98 + car) and the tire
  smoke (0x080AEF4C, 0x080AF058). They are created by animations 34 and 35
  (records '=' '>'; 0x08633A18, 0x08633AC0) and 62 and 63 ('b' 'c' = a large
  overspeed in segment 2 and others; 0x08633B68, 0x08633C40; per-frame
  routines such as 0x08633BB8 stop or slow the tire = 0x03004A18). States 4
  and 6 show the car diagonally from behind, 0xE58 + car and 0xE60 + car
  (animations 36 and 37 '?' '@'; 0x08633F6C, 0x08633FA8 → 0x08633D18).
- **Close-ups of the front and the rear of the car** (0x08552CD8): states 0
  and 2 show the front, 0xE40 + car and 0xE48 + car (animations 39 'W' and 38
  'V'); states 4 and 6 show the rear view, 0xE50 + car (animations 43 '[' and
  42 'Z').
- Set A shows a rear wheel, but **only for the EG-6 (car 7, FF) it shows a
  front wheel** (0xE07 and 0xE0F show the area around the front wheel, the
  same side as 0xE17 and 0xE1F), so the set A shadows 0xE87 and 0xE8F are
  mirrored only for the EG-6. In the front wheel close-up all eight cars show
  a front wheel, so a separate order of the shadows matching the front wheel
  (0xE90–0xE9F) exists. Confirmed (rendering).

### Car selection screen

Status: Confirmed.

There are three sets of screens, each going "car list → body color →
confirmation". The cursor is 0x03004A2C.

| Set | Situation | Routine | Cursor range |
| --- | --- | --- | --- |
| A | Start of the story (screen mode 5) | 0x0854C0F4– | 0–7 (wraps with `and #7`; 0x0854CF08, 0x0854CF24, 0x0854CF30) |
| B | Free Battle (screen mode 19; confirming goes to mode 22) | 0x0854D40C– | 0–10 (0–7 normal cars, 8–10 saved cars. The limit 0xA is written directly in the code: 0x0854DB40, 0x0854DB60, 0x0854DB98). Saved cars without a save are skipped (0x0854DC68: 8, 9 and 10 when 0x03004A50 is 1, 2 and 3) |
| C | Link battle (screen mode 20; confirming goes to mode 26) | 0x0854DCC4– | 0–10 (8 normal cars and 3 saved cars; 0x0854E3E0, 0x0854E400, 0x0854E438. Whether a car can be chosen is decided at 0x0854CEAC) |

- The body color screens are 0x0854C274, 0x0854D800 and 0x0854E0AC, which
  share the number-of-colors table 0x0854C34C. Confirming stores the cursor at
  0x03004A20 and runner +0x10, and the color at 0x03004A28 and runner +0x40
  (confirm routines 0x0854C520, 0x0854DAE4, 0x0854E354).
- The saved cars (3) keep [car, color] at 0x03004A38– (0x0854CE38–).

| Shown on screen | Address and layout | Entries |
| --- | --- | --- |
| Car (center of the screen) | The same car sprites as in the race. Number = car << 12 + 0x10C0 (= 0x1000 × (car + 1) + direction 48; 0x085427E8, position 0x50, 0x50) and car << 12 + 0x1080 (direction 32 = front; 0x08542814, 0xB8, 0x50) | – |
| Palette (color samples, car name and so on) | 0x08542974 + car × 32 → BG palette 10 (read in 4 places: 0x085428E8, 0x0854C234, 0x0854D7C0, 0x0854E06C) | 8 |
| Specifications (car name, length, height, width, displacement, aspiration, drive) | 0x08542A74 + car × 0x4B4 (30 × 20 maps; drawn by 0x08542860 and redrawn by 0x0854282C when the cursor changes) | 8 |
| Body color (car name, color samples, guide text) | 0x08545014 + car × 0x968 (two maps; 0x085428A0) | 8 |
| Confirmation (car name, OK / CANCEL) | 0x08549B54 + car × 0x4B4 (0x08542934) | 8 |
| Background | 0x0854C740 (30 × 20; drawn by calling the 0x08000E88 = IWRAM 0x03001F80 routine in ROM directly; 256-color tile store, palette 0x0854CBF4) | 1 |

- The four tables of palettes, specifications, body colors and confirmation
  are packed with no gaps at 0x08542974–0x0854C0F3, followed directly by
  code.
- The text in the maps uses the battle tiles (including digits, Latin
  letters, 「全長」 "length" and so on).

### Cars on other screens

Status: Confirmed.

- The car on the garage and challenge call screens: 0x0854E698.
- Cars in script cutscenes (opcodes 19, 49, 57, 58 and others): see
  [Car sprites in cutscenes](text-and-script.md#car-sprites-in-cutscenes).

## Screen images

Status: Confirmed.

| Item | Address and layout | Read at |
| --- | --- | --- |
| Course map (the shape of the road from start to goal) | 0x0844AA7C + course × 0xE14 (30 × 60 map, header `1E 3C 07 00`, battle tiles; drawn from row 0x030047C8 >> 3). Followed directly by code at 0x0844E2CC | 0x0844E3EC |
| Result screen (photo of the course, battle record, win rate and so on) | 0x0853DDA8 + course × 0x4B2 (30 × 20, 256-color tile store), palette 0x0853BED8 + course × 0x200 (screen mode 23) | 0x0853BDC8, `add pc` 0x0853BE58 |
| Course selection images (course name and the shape of the road) | Table 0x080AAFFC (4 entries: 0x080AB01C–); in screen mode 26 when 0x03004B50 ≠ 8, table 0x080AB00C (4 entries: 0x080AC2E4, 0x080AC796, 0x080ACC48, 0x080AD0FA). 256 colors | `add pc` 0x080AAFA8, 0x080AAFCC |
| Arrow table of the course map screen | 0x080AF530[course] (see [Course map screen](#course-map-screen)) | `add pc` 0x080AF42C |
| Background of the Free Battle opponent selection | 0x084502B4 + slot × 0x4B2 (a full-screen image), palette 0x08452D44 + slot × 0x200 (see [256-color tile store](#256-color-tile-store)) | `add pc` (inside 0x0845026C and 0x08452CF8) |
| Shop description screens | 0x08455E04 + (category × 2 + k) × 0x388 (30 × 15, 16 screens) | 0x08455A94– |
| Garage menu | Background map 0x080993FC and others (the text 「携帯電話・カスタム・ドラテク・SAVE/LOAD・EXIT」) | – |
| Name entry screen | Maps 0x08550F54 (drawn by 0x0854C5B8) and 0x08550AA0 (drawn by 0x0802F550). Battle tiles, palette 0x085506A0 (`add r5, pc, #0x14c` at 0x0855054C) | – |

## 256-color tile store

Status: Confirmed (static analysis).

- The store is **0x08556B0C–0x08622C4B (numbers 0–13060, 835,904 bytes)**.
  Number 0 is 64 bytes of 0 and is never read by the drawing routine (a map
  value of 0 means "an empty cell; copy nothing"). **Every number 1–13060 is
  used by some image** (no gaps).
- 0x08622C4C, right after it, is the first function of the Thumb code (the
  battle start). The bottom two rows (49 cells) of the all-wins ending image
  use the tiles at 0x0862200C–0x08622C4B, which render as a natural
  continuation of the road. Nothing (`bl` or address) points into
  0x08622000–0x08622C4B.
- Tile numbers are 15 bits, so they reach only 2 MB, 0x08556B0C–0x08756B0B.
  The part of that range after the store is filled with Thumb code, tables,
  sound and the rival AI tables.

### Drawing routines

| Entry | Content | Called from |
| --- | --- | --- |
| 0x08000E74 | Sets the VRAM tile destination = 0x06000000 + sl × 64, then goes to IWRAM 0x03001F80 (= 0x100 bytes of ROM 0x08000E88 copied at boot) | 9 places |
| 0x08000E7C | The caller sets the destination, then goes to 0x03001F80 | 0x080A7FFC (ending) |
| 0x08000E88 | Runs the routine in ROM as it is | 0x0854C73C (car selection background) |
| 0x08000F04 | A version that copies each tile only once (IWRAM 0x03000B00 = ROM 0x08000F10. It records pairs of copied tiles and positions at 0x030027D8 to reuse them, and leaves the next position at 0x030027D0) | Only 0x080AA360 (see [The routine that is never called](#the-routine-that-is-never-called-0x080aa354)) |

- The routine at 0x03001F80: a map is [width, height] (one byte each) + a list
  of u16. Bits 0–14 of a value = tile number, bit 15 = horizontal flip. If the
  value is not 0, it copies the 64 bytes at 0x08556B0C + number × 64 by DMA
  and writes the copy order number (sl, sl + 1, …) into the screen map. →
  Every cell is copied even for the same tile, so the VRAM needed is "number
  of cells × 64" regardless of the image. There is no vertical flip and no
  palette switching (256 colors).
- Only the constants of these two routines (0x08000F00, 0x08000FDC) read the
  base 0x08556B0C. 0x08000F00 is inside the copy of 0x08000E88, so in IWRAM
  it is 0x03001FF8.
- 0x08000FE8 (called from 3 places), which clears 0x030027D8, shares the
  record area with the same mechanism for 4bpp (0x0802F550).

### Images that use the store

63 images.

| Drawn by | Map | Screen |
| --- | --- | --- |
| 0x0809D5BC (script opcodes 11, 46), 0x0809D62C (from the chapter map entry 0x0845A838; the number is 0x03004634) | Table 0x0809D670 (19 entries; 0 and 1 are the same 0x0809D6BC = 30 × 20, 2–18 are 30 × 13). Palettes from table 0x080A11B4 | Dialogue backgrounds (see [Backgrounds](text-and-script.md#backgrounds)) |
| 0x0855562C (right after the routine of script opcode 18, 0x08555538) | 0x0809EAB4 (the same as background 7), palette 0x080A1E00 | Draws background 7 (the gas station in the evening) to the BG palette 0x05000000 and the map 0x0600E800 (the same as opcode 46(7)). **Never called.** Confirmed (static analysis; no `bl`, `b`, address value or Thumb veneer). Probably left over from when the change of opcode 18 was cleaned up inside the routine (Speculative) (see opcode 18 in [Opcode list](text-and-script.md#opcode-list)) |
| 0x080A53D0 | 0x080A6ADC | Title (mode 0) |
| 0x080A56C0 | 0x080A6F8E, palette 0x080A5734 | GAME OVER (mode 9) |
| 0x080A7FFC | 0x080A7440 (with losses, palette 0x080A5D74) / 0x080A78F2 (all wins, 0x080A5F74). Switched by 0x080A7FB4 | Ending (mode 40). With losses: the rear view of the AE86 driving away; all wins: the AE86 and the FD from the front with the title text. The maps are read with `ldrne` / `ldreq` |
| 0x080AAFEC | Table 0x080AAFFC (4 entries: 0x080AB01C–); in screen mode 26 when 0x03004B50 ≠ 8, table 0x080AB00C (4 entries: 0x080AC2E4–) | Course selection |
| 0x084502A8 | 0x084502B4 + slot × 0x4B2 (9 images) | Free Battle opponent selection (below) |
| 0x0853BDE4 | 0x0853DDA8 + course × 0x4B2 | Result screen |
| 0x0854FB9C | Table 0x0854FC24[0x03004A80] (8 entries; 0x0853DDA8 + k × 0x4B2 with k = 0, 0, 4, 5, 2, 2, 1, 4), palettes from table 0x0854FC44 | Mode 30 (story battle records). k = 4 and 5 are photos of places that are not courses (something like a park at night, and a shop), used only by this screen. Which places they are is Not investigated |
| 0x0854C73C | 0x0854C740, palette 0x0854CBF4 | Car selection background |
| 0x08553178 | 0x08553B94 + k × 0x4B2 (5 images), palettes 0x08553194 + k × 0x200 | Backgrounds of the mode select (mode 8): Story, Free Battle, Link, Option, and Free Battle when it cannot be chosen yet (「ストーリーモードで対戦した相手、走行したコースで遊べるようになります。」 "You can play against the opponents you raced and on the courses you drove in Story mode."; when 0x03004AC4 = 1, 0x03004058 = 0 and 0x03004050 and 0x03004054 are 0) |
| 0x080AA354 (not called) | 0x080AA364 (32 × 32, drawn with 0x08000F04) | See [The routine that is never called](#the-routine-that-is-never-called-0x080aa354) |

- Rendered and checked: the two ending images, the five mode select images,
  the result screens for k = 0, 4 and 5 and the nine opponent selection
  images.
- The jumps to the drawing routines (0x08000E40–0x08000FFC) were searched for
  among all ARM `b` and `bl` in the ROM (apart from two chance matches inside
  waveforms, the table above is complete).

### Layout of the store

For each image, its tiles are laid out roughly in drawing order (from the top
left). Tiles shared by several images (black and so on) are placed with the
image that comes first. Main ranges (numbers: the image that first uses the
range):

| Numbers | Address | Image |
| --- | --- | --- |
| 1–1848 | 0x08556B4C– | Dialogue backgrounds 2–6 |
| 1849 | 0x0857394C | One tile shared by the car selection background, the title and GAME OVER |
| 1850–2052 | 0x0857398C– | Car selection background |
| 2053–3531 | 0x08576C4C– | Dialogue backgrounds 8, 9, 10, 13 |
| 3532–4095 | 0x0858DE0C– | Title |
| 4096–4831 | 0x08596B0C– | Dialogue backgrounds 14, 17 |
| 4832–5569 | 0x085A230C– | Opponent selection (frames and the like shared by the 9 images; mainly 6, 0, 2, 8) |
| 5570–5957 | 0x085ADB8C– | Dialogue background 18 |
| 5958–6058 | 0x085B3C8C– | Opponent selection 8 |
| 6059–8101 | 0x085B55CC– | Dialogue backgrounds 0, 7, 11, 12, 15, 16 |
| 8102–8187 | 0x085D548C– | The common part of the result screens (the same 86 tiles in all 6) |
| 8188–8309 | 0x085D6A0C– | GAME OVER |
| 8310–10040 | 0x085D888C– | Mode select 0–3 |
| 10041–10952 | 0x085F394C– | Opponent selection 1, 3, 4, 5, 7 |
| 10953–11341 | 0x08601D4C– | Mode select 4 |
| 11342–11935 | 0x08607E8C– | Ending (with losses) |
| 11936–12461 | 0x0861130C– | Course selection |
| 12462–13060 | 0x0861968C–0x08622C4B | Ending (all wins) |

- The photos of the result screens share the tiles of the dialogue
  backgrounds that use the same photos (k = 0, 2 and 4 use 224–234 tiles from
  the ranges 2053–3531, 4096–4831 and 6059–8101 respectively).

### Background of the Free Battle opponent selection

- A "full-screen image" for each slot (including the car, the person, the car
  name, the name, the stars and the button guide). All 9 slots were rendered
  and checked.
- Map: 0x0845026C (called from the per-frame routine of the opponent
  selection, 0x084540DC). Only when the slot (the cursor uses +0x10 of the
  rival's runner struct 0x030046F0) differs from the slot drawn last,
  0x030047D0, it draws 0x084502B4 + slot × 0x4B2 with 0x08000E74. The
  address is built with `add r1, pc, #0xc`, so no constant in the ROM points
  to it. 30 × 20, copied cell by cell (600 tiles, 37.5 KB).
- Screen: BG3 (BG3CNT 0x1C83: 256 colors, tile base 0x06000000, map
  0x0600E000, priority 3). BG0 (0x1F0C) is for text and the like. DISPCNT
  0x1940 (0x084501AC).
- Palette: 0x08452CF8 (called from the initialization 0x084501D0 and the
  per-frame 0x084540D8). Under the same condition, it copies the 256 colors at
  0x08452D44 + slot × 0x200 to the BG palette 0x05000000 by DMA.
- Tile numbers: 0x01C4–0x2AC8 (242–339 kinds per slot. 52 kinds are used by
  all 9 slots: frames, stars, button guide and so on).
- Address order: maps 0x084502B4–0x08452CC5 (9 × 0x4B2) → the palette routine
  0x08452CF8 → palettes 0x08452D44–0x08453F43 (9 × 0x200) → the opponent
  selection routine 0x08453F44. Both tables are surrounded by code.

### The routine that is never called (0x080AA354)

Status: Confirmed (no callers) / Speculative (leftover from an older build).

- 0x080AA354 only draws the map 0x080AA364 (32 × 32) to 0x0600E000 with the
  version that copies each tile only once (0x08000F04). The preceding
  0x080AA300–0x080AA353 is 0, and nothing (`bl`, `b` or address) calls it.
- The map uses numbers 10604–10768, all tiles of images such as opponent
  selection 4. Rendered, it only shows pieces of a person's image scattered
  about and does not form a picture → probably a map left from a time when
  the store numbers were different. No tile is used only by this map.
- Only this routine uses the version that copies each tile only once
  (0x08000F10 = IWRAM 0x03000B00) → in the current game it never runs
  (Speculative).

## Illustrations

Status: Confirmed.

- The backgrounds of the race scenes and the illustrations of the script
  (opcodes 41, 42, 71).
- Tiles: 0x080B1538 + number × 32 (4bpp). 25,484 tiles at
  0x080B1538–0x081786B7. The highest number used by the maps of the 426
  illustrations is 0x638B.
- Images: 426 at 0x081786B8–0x081CF8A9. Format: "palette (32 bytes) + [w, h,
  ?, 0] + u16[w × h]". Widths are 30, 35, 38, 40, 60, 64, 74, 90 and 120;
  heights are 10–32. 418 are pointed to by scene table arguments
  (0x087FC89C–) or script opcodes 41, 42 and 71. 8 are not pointed to from
  anywhere (see [Detailed ranges](rom-map.md#detailed-ranges)).
- The first, 0x081786B8, is the empty image used "when there is no image"
  (the palette is all 0 and the 64 × 32 map is tile 0 only; see
  [Free space](rom-map.md#free-space)). Used by script opcode 41 (0x0862BA3C)
  and opcode 71 (0x0862BAE0) when the image address is 0, and by the race
  background drawing (0x0863A8C0) when there is no image. Also values in
  tables (0x0863E9C0, 0x0863E9DC, 0x08647280).
- Drawing (the drawing methods in [Course scenes](#course-scenes)):
  0x080012C0 and others → IWRAM 0x03000600 (ROM 0x0800133C) collect the tile
  addresses in the list at EWRAM 0x02000000–, and during V-blank IWRAM
  0x03000900 (ROM 0x08000FFC) copies them to VRAM by DMA. The area drawn is
  "31 × 11 from the scroll position" (31 × 13 in screen mode 32).
- **The tile numbers reach only the 1 MB at 0x080B1538–0x081B1537 (32768
  tiles), not the expansion area beyond 8 MB (0x08800000–).** Confirmed
  (static analysis). The drawing routine (IWRAM 0x03000600) turns a map value
  into (value & 0x7FFF) × 32 with `lsls #17` → `lsr #12` and adds it to a
  base (bit 15 is the horizontal flip). Each drawing method reads the base
  from a literal: the illustration tiles 0x080B1538 (methods 0, 1, 4;
  0x0800112C, 0x0800128C, 0x08001304) or the battle tiles 0x0802FB28
  (methods 2, 3). The highest number used is 0x638B; the addresses for
  0x638C–0x7FFF (7284 tiles, 0x08178AB8–0x081B1537) hold the illustrations,
  the small sprite tiles and other data. To put new illustrations in the
  expansion area, the base literal would have to change (shifting every
  existing illustration) or a separate drawing routine would be needed.

## Course map screen

Status: Confirmed (static analysis).

- The course map screen that appears when SELECT is pressed during record
  'e' (「MAP表示」 "MAP display") in a race (see
  ['e' (0x65): MAP display](data-structures.md#e-0x65-map-display)). While
  0x030047C0 (which 'e' it is) is not 0, it is shown by 0x0844E2CC, called
  from the per-frame battle routines (0x080A3F28, 0x080A41D8).

### Flow (0x0844E2CC)

- Creates three sprites (the direction arrow 0x080AF3F4, the up arrow and the
  down arrow) → draws the map (0x0844E3E0; map 0x0844AA7C + course × 0xE14,
  course 0x030047B8) → moves the three every frame and shows them with the
  sprite drawing (0x080260A0). The menu time remaining is set to 0. Any of A,
  B, SELECT or START (0x030044AE & 0xF) returns, setting 0x030047C0 = 0 and
  removing the sprites.

### Direction arrow table (0x080AF530)

- 0x080AF530[course] → Akina 0x080AF540 (8 entries), Myogi 0x080AF580 (4),
  Akagi 0x080AF5A0 (6), Irohazaka 0x080AF5D0 (6). The entry used is
  0x030047C0 − 1. There is no range check.
- One entry = u16 × 4:

| Offset | Meaning | Handling (0x080AF3F4, the sprite routine; sprite 0x03002680) |
| --- | --- | --- |
| +0 | x of the arrow (screen pixels; it does not move sideways) | +0x0A (x) |
| +2 | y of the arrow (pixels on the map; the map is 30 × 60 = 240 × 480 pixels) | Stored at +0x44; every frame the screen y = +0x44 − vertical offset |
| +4 | Sprite number of the arrow (small sprite 0xFA0 + direction) | +0x04 |
| +6 | Initial position of the screen (the y on the map of the top of the visible area) | Split into the first row drawn 0x030047C8 and the vertical offset 0x030044C2 (below) |

- Sprites **0xFA0–0xFBF are arrows in 32 directions** (one step = 11.25°;
  0xFA0 up, 0xFA8 right, 0xFB0 down, 0xFB8 left, clockwise). The table uses
  0xFA3–0xFBE. Confirmed (rendered).
- The arrows of the tables were drawn over the four course maps: all are on
  the road and point in the driving direction (start → goal). For example,
  the first entry for Akina is partway down a slope, before corner 1 (left)
  that follows, and the second is before corner 2 (right). Confirmed
  (rendered).
- The number of entries equals the number of 'e' records (Akina 8, Myogi 4,
  Irohazaka 6), and **only Akagi has 6 entries, one more than its 'e' records
  (5)**. The sixth is closer to the goal than the fifth (before corner 10),
  just before the last corner (12), and is never used.
- The table address is built with `add r6, pc, #0xFC` (0x080AF42C), and the
  Akina table (0x080AF540) follows right after the four addresses.

### How the initial position (+6) is split

Only 32 rows (256 pixels) of the map are drawn in VRAM (0x0844E3E0: from row
0x030047C8 >> 3). The value v of +6 is split as follows (in every case "first
row drawn + vertical offset = v"):

- v < 0x58: first row 0, vertical offset v.
- v − 0x58 ≥ 0xE0: first row 0xE0, vertical offset v − 0xE0.
- Otherwise: first row v − 0x58, vertical offset 0x58.
- After that, up and down on the D-pad (bits 6 and 7 of 0x030044AC) move the
  vertical offset by ∓4 every frame (kept within 0–0xB0). → About 88 pixels
  above and below the initial position, 256 pixels of the map in all, can be
  viewed (not the whole map).
- Whether an end has been reached is stored at sprite +0x58 (1 = top end,
  2 = bottom end). The up arrow (sprite 0xFF6 at (8, 6); 0x030026E0, routine
  0x0844E4DC) and the down arrow (0xFF7 at (8, 0x4B); 0x03002740, routine
  0x0844E570) blink with bit 4 of 0x030027A0 only when not at that end (they
  are hidden with y = 0x80).
- **The visible area is the top 80 pixels (10 rows) of the screen.**
  Confirmed (static analysis). The battle screen setup (0x080A51A8) sets
  DISPCNT 0x1740 (BG0, 1, 2 and sprites; no windows), BG0CNT 0x1F0C
  (priority 0), BG1CNT 0x1E02 (2), BG2CNT 0x1D03 (3) and BG3CNT 0x1C05
  (priority 1, tiles 0x06004000, map 0x0600E000). The map screen draws the
  map on BG3 and adds 0x800 to DISPCNT (0x0844E478). 0x0802F484 sets BG0's
  vertical offset to 0xB0 (176) and draws the 30 × 10 map 0x0802F6C0 (the
  frame at the bottom) → it appears at screen y 80–159. None of its 300
  cells is 0 and it has no transparent pixel. BG0 is above BG3, so the map is
  hidden in the bottom 80 pixels. BG3's vertical offset is 0x030044C2 (the
  BG offset list 0x030044B4– is copied by 0x08026E88). The y of the up and
  down arrows (6 and 0x4B) and the maximum vertical position (0xE0 + 0xB0 =
  400) = map height 480 − 80 also agree. This is the same height as the race
  scenes. The table values +2 − +6 are 36–53, which puts the arrow near the
  middle of the visible area.

## Course scenes

Status: Confirmed.

The background of the upper part of the race screen (an illustration, 10 rows
= 80 pixels high) is not a picture made for each course. Each kind of
animation has a shared "scene table", and a course lists by number which
entries of it to use.

1. Scene lists: 0x08759F68[course] → a list of bytes (Akina 160, Myogi 148,
   Irohazaka 160, Akagi 156) stored at 0x03005F3C (0x08622D7E). The read
   position is 0x03005FBC (0 at the battle start). The table of lines in
   battle follows directly.
2. Among the record start handlers, the types that read a scene ('%', ''',
   '-', '/', '1', '3', '5', '7', '9', '=', '?', 'A', 'C'–'F', 'M', 'O' and
   others) read from the list and return the value → FUN_0862303c stores it
   in the scene number 0x030060FC (−1 keeps the previous one). Which position
   is read and how far the read position advances depend on the record type
   (see [How scene numbers are read](#how-scene-numbers-are-read)).
3. If there is an animation number, FUN_08639814(animation, scene) is called.
   [2] of the animation table 0x086463E4 + animation × 16 ([start routine,
   per-frame routine, scene table, flags]; numbers 0–125; from 126 on it is
   other data) is the scene table (one per animation number, regardless of
   the course).
4. The scene selection routine (0x0863AA78): if +4 of scene table + scene ×
   12 is 0, scene 0 is used instead. It stores the drawing function at
   0x030066A8, calls the motion type's "start function" with the argument
   address, and stores its "per-frame function" at 0x030051E0.
5. Per-frame drawing (0x0863A8C0): only when image A (0x030051E8), image B
   (0x030051EC), the horizontal offset (0x03006A08) or the vertical offset
   (0x03006A0C) changes does it redraw with the function in 0x030066A8. An
   image of 0 means the empty image 0x081786B8.

- Straights (')' '*' '+' ',') and corners ('9' ':') have animation number 0
  and keep the background.
- Scene numbers are 0x00–0x32, and each course uses a different range (Akina
  0x00–0x13 and 0x2B, Myogi 0x01–0x1F, Irohazaka 0x01–0x2A, Akagi
  0x00–0x32).

### Scene table format

- One entry (12 bytes): +0 u16 **motion type** (a number in 0x08647204), +2
  u16 (always 0), +4 **argument address** (a list of image addresses and so
  on, at 0x087FC89C–), +8 u16 **drawing method** (a number in 0x087FF260),
  +0xA u16 (always 0). An entry with +4 = 0 is empty; choosing it gives
  scene 0. A table ends with an empty entry, but some tables also have empty
  entries in the middle (0x08645ED8, 0x08645FA4).

### Motion types

0x08647204. 12 types of [start function, per-frame function].

| Number | Argument list | Motion | Entries using it |
| --- | --- | --- | --- |
| 0 | [image A] | Just shows one image | 15 |
| 1 | [image, image, …, 0] | Moves to the next image every 4 frames (adds 0x4000 to 0x03005200). Returns to the first at 0 | 170 |
| 2 | [image A, image B] | Shows two images overlaid. 0x0800153C turns translucency off at the next V-blank (0x0802E148 clears 0xC0 of BLDCNT) | 106 |
| 3 | [image A, image B] | Shows two images and creates sprite 0x080AF348 (restores the translucency setting) | 4 |
| 4 | [image, image, …] | Only shows the image at the current position (0x03005200) of a type 1 list (does not advance) | Not used |
| 5 | [image A] | Moves the horizontal offset from 73 by −10 every frame (for the first 60 frames it goes back to 30 when below 25). Then it scrolls to 5 and cycles between 0 and 5 | 1 |
| 6 | [image A, image B, start x, speed, width] | Shows two images and moves the horizontal offset by "speed" every frame, wrapping back when it passes "start ± width" (keeps scrolling sideways; 0x0863A584). Sets +0x18 of the two car sprites to 1 and turns translucency off with 0x0800153C | 107 |
| 7 | Same as type 6 | Scrolls the same way as type 6 and sets up translucency (0x030066AC = 0x0802E080) | 4 |
| 8 | [image A] | Type 5 in the opposite direction (from 0 by +10) | Not used |
| 9 | Same as type 6 | Same as type 6 (the same functions) | 15 |
| 10 | [image A, image B, start x, speed, width] | Scrolls the two images at different speeds (image B at speed − 5; 0x03005208 = 1). Sets +0x18 of the two car sprites to 3 | 1 |
| 11 | [image, image, image, 0, sprite number] | Switches images like type 1, and also stores the sprite number at +0x10 (0xF41, 0xF43, 0xFD9 and others) at 0x03004AC0. The child 0x08552E1C of the car close-up sprite (0x08552CD8) shows it translucently at screen position (120, 40) (the blend strength changes with the car's x; see [The last corner segment](race-mechanics.md#the-last-corner-segment)) | 14 |

- The animation motions (+0x18 of the motion type header) also play sound
  effects 32, 33, 35 and 37 (0x08639E58, 0x08639F28).

### Drawing methods

0x087FF260. Five methods.

| Number | Function | Drawing | Entries using it |
| --- | --- | --- | --- |
| 0 | 0x080012C0 | Both images with the illustration tiles (0x080B1538), with the same offsets | 392 |
| 1 | 0x08001250 | The same tiles as 0, applying only the offsets of image B | Not used |
| 2 | 0x080011D0 | With the battle tiles (0x0802FB28); the vertical offset is 0 | 38 |
| 3 | 0x08001160 | With the battle tiles, applying only the offsets of image B | 6 |
| 4 | 0x080010D0 | With the illustration tiles; image B at half the offset (the distant scenery moves slowly) | 1 |

### List of scene tables

The animation table points to 57 scene tables (0x08644B28–0x08646328). Which
record types use them follows from the animation numbers in the record type
table 0x0863FFEC.

| Scene table | Animations (record types) | Scenes | Motion types | Drawing methods |
| --- | --- | --- | --- | --- |
| 0x08644B28–0x08644D98 (27) | 72–111 (the start and goal records of each course, 0x00–0x20) | 1 each | 0, 1, 2, 3, 5, 6, 9 | 0 |
| 0x08644DB0, 0x08644F48 | 54–61 (common records '-' '.' '1'–'6'; called by the result of a straight) | 33 | 6 (a scrolling road image, 90 × 10) | 0 |
| 0x086450E0 | 1, 8, 11, 13, 16, 17 ('U' '/' '0' '7' '8' 'e' and others) | 34 | 1 (switching among three 30 × 10 images of the road seen from the driver's seat) | 0 |
| 0x08645284 | 12, 14, 18, 28, 32, 113, 114, 119 ('%' 'A' 'C' 'E' and others) | 31 | 0, 1 | 0 |
| 0x08645404 | 9, 15, 19, 29, 33, 120, 121 ('&' 'B' 'D' 'F' and others) | 30 | 1 | 0 |
| 0x08645578, 0x086456EC | 26, 118 ('S'); 27, 125 ('T') | 30 | 0, 1 | 0 |
| 0x08645860 | 10, 20, 25, 115, 124 ('M' 'R' and others) | 51 | 2 (two 38 × 10 images overlaid) | 0 |
| 0x08645AD0 | 7, 21, 24, 117, 122 ('N' 'Q' and others) | 51 | 2 | 0, 4 |
| 0x08645D40, 0x08645E0C | 22, 30, 116 ('O' '''); 23, 31, 123 ('P' '(') | 16 | 6 (0x08645E0C also 0 and 10) | 0 |
| 0x08645ED8, 0x08645FA4 | 50 ('`' 't'); 51 ('a') | 16 (with empty entries in the middle: 7 and 8 in 0x08645ED8, 4 in 0x08645FA4; an empty entry gives scene 0) | 9 | 0 |
| 0x08646070–0x086461FC (8) | 38–43, 48, 49, 52, 53 ('V'–'[' '^' '_'; tire close-ups and others) | 3–4 | 1, 11 | 2 |
| 0x08646238–0x0864628C (4) | 34–37, 62, 63, 65–68 ('=' '>' '?' '@' 'b' 'c' and others) | 1–2 | 6 | 2 |
| 0x086462B0, 0x086462D4 | 46, 47 (the section change records '!' '#' '$' '"') | 2 | 7 | 3 |
| 0x086462F8, 0x08646310 | 2–6, 74 (the start on Akina); 85, 95, 105 (the start on the other courses) | 1 | 6 | 2 |
| 0x08646328 | 64 ('d') | 2 | 9 | 3 |

- Almost all images are 10-row images in the illustration store
  (0x081786B8–). Type 1 switches among sets of three. Image B of type 2 is a
  foreground image with many pixels of color 0 (transparent) (grass, guard
  rails and so on).
- **Only the tables with 16–51 scenes change with the scene number** (the
  others have 1–4 entries). The values in the course scene lists
  (0x08759F68[course]) become the scene numbers here. A number equal to "the
  number of scenes" hits the end entry (+4 = 0) and becomes scene 0. A larger
  number would read past the end of the table (into the next table).
  Confirmed (code).
- In type 1 tables (0x086450E0 and others), some scenes have 0 as their first
  image (scenes 1, 2, 3, 4, 6, 8, 12 and others; the argument list points
  into the middle of one array, at a place that is 0). These scenes show the
  empty image. Confirmed (code). Scene 8 of 'O' (0x08645DA0; its argument
  list 0x087FD8D8 is [0, 0, …], with an image address in place of the
  starting x) and scene 4 of 'P' (0x08645E3C) are also empty scenes.
- **On all four courses, neither the empty scenes nor the numbers that read
  past a table are actually used.** Confirmed (static analysis). The course
  records were followed in order, every byte of the scene lists was matched
  to the animation that uses it, and the results were checked against the
  scene tables (745 places). A number equal to "the number of scenes" (end
  entry → scene 0) occurs only once: on the two ')' straights before corner
  10 on Irohazaka, the straight scenes shown when the order of the cars
  changes ('1' '3') get scene number 33 (the straight tables have 33
  entries) → scene 0. This number is the byte at the position of '9' ('9'
  has animation 0 and does not use it; it holds the same value 0x21 as
  '7').

### How scene numbers are read

Status: Confirmed (static analysis).

- The position each record start handler reads, relative to the current
  position in the scene list (0x03005FBC), and how far it advances the
  position (records that do not read advance by 0):

| Records | Position read | Advance |
| --- | --- | --- |
| '7' '8', '9' ':' (animation 0), 'C'–'F', 'M' 'N', 'Q' 'R', '%' '&' '(' and 0x27, '!'–'$', 'A' 'B' | [position] | 1 |
| 'e', straight scenes ('-'–'6') | [position + 1] (peek only) | 0 |
| '?' '@', 'O' 'P', '`' 'a', 'S' 'T' 'U' | [position] | 2 |
| '=' '>', 'V'–'Y', 'Z' '[' | [position + 1] | 2 |
| '^' '_' | [position + 1] | 0 |
| 'b' 'c' | Not read (scene 0) | 2 |

- One corner advances 12 bytes: '7'/'8' 1, '9'/':' 1, the braking result
  ('?' '@' or '=' '>') 2, 'A'/'B' 1, the check 1, 'M'/'N' 1, segment 2 2,
  'Q'/'R' 1, segment 4 2. Every path advances by the same amount (even
  when a successful gutter run calls '^' and then '`' in a row (in this
  order because of how 0x086231DC pushes them), '^' does not advance, so
  the total is 2).
- The bytes read are 156 on Akina, 148 on Myogi, 154 on Akagi and 157 on
  Irohazaka; the rest of each list (160, 148, 156, 160 bytes long) is
  unused (byte 157 of Akina, 0x04, is not read either).
- What follows the five entries of 0x087FF260 (0x087FF274–) is a leftover
  from an older build (see [Free space](rom-map.md#free-space)).
