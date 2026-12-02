# Race Mechanics

How a battle (race) is calculated. Struct fields (runner struct, battle
struct; BS = battle struct) are in [data-structures.md](data-structures.md).
Status labels are explained in the [README](../README.md#status-labels).

## Units

| Quantity | Unit | Status |
| --- | --- | --- |
| Speed | 1024 = 1 km/h (the HUD stores speed >> 10 in the display values at 0x03004798– and shows it; capped at 999) | Confirmed |
| Position and gap | 0x10000 = half a car, 0x20000 = one car length. The battle messages and the win and loss check also treat 0x20000 as one car. 0x20000 equals the length of the BNR32 in the car dimension table (0x08644A3C; see [Display position and dimension tables](data-structures.md#display-position-and-dimension-tables)) | Confirmed (use) / Speculative (meaning as the length of a car) |
| Gap limit | 0xA0000 = 5 car lengths | Confirmed (value) / Speculative (meaning as a number of cars) |

## Race flow

Status: Confirmed.

- A battle processes the course records (see
  [Course records](data-structures.md#course-records)) in order from the
  first. Straights, corners with the checks around them, section messages
  and so on are each a record type.
- The flow of one corner (also confirmed in an emulator: matches a trace):
  1. Pre-braking driving technique (if one is chosen, the braking menu is not
     shown)
  2. Braking (braking section)
  3. Corner driving technique (choosing 「つかわない」 "don't use" shows the
     technique menu)
  4. Corner check
  5. The cars drive the four corner segments and go on to the next straight
- Spirit recovers once per corner.

## Ratings

Status: Confirmed.

`calc_composite_start` 0x086286EC / `calc_composite` 0x08628750 (Thumb).

```text
At the start:  S1 = (power + p60) / 2
While racing:  S1 = (tire + power + p60 + p5C) / 2   // acceleration
S2 = brake + tire + p5C                              // braking
S3 = tire  + p64  + p5C                              // cornering
```

- tire and brake are the current values (BS +0x10 / +0x14), so the ratings
  drop as they wear.
- The ratings are recalculated every time a command cost is applied
  (0x0862E9E4 → 0x08628750).
- Also confirmed in an emulator: with a stock AE86, S2 = 1250 + 1150 + 1200 =
  3600 and S3 = 1150 + 1080 + 1200 = 3430 match the values in RAM.

| What the game says | How it matches the calculation |
| --- | --- |
| "When the tires wear, acceleration, braking and cornering fail more easily" | Correct: tire enters S1, S2 and S3 |
| "When the brakes wear, braking is affected" | Correct: brake enters S2 |
| "When spirit drops, the success rate drops" | Correct (see [Success check](#success-check)) |

## Start

Status: Confirmed.

0x08628900 / 0x08628964 (Thumb). The RPM is runner struct +0x30 (also
confirmed in an emulator). Holding A raises the RPM, and the RPM at the
moment of GO decides the acceleration.

```text
band = 0        if rpm <= 600
band = i + 1    for the first i (0..4) where rpm < threshold[car][i]
band = 5        otherwise
grade = "432123"[band] - '0'
if band == 5: tire -= 100      // wheel spin from over-revving
if rpm == -1: S1 /= 16
grade 1 -> unchanged (best), 2 -> S1 * 3/4, 3 -> S1 / 2, 4 -> S1 / 8
```

Threshold table 0x0863E348 (u32 × 5 per car). The best band (grade 1) is
`threshold[1] <= rpm < threshold[2]`.

| Car | Thresholds | Best RPM |
| --- | --- | --- |
| AE86 | 4000, 6000, 6500, 7500, 8000 | 6000–6499 |
| S13 | 3500, 5500, 6000, 7000, 8000 | 5500–5999 |
| BNR32 | 4500, 6500, 7000, 7500, 8000 | 6500–6999 |
| EVOIII | 4000, 6000, 6500, 7000, 7500 | 6000–6499 |
| FD3S | 4500, 6500, 7000, 8000, 8500 | 6500–6999 |
| FC3S | 3000, 5000, 5500, 6500, 7500 | 5000–5499 |
| SILEIGHTY | 3500, 5500, 6000, 7000, 8000 | 5500–5999 |
| EG-6 | 3000, 5000, 5500, 6500, 9500 | 5000–5499 |

- On the start straight (records 0x02, 0x0B, 0x13, 0x1B; length 200), the
  section top speed stays at the initial value 0xF9C00, so there is no cap.
  The differences in acceleration (S1) and start RPM become the gap before
  the first corner as they are.

### Start sequence

Status: Confirmed.

Record types (see [Record types and handlers](data-structures.md#record-types-and-handlers)):

1. Type 0x00 and the like: the scene before the start (120 frames).
2. Type 0x01 and the like: lines up the two cars and waits until 0x0300464C
   becomes 1. The countdown and the RPM control happen here:
   - Countdown: **"5", "4", "3", "2", "1", "GO"**. Confirmed (static
     analysis; checked by rendering). Sprite 0x080AF16C, driven by the
     animation routine 0x08634CE8, sets its counter (+0x48) to 5 in state 0;
     from 60 frames later it shows sprite 0xFF0 + counter ("5" to "1" =
     0xFF5 to 0xFF1), decreases the counter by 1 and plays sound effect 4
     (0x080AF228, 0x080AF2F0). When the counter reaches 0 it shows 0xFF0
     ("GO"), plays sound effect 10 and sets 0x03004890 = 1 (0x080AF30C).
     Next it removes the sprite and sets 0x0300464C = 1. Each number lasts
     about 60 frames (grows for 15 frames → waits → disappears in 17
     frames); "GO" lasts 32 frames.
   - Animation 73 (84, 94 and 104 use the same routine) is not cut short:
     its per-frame routine 0x08634DC4 returns 1 (continue) while 0x0300464C
     is 0, and animation number 0x49 has no end of motion 0x03006918
     (0x0863948C sets it only for animations 7–0x21).
   - RPM: sprite 0x0853A948 reads the player's runner 0x03004650, plays the
     engine sound (the first one for the car) and changes its pitch every
     frame with the RPM (+0x30) (see
     [Engine sound](data-structures.md#engine-sound)).
3. Type 0x02 and the like (0x0862378C / 0x08623874): the rival's start type
   (0x0862F490) → both cars' acceleration (0x08628964) and the start check
   message (0x0862DEC0). Sets the start animation number 0x03006928.
4. Type 0x03 and the like (0x08623950): the start lines (0x0862DFC4; line 0
   or 1, depending on whether the rival is ahead).

### Rival start types

Status: Confirmed.

The first value of the AI table (see
[Tables by character ID](data-structures.md#tables-by-character-id)) selects
one function in the table at 0x086428F4 (0x0862F490). The RPM is runner
struct +0x30.

| Type | Routine | Content | Character IDs |
| --- | --- | --- | --- |
| 0 | 0x0862F350 | RPM = −1 (acceleration 1/16); the player starts at position 0xA0000 (5 cars ahead) | 0, 2, 10 |
| 1 | 0x0862F378 | RPM = threshold[2] − 5 (best band); the rival starts at position 0xA0000 (5 cars ahead) | 3, 7 |
| 2 | 0x0862F3BC | RPM = threshold[1–4] − 5, chosen at random (4 bands) | 1, 5 |
| 3 | 0x0862F40C | RPM = threshold[1–3] − 5, chosen at random (3 bands) | 4, 6, 8, 9, 11, 13 |
| 4 | 0x0862F45C | RPM = threshold[2] − 5 (always the best band) | 12, 14 |

- The positions are battle context +0x2C (player) and +0xB4 (rival).

### Special handling of character IDs 2, 10, 3 and 7

Status: Confirmed (static analysis). Not confirmed in an emulator.

**2 and 10: the player leaves first and the rival chases from behind**
(Nakazato in chapter 5, Sudo in chapters 19 and 20)

1. Battle start (0x08622C4C): sets both cars' lines (runner +0x14) to the
   left (player −51, rival −76). The difference, 25, is less than the sum of
   the car widths (102), so they are in the same lane. On top of that, start
   type 0 (0x0862F350) sets the player's position to 0xA0000 (5 cars
   ahead). → **Single file in the same lane, the player 5 cars ahead and the
   rival behind.** Confirmed. Normally the lines are −63 and +63 (side by
   side; if 0x03006100 is set, left and right are swapped. Only the Link
   battle setup sets it).
2. The type 0 scene is extended to 300 frames (0x08634C18), and the rival's
   line is shown during it (0x086236D0; **chosen by the course**: Akina =
   Nakazato's 0x08003E20, Irohazaka = Sudo's 0x08005A40; see
   [The rival's lines in battle](text-and-script.md#the-rivals-lines-in-battle)).
   When the scene ends, the records advance by one extra (0x08623164), so
   **type 1 (the countdown) is skipped**. The start of animations 72 (Akina)
   and 103 (Irohazaka) (0x08635858, 0x08636314) also places the two cars
   differently for IDs 2 and 10 (table below).
3. Type 2: the player's RPM is fixed at threshold[2] (0x0863E348 + car ×
   0x14 + 8) (0x0862378C). The player cannot control the RPM, and the
   acceleration is S1 × 3/4 (grade 2). The rival uses start type 0. Instead
   of the start check message, the 7 × 8 image 0x08009580 (the straight
   diagram; see [Common fields](data-structures.md#common-fields)) and an
   empty message 0x08009E58 are shown.
4. Type 3: the normal start lines are not shown (0x08623950).

**3 and 7: the rival leaves first and the player chases from behind**
(Nakazato in chapter 6, Keisuke in chapter 12; in both, the script says
"something fast is coming from behind" → the player is passed and gives
chase)

1. The battle start (0x08622C4C) advances the records by two, so **types 0
   and 1 (the scene before the start and the countdown) are skipped and the
   race starts at once**.
2. Type 2: the player's RPM is fixed at threshold[0] (0x0863E348 + car ×
   0x14). The acceleration is S1 × 3/4 (grade 2). The start animation number
   0x03006928 is set to 1. The rival uses start type 1. No start check
   message is shown.
3. Type 3: special start lines (0x0862DFC4; ID 3 = Nakazato's 0x08003EC0,
   ID 7 = Keisuke's 0x080050E0).

- The lines for IDs 2 and 10 are chosen by the course, so using ID 2 on a
  course other than Akina, or ID 10 on a course other than Irohazaka, shows
  no line (this does not happen in normal play; Sudo in chapter 20 gets ID 10
  only when the course is Irohazaka).
- **Animations of the scene before the start.** Confirmed. In the record
  handler table 0x0863FFEC, type 0x00 (Akina) = animation 72 (0x48), 0x09
  (Myogi) = 83, 0x11 (Akagi) = 93, 0x19 (Irohazaka) = 103. All four share the
  per-frame routine 0x08634C18 (normally 120 frames, 300 for IDs 2 and 10).
  The start routines differ by course (72: 0x08635858, 83: 0x08636024, 93:
  0x08635E5C, 103: 0x08636314), and only 72 (ID 2) and 103 (ID 10) branch on
  the ID.
- How the two cars are placed (0x086369EC(sprite, direction × 4, x, y,
  scale); direction × 4 is added to the low part of the sprite number = "car
  sprite = direction × 4 + frame"):

| Animation | Case | Player | Rival |
| --- | --- | --- | --- |
| 72 (Akina) | ID 2 | Direction 23, (136, 210), scale 1.0 | Direction 23, (40, 204), 0.75 |
| 72 | Others | Larger line: direction 25, (44, 211), 1.0 / smaller line: direction 23, (109, 207), 0.95 | |
| 103 (Irohazaka) | ID 10 | Direction 9, (176, 207), 0.75 | Direction 9, (77, 212), 1.0 |
| 103 | Others | Larger line: direction 7, (152, 218), 1.0 / smaller line: direction 9, (96, 212), 0.95 | |

  - Direction 32 = front view and 0 = rear view (see
    [Cars in the race](graphics.md#cars-in-the-race)), so direction 23 on
    Akina is seen diagonally from the front and direction 9 on Irohazaka
    diagonally from behind. Normally the two cars have almost the same scale
    (1.0, 0.95) = side by side. For IDs 2 and 10 one car has 0.75 = farther
    away: on Akina (seen from the front) the rival is farther = behind, on
    Irohazaka (seen from behind) the player is farther = ahead. Both match
    "the player ahead and the rival behind".
  - **Rendered images also show "the player ahead and the rival behind".**
    Confirmed (static analysis; rendering). Not confirmed in an emulator. The
    two cars were placed on the image of the scene before the start with the
    positions and scales of 0x086369EC (vertical offset 160, the value at
    the end of the scene; sprite positions taken as centers). On Akina
    (animation 72, ID 2, direction 23 = seen diagonally from the front), the
    player is large in front on the right (1.0) and the rival (R32) is small
    in the back on the left (0.75). Both cars face right, so the larger car
    on the right is ahead. On Irohazaka (animation 103, ID 10, direction 9 =
    seen diagonally from behind), the rival (EVO III) is large in front on
    the left (1.0) and the player is small in the back on the right (0.75).
    Both cars head into the back right, so the car in the back is ahead. In
    both cases the two cars hardly overlap.
- ID 0 (Iketani in chapter 0) also uses start type 0 so that the player
  leaves first, but the start sequence is normal (with the countdown).

## Straights

Status: Confirmed.

`sim_straight` 0x08628D28, `FUN_08628B24` (Thumb). Every frame, for both
cars:

```text
speed += S1 / 11
speed = max(speed, 0xA000)             // floor (40 km/h)
speed = min(speed, section top speed)  // BS+0x44
position += speed / 11
-> apply blocking and rubber banding
```

- Section top speed BS +0x44 = record +0xD (km/h) × 1024. Only set_top
  (0x08628AD8) writes it, called from four places in the start handlers of
  straights (')' '*' '+' ','; 0x08623BF2, 0x08623BFC, 0x08623DD2,
  0x08623DDC). Inside a corner it keeps the value of the straight before the
  corner.
- The straight routine returns the number of frames until one of the cars
  reaches the target distance. The parts that cap the two cars' speed at the
  section top speed are 0x08628DCA–0x08628E19 and 0x08628EFA–0x08628F49.
- 'h' (between two corners): adds +0xC km/h to both cars' speed and caps it at
  +0xD km/h (0x086232A8 writes BS +0x40).

## Blocking and rubber banding

Status: Confirmed.

Only two places have both blocking and rubber banding: 0x08628B24 (inside
sim_straight) and 0x08629018 (braking section; see
[Inside 0x08629018](#inside-0x08629018)) (Thumb). The position update inside a
corner, 0x08628C58, and the straight look-ahead, 0x08628E5C ('+' ','; from
0x08623ED4), have rubber banding (0xA0000) but no blocking.

- Inside a corner, the collision handling of the animation keeps the two cars
  from overlapping (see
  [Overlap of the two cars in a corner](#overlap-of-the-two-cars-in-a-corner)).
- On '+' ',' straights the block is applied once at the start of the straight
  and once at the end of the line selection (see
  [Straight scenes](data-structures.md#straight-scenes)).

```text
front = the car with the larger position (if equal, by line; if still equal,
        by 0x03005FC0: 0x086287C0)
// Block: a car cannot pass while it overlaps sideways
if (|line_front - line_rear| < width_front + width_rear (runner +0x08, 0x33 each)
    && pos_rear >= pos_front - 0x20000)
    pos_rear = pos_front - (length_front + length_rear (runner +0x0C, 0x10000 each)) - 8
// Rubber banding: a car is never left more than a fixed distance behind
if (|pos_front - pos_rear| > 0xA0000)
    pos_rear = pos_front - 0xA0000
```

- The gap is capped at 0xA0000 (5 car lengths).
- On the same line as the car in front, the car behind cannot get ahead. To
  pass, it must change line (D-pad).
- Reviews say that "you are never left far behind, and the battle is decided
  by tactics before the goal" and "you cannot win by a large margin". This
  code and how the result is decided explain both.

### Spirit recovery

0x08629C90 (Thumb). Once per corner.

```text
if (|pos_front - pos_rear| > 0x10000) {
    spirit_front += 1000;  spirit_rear += 3000;   // each up to its maximum
}
```

- The car behind recovers more spirit, which makes its commands more likely
  to succeed.

## Menu time limit

Status: Confirmed.

- The time limit of the line selection and command menus comes from record
  +0x0E (seconds). Reads (each does `time remaining 0x030045B8 = +0x0E ×
  3000 + 1`): 0x08624250 ('/' '0'), 0x08624720 ('e'), 0x08624A88 ('7' '8'),
  0x086257A2 ('9' ':'; the current corner record 0x03005FB4), 0x08625A26 (';'
  '<'), 0x0862664C, 0x0862694C, 0x08626CB6 ('G'–'L'; +0x0E of the check
  record 0x03005F44 = 'C'–'F'; 4 in the course records).
- Counting (0x08098D00; called from the per-frame battle routines 0x080A3F20,
  0x080A41D0, 0x080A425C and the map screen 0x0844E388): while
  0x030045C0 > 0, it subtracts 50 every frame. When the value goes below 0
  it is set to 0 and 0x030045C0 = −1 (time out). **3000 = 60 frames = 1
  second.** If counting starts at 0, 0x3A98 (5 seconds) is set.
- Display (0x08098C68; called from 0x08000CC4 and 0x08000D2C): ÷ 3000, ÷ 300
  and ÷ 30 give the three digits "seconds, 1/10 s, 1/100 s", stored at
  0x030045BC–0x030045BE and drawn on the BG (0x0600F818–).

## Line selection

Status: Confirmed.

Records '7' (before a left corner) and '8' (before a right corner). Handlers:
start 0x08624958, per frame 0x086249C4 (record format in
['7' (0x37) and '8' (0x38): line selection](data-structures.md#7-0x37-and-8-0x38-line-selection)).

1. Start: reads and advances one scene number.
2. For 100 frames only the message at record +0x08 is shown (「○コーナー前 走行ラインは!?」 "Before the ○ corner: your line?!"; the time stays full).
   At frame 100, 「十字ボタン左右で走行ラインを選択!!」 "Choose your line with
   left and right on the D-pad!!" (0x0800A2B8) appears and the count starts
   (0x08624A46–).
3. Until the time runs out: the player moves runner struct +0x14 by −4 or +4
   every frame while left or right is held (bits 5 and 4 of 0x030044AC). The
   car cannot move toward the rival so that the lateral difference becomes
   less than 0x67 while the longitudinal difference is within one car
   (0x1FFFF). The value is kept within ±0x7F. The rival uses 0x08631770
   (line selection table 3 of the AI table, +0x0C; chooses a "motion" by the
   gap and the time remaining; motion table 0x0875A120 = [start, per frame]
   × 14).
4. When the time runs out, +0x14 of both runner structs is copied to battle
   struct +0x2C (line) and the record ends (0x08624C7C–). **There is no
   confirm button; the selection always lasts the full time limit.**

- **The selection never ends before the time limit** (in single-player
  games, the chosen line is always copied to the line). Confirmed. Animation
  0x10 of '7' '8' (line selection) and 'e' (MAP display) never ends (its
  per-frame routine 0x08632440 calls 0x08632200 and always returns 1; the
  animation start 0x0863948C excludes 0x10 from the animations that have an
  end position, so 0x03006918 = 0). Whether the next record follows is
  decided only by the per-frame handler of the record (see
  [Conditions for moving to the next record](#conditions-for-moving-to-the-next-record)).
  The per-frame handler of '7' '8' (0x086249C4) returns 0 only in state 3
  after the time-out, when it copies both lines to the cars (a wait at
  0x0863D9D4 is inserted in Link battles).
- List of line selections (corner number and direction: the ○ in the
  message, the diagram, seconds; * = preceded by 'e' (MAP display)):

| Course | Line selections |
| --- | --- |
| Akina | 1 left: 1, left, 3* / 2 right: right, right, 3* / 3 right: right, consecutive right hairpins, 3* / 4 right: five hairpins, consecutive right hairpins, 3* / 5 left: left, consecutive left hairpins, 1 / 6 right: right, consecutive right hairpins, 1 / 7 left: left, consecutive left hairpins, 1 / 8 right: right, right, 3* / 9 left: left, left with more turns, 3* / 10 right: right, right, 3 / 11 left: on the bridge, left with more turns, 3* / 12 right: last, right with more turns, 3* |
| Myogi | 1 right: 1, right 90-degree, 3* / 2 left: left, left 90-degree, 1 / 3 left: S-bend, left-to-right S-bend, 1 / 5 left: left, left 90-degree, 3* / 6 left: left, left 90-degree, 1 / 7 right: right, right with more turns, 1 / 10 right: S-bend, right-to-left S-bend, 3* / 12 left: last, left, 3* |
| Akagi | 1 left: 1, left, 3* / 2 right: S-bend, right-to-left S-bend, 1 / 4 left: left, left hairpin, 3* / 5 left: left, left, 3* / 6 right: right, right hairpin, 1 / 7 left: S-bend, left-to-right S-bend, 3* / 9 left: left, left with more turns, 1 / 10 right: right, right hairpin, 3* / 11 left: left, left hairpin, 1 / 12 right: last, right hairpin, 3 |
| Irohazaka | 1 left: 1, left, 3* / 2, 3, 5, 7, 9 right: right, consecutive right hairpins, 3* / 4, 6 left: left, consecutive left hairpins, 3 / 8 left: left, left hairpin, 3 / 10 left: left, left 90-degree, 3 / 11 right: gentle S-bend, gentle S-bend, 1 |

- The corners without a line selection (Myogi 4, 8, 9, 11; Akagi 3, 8;
  Irohazaka 12) all follow the previous corner without a straight (the same
  as the "corners where the reverse drift can appear" in
  [Differences between courses](#differences-between-courses)).

## Commands

### Command numbers and names

Status: Confirmed.

The names were checked with the name maps (13 × 2, 0x08008F98 + command ×
0x38) pointed to by the first pointer of each command in cost table
0x0863F6EC. The English names are listed in the
[glossary](glossary.md#commands).

| Number | Name | Kind | Used by |
| --- | --- | --- | --- |
| 0 | ドラテクは使わない (don't use a driving technique) | – | Both |
| 1 | アクセルオフ (throttle off) | Braking | Both |
| 2 | 軽くブレーキング (light braking) | Braking | Both |
| 3 | 早めにブレーキング (early braking) | Braking | Both |
| 4 | 突っ込んでブレーキング (late braking) | Braking | Both |
| 5 | 相手より遅らせる (brake later than the rival) | Braking | Both |
| 6, 7 | ふつうにブレーキング (normal braking; 6 tight corners, 7 gentle corners) | Braking | Both |
| 8 | ラインクロス攻撃 (line-cross attack) | Pre-braking driving technique | The player must learn it |
| 9 | フェイントモーション (feint motion) | Pre-braking driving technique | Same |
| 10 | 左足ブレーキ (left-foot braking) | Pre-braking driving technique | Same |
| 11 | インベタで曲がる (hug the inside) | Technique | Both |
| 12 | インを抜けてアウトへ (in to out) | Technique | Both |
| 13 | インのラインをしめる (close the inside line) | Corner | Rival only |
| 14 | 外からかぶせる (cover from the outside) | Corner | Unused (chosen by no table) |
| 15 | インに入るのを遅らせる (late turn-in) | Technique | Both |
| 16 | サイドブレーキドリフト (handbrake drift) | Corner driving technique | The player must learn it |
| 17 | シフトロックドリフト (shift-lock drift) | – | Unused (only a name, with empty values. Probably a drift that was started and then removed; Speculative) |
| 18 | ブレーキングドリフト (braking drift) | Corner driving technique | Same as 16 |
| 19 | ゼロカウンタードリフト (zero-countersteer drift) | Corner driving technique | Same |
| 20 | 慣性ドリフト (inertia drift) | Corner driving technique | Same |
| 21 | タックイン (tuck-in) | Corner driving technique (FF; the FF version of 19) | Learned only with the EG-6 |
| 22 | 逆ドリフト (reverse drift) | Corner driving technique | The player must learn it |
| 23 | Fドリ (F-drift) | Corner driving technique (FF; the FF version of 18) | Learned only with the EG-6 |
| 24 | つかわない (don't use) | Gutter menu | Both |
| 25 | 突っ込み重視ミゾ落とし (gutter run, entry focus) | Gutter | The player must learn it |
| 26 | 立ち上り重視ミゾ落とし (gutter run, exit focus) | Gutter | Same |
| 27–29, 31 | (name pointer is 0) | Used after the corner check (0x1B, 0x1C, 0x1D, 0x1F) | – |
| 30 | (same name as 8) | – | – |

- The names of 21, 23 and 22 were also checked in the narration when they are
  learned: 「『タックイン』を覚えた」 "Learned 'Tuck-in'" (0x08518D44),
  「『Fドリ』を覚えた」 (0x08519208) and 「『逆ドリフト』を覚えた」 (0x0848C68C,
  0x08513E28). 21 and 23 have the same effect values as 19 and 18.
- The player learns 12 commands: 8, 9, 10, 16, 18, 19, 20, 21, 22, 23, 25 and
  26. 13, 14 and 17 never appear in the player's menus and are never
  learned.
- The rival's command names are never shown in normal play (the only code
  that shows them is in the unused record 'i').

### Command effects

Status: Confirmed.

All entries of cost table 0x0863F6EC (24 bytes × 32) and segment table
0x0863F9EC (0x30 bytes × 32). Used by: 0x0862E9E4 apply_cmd_cost,
0x08624D60 and 0x08624E10 (braking section), 0x0862624C resolve_corner,
0x0862631C (corner check), 0x08629238 (copies the segment table) and
0x086275C8 (after the check).

| Number | Name | a (km/h) | b: added speed limit (km/h) | Tire | Brake | Spirit | Line (end of segments 1–4) | Acceleration start |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | Don't use a driving technique | 0 | 0 | 0 | 0 | 0 | −127, −127, 127, 127 | No acceleration |
| 1 | Throttle off | −4 | 0 | 0 | 0 | −200 | (not used) | (unchanged) |
| 2 | Light braking | −8 | 0 | −10 | −20 | −200 | Same | Same |
| 3 | Early braking | −14 | 0 | −20 | −40 | −200 | Same | Same |
| 4 | Late braking | −4 | 0 | −40 | −80 | −1250 | Same | Same |
| 5 | Brake later than the rival | −2 (see [Braking sections](#braking-sections)) | +2 | −50 | −80 | −1500 | Same | Same |
| 6 | Normal braking (tight) | −8 | 0 | −30 | −60 | −200 | Same | Same |
| 7 | Normal braking (gentle) | −14 | 0 | −20 | −30 | −200 | Same | Same |
| 8 | Line-cross attack | −3 | +2 (no effect; see the note below) | −40 | −80 | −2000 | Same | Same |
| 9 | Feint motion | −3 | +3 (no effect) | −60 | −20 | −3000 | Same | Same |
| 10 | Left-foot braking | −3 | +2 | −10 | −30 | −2000 | Same | Same |
| 11 | Hug the inside | 0 | −4 | −10 | 0 | −200 | −127, −127, −64, −64 | 57% |
| 12 | In to out | 0 | 0 | −10 | 0 | −200 | −127, −127, 127, 116 | 65% |
| 13 | Close the inside line | 0 | 0 | 0 | 0 | −200 | Same as 11 | 57% |
| 14 | Cover from the outside | 0 | 0 | 0 | 0 | −200 | 64, −127, 104, 104 | No acceleration |
| 15 | Late turn-in | 0 | +2 | −10 | 0 | −200 | Same as 14 | No acceleration |
| 16 | Handbrake drift | 0 | +7 | −20 | 0 | −1500 | −127, −127, 64, 64 | 65% |
| 17 | Shift-lock drift | 0 | 0 | 0 | 0 | 0 | 0, 0, 0, 0 | No acceleration |
| 18 | Braking drift | 0 | +6 | −20 | 0 | −1750 | −127, −127, 127, 108 | 57% |
| 19 | Zero-countersteer drift | 0 | +4 | −15 | 0 | −2000 | −127, −127, 127, 116 | 53% |
| 20 | Inertia drift | 0 | +2 | −10 | 0 | −2500 | −127, −127, 127, 124 | 49% |
| 21 | Tuck-in | Same as 19 | | | | | | |
| 22 | Reverse drift | 0 | +7 | −30 | 0 | −2500 | −127, −127, 64, 64 | 77% |
| 23 | F-drift | Same as 18 | | | | | | |
| 24 | Don't use | 0 | 0 | 0 | 0 | 0 | Same as 0 | No acceleration |
| 25 | Gutter run (entry focus) | 0 | +4 | −10 | 0 | −4000 | −127, −127, −96, −96 | 30% |
| 26 | Gutter run (exit focus) | 0 | 0 | −5 | 0 | −5000 | −127, −127, −96, −32 | 22% |
| 27 | (0x1B: overspeed large; results 4, −3, −7) | −50 | 0 | −100 | −100 | 0 | −127, 127, 127, 127 | 78% |
| 28 | (0x1C: overspeed small; 2, −5) | −15 | 0 | −30 | 0 | 0 | Same as 27 (not used) | 42.9% |
| 29 | (0x1D: overspeed medium; 3, −6) | −30 | 0 | −60 | 0 | 0 | Same (not used) | 50.7% |
| 30 | (line-cross attack in gentle corners) | Same as 8 (the name map is also the same, 0x08009158) | | | | | | |
| 31 | (0x1F: gutter run failure; −2, −4) | −40 | 0 | −40 | 0 | −2500 | Same as 27 | 78% |

- Only 27, 28, 29 and 31 have a name map pointer of 0.
- a: for 1–10, the braking amount in the braking section (the speed drops by
  this much; 1 and 2 were also confirmed in an emulator). For 27–31 it is
  added to the speed directly after the check (0x086275C8). For 11–26 it is
  always 0 (the slowdown in resolve_corner never happens).
- Spirit: the amount consumed, which is also C (= −spirit) in the success
  check (0x0862EB34). For 0, 17 and 24 it is 0, so C = 0; the division
  (0x0863D73C) returns 0 at its division-by-zero branch (0x0863D800), so the
  check always succeeds (none of them has an effect).
- Line: values 3, 5, 7 and 9 of the segment table (the target line at the
  segment ends 0x7D000, 0xD9000, 0x156000 and 0x237000; values for a left
  corner, sign flipped for a right corner). Values 0 and 1 are the start (0,
  the current line), value 10 (+0x28) is the acceleration amount and value 11
  is always 0.
  - 0x08629238, which copies the segment table, adds "(speed − speed limit)
    km/h × 10" (capped at ±240) to the targets of segments 1–4 and then
    keeps them within ±127 (the faster than the speed limit, the farther out;
    the slower, the farther in). Then 0x08629494 and 0x08629690 move the line
    toward the target by (speed ÷ 11) ÷ 0xC00 every frame. For 27 and 31,
    the routine after the check (0x086275C8) copies the table as it is
    (without the addition).
  - The segment tables of 1–10 are never used, because they are overwritten
    by the command chosen at the corner (0x0862631C takes it from runner
    +0x6C).
- Acceleration start: the percentage of the corner (0x237000) at which the
  car starts accelerating. The start of the braking section (0x08628AF8) sets
  BS +0x80 = 0x237000 and apply_cmd_cost subtracts +0x28 of the segment
  table (0 for 1–10, so no change). For 27–29 and 31, the routine after the
  check stores the value of +0x28 in BS +0x80 directly (the same percentages
  as in [After the corner check](#after-the-corner-check)).
- **How b works**: for braking commands, 0x08624D60 adds it to the speed
  limit (and removes it on failure). For 8, 9 and 30, however, 0x08624E10
  then recalculates the speed limit with the new line (0x08628A28;
  0x08625254, 0x08625294), so b is lost. Only the +2 of 5 and 10 has an
  effect, added on top of the b of the corner command.

### How the menus are built

Status: Confirmed.

| Menu | Routine | Choices |
| --- | --- | --- |
| Pre-braking driving technique | 0x0862EC44 | 0, 8, 9, 10. 8 (line-cross attack) only when one car length or more behind (BS +0x39 < −1) |
| Braking | 0x0862EB98 (table 0x08759E38–0x08759E88) | [1, 2, 7] for gentle corners (type 0), [3, 6, 4] otherwise. When behind, the last is 5 (default lists 0x08759E78 = [1, 2, 7], 0x08759E88 = [1, 2, 5]) |
| Corner driving technique | 0x0862EEC0 | 0, 16, 18–23. Depends on the previous command (0x03005F34; 9 → zero-countersteer drift and so on, 1 → inertia drift) and on whether the previous corner was taken with a drift (0x03006058; → reverse drift) (see [All menus](#all-menus)) |
| Technique | 0x0862EE90 (table 0x08759E98) | [12, 11, 15] |
| Gutter | 0x0862EE00 | 24, 25, 26. Only at corners with a gutter (also confirmed in an emulator) |

- The menu choices (an array of command numbers) are built at 0x03004CD0.
  When shown, two of them are swapped at random (0x0862E76C; the contents are
  the same, only the order changes).
- Each menu includes only the driving techniques that have been learned; if
  the only choice is "don't use", the menu is not shown (0x030068D4 = 0).
- A driving technique is offered if bit n = command n of the learned flags
  0x0300679C is set. Script opcode 22 teaches it (`|= 1 << n`).
- The 「ドラテク」 "Driving techniques" screen in the garage (screen mode 17;
  0x0809CBA8– builds the per-bit display routines 0x0809CEC4–0x0809D0E8)
  shows the bits of the learned flags in the order 8, 9, 10, 16, 18, 19, 20,
  21, 22, 25, 23, 26. It only lists the names; there are no descriptions.

#### Differences between courses

Status: Confirmed.

- The menu builders read neither the course number (0x030047B8) nor the row
  of the rival AI (0x030068D8). All differences between courses come from
  the course records (corner type +0x0F, gutter +0x01, check records
  'C'–'F').
- Apart from the gutter runs, **only the reverse drift (22)** is limited by
  the course. It appears only if the check record of the previous corner is
  'E' or 'F' (a switchback into a corner in the opposite direction without a
  straight; see
  [Record types and handlers](data-structures.md#record-types-and-handlers)).
- The mark 0x03006058 "the previous corner was taken with a drift":
  - Set by the start handler 0x08627414 of common record 'U' (list 46), which
    the last segment of an 'E' or 'F' corner (0x08627F44) calls, if the
    player's command (BS +0x54 = 0x03006168) is 16, 18, 19 or 20
    (0x08627440–0x08627452). 'S' 'T' (0x08627280), 'Z'–']' (0x08626FE0) and
    the battle start (0x08622C4C) clear it. These are the only four writes.
  - BS +0x54 is cleared after the check (0x086275C8) on too slow (1),
    overspeed large (4, −3, −7) and gutter run failure (−2, −4). → The mark
    is set when a drift was chosen and the check was "success" or
    "overspeed small/medium". Even if the command failed for lack of spirit,
    the command number remains, so the mark is set.
  - 21, 23 (FF) and 22 itself do not set it. → The reverse drift never
    appears twice in a row.
- The rival uses neither the mark nor the menus; it chooses by its AI table.
  In the rival tables too, 22 appears only at Myogi 9 and 11, Akagi 8 and
  Irohazaka 12 (within the "corners where the reverse drift can appear"
  below). 25 and 26 appear only at gutter corners (Akina 4–7, 10;
  Irohazaka 9, 10), and 21 and 23 only for Shingo (ID 6).

| Course | 'E' and 'F' corners | Corners where the reverse drift can appear |
| --- | --- | --- |
| Akina | None | None |
| Myogi | 3 (E), 7 (F), 8 (E), 10 (F) | 4, 8, 9, 11 |
| Akagi | 2 (F), 7 (E) | 3, 8 |
| Irohazaka | 11 (F), 12 (E; the last corner, with nothing after it) | 12 |

#### All menus

Status: Confirmed.

The player's menus.

**Pre-braking driving technique** (start of record '9' ':' 0x086255B0 →
0x0862EC44)

| Case | Choices |
| --- | --- |
| Normal, corner types 1–3 | 0; 9 feint motion (one car length or more apart [BS +0x39 < −1 or > 1] and the line in the slow half of the speed limit [BS +0x34 ≤ 0x7E]); 8 line-cross attack (one car length or more behind [BS +0x39 < −1]) |
| Normal, type 0 | 0; 10 left-foot braking; 8 line-cross attack (one car length or more behind) |
| Mark 0x03006058 set and 22 learned (before a reverse drift) | No 0 and no 8, 9 or 10; only braking: [1, 2, 5] (BS +0x39 < 1 and 0x03005F30 = 0), otherwise [1, 2, 7] (tables 0x08759E88, 0x08759E78). Regardless of the corner type. The drive type is not checked either (bug 7 in [known-bugs.md](known-bugs.md)) |

- Choosing anything other than 0 skips the braking menu (records ';' '<')
  and enters the braking section with that command (state 3, 0x08625830–).
  If 0 is chosen or no menu is shown, ';' (left) or '<' (right) is called.
- BS +0x34 is "line + 0x7F (flipped for a right corner)", written by
  0x08628A28 at the start of the corner; it is the same as `line` in the speed
  limit formula (0 = slow side, 255 = fast side).
- 0x03005F30 is the copy of 0x030060E8 made where segment 4 of an 'E' or 'F'
  corner has been calculated in advance (end of 0x08627F44 → 0x086298D0) =
  **whether the two cars were side by side at the exit of the first corner of
  the S-bend** (for 0x030060E8, see
  [Overlap of the two cars in a corner](#overlap-of-the-two-cars-in-a-corner)).
  Only this menu reads it (0x0862ECA6). → 5 (brake later than the rival)
  appears when the player was behind and not side by side at the exit, that
  is, roughly one car length or more behind, which is almost the same
  condition as "one car length or more behind" in the usual braking menu.
  Confirmed (behavior) / Speculative (intent). However, when the two cars
  face diagonal directions, they can be "not side by side" even with a gap
  of less than half a car (BS +0x39 = 0, including being slightly ahead)
  (see [Overlap of the two cars in a corner](#overlap-of-the-two-cars-in-a-corner);
  for example, with both cars at 45 degrees, they are "not side by side"
  from a gap of about 0.42 cars). Confirmed (formula). It is not cleared at the
  battle start, but it is only read after 0x086298D0 has run in the same
  corner (the mark 0x03006058 is set by 'U'), so the value is always fresh.

**Braking** (records ';' '<' → 0x0862EB98)

| Corner type | Choices (when one car length or more behind) |
| --- | --- |
| 1–3 | [3, 6, 4] ([3, 6, 5]) |
| 0 | [1, 2, 7] ([1, 2, 5]) |

- At the start of the braking section (0x08624E10), type 0 replaces 6 → 7 and
  8 → 30, and types 1–3 replace 7 → 6 and 30 → 8. **30 is the line-cross
  attack in gentle corners** (its name map and its cost and segment table
  values are the same as 8). The previous command 0x03005F34 holds the value
  after this replacement (written at 0x08624F10–0x08624F16).

**Gutter** (per-frame handler of the check records 'C'–'F', 0x08626510 →
records 'G' 'H' → 0x0862EE00)

- Conditions: record +0x01 = 1 (a corner with a gutter), the previous
  command is not feint motion (9), and 25 or 26 has been learned. Unless all
  three hold, the gutter menu is skipped and the corner driving technique
  menu follows.
- Choices [24, 25, 26]. Choosing 24 "don't use" goes on to the corner
  driving technique menu ('I' 'J') (0x0862684A–).
- Corners with a gutter: Akina 4, 5, 6, 7, 10 and Irohazaka 9, 10. None on
  Myogi or Akagi.

**Corner driving technique** (records 'I' 'J' → 0x0862EEC0)

| Case | FR, 4WD | FF (EG-6) |
| --- | --- | --- |
| Previous command was feint motion (9) | 19, 18 | 21, 23 |
| Mark 0x03006058 set (except after 9) | 22 only (if not learned, no menu is shown) | The mark is ignored (same as the normal rows below) |
| Types 2, 3 | 18, 16 | 23, 16 |
| Type 1 | 19, 18 | 21, 23 |
| Type 0, previous command throttle off (1) | 20, 19 | 20, 21 |
| Type 0, otherwise | 18, 19 | 21, 23 |

- 0 (don't use a driving technique) is added at the front. If 0 is chosen or
  no menu is shown, the technique menu follows ('K' 'L' → 0x0862EE90,
  [12, 11, 15]) (0x08626A20–, 0x08626B3E–).
- If the mark is set and 22 has not been learned, no corner driving technique
  is offered unless 9 was chosen (after entering a switchback with a drift,
  the normal drifts cannot be used at the next corner). Whether this is
  intended cannot be inferred.

#### Where each technique appears

Status: Confirmed.

For the player with an FR car. Corner types: Akina [0: 1, 2, 8, 10; 1: 9,
11, 12; 3: 3–7], Myogi [0: 12; 1: 1–8, 10, 11; 2: 9], Akagi [0: 1, 5; 1: 2,
7, 8, 9; 2: 3, 4, 6, 10, 11, 12], Irohazaka [0: 1, 11, 12; 1: 10; 2: 8; 3:
2–7, 9].

| Driving technique | Akina | Myogi | Akagi | Irohazaka |
| --- | --- | --- | --- | --- |
| 8 line-cross attack (30) | All (when behind) | All | All | All |
| 9 feint motion | 3–7, 9, 11, 12 | 1–11 | 2–4, 6–12 | 2–10 |
| 10 left-foot braking, 20 inertia drift | 1, 2, 8, 10 | 12 | 1, 5 | 1, 11, 12 |
| 16 handbrake drift | 3–7 | 9 | 3, 4, 6, 10, 11, 12 | 2–9 |
| 18 braking drift, 19 zero-countersteer | All (19 in types 2 and 3 only after 9) | All | All | All |
| 22 reverse drift | None | 4, 8, 9, 11 | 3, 8 | 12 |
| 25, 26 gutter runs | 4–7, 10 | None | None | 9, 10 |

- Where 22 can appear and the mark is set: if 22 has been learned, neither 8,
  9, 10 nor 16, 18, 19, 20 appear; braking is [1, 2, 5] / [1, 2, 7] and the
  corner menu has only 22. If 22 has not been learned, no corner driving
  technique appears except when 9 was chosen (→ 19, 18).
- At corners with a gutter, the gutter menu comes first if a gutter run has
  been learned (24 leads to the normal driving techniques).

#### FF branches (drive type 2)

Status: Confirmed.

- The corner driving techniques offered are 21 and 23, plus 16 (medium and
  tight corners) and 20 (gentle corners after throttle off). After feint
  motion (9) only 21 and 23. The FR versions 18 and 19 and 22 (the mark row)
  are never offered. The eight branches (0x0862F106, 0x0862F12A, 0x0862F16C,
  0x0862F1C2, 0x0862F1E6, 0x0862F246, 0x0862F276, 0x0862F29A) check the
  learned flags with `lsrs #21` and `lsrs #23`.
- 21 and 23 are learned (0x0850ED34, 0x0850EDB8) only when the script finds
  `[0x03004A20] == 7` (EG-6) (Shingo's scenes; conditions at 0x0850ED28 and
  0x0850EDAC), so even if the FR versions are learned with an EG-6, drifts
  hardly ever appear.
- **The FF cars' lack of the reverse drift is considered intended (by
  design).** Speculative, with strong evidence.
  - Script (Confirmed): there are two scenes where the reverse drift is taught
    (Mako & Sayuki). In both, right before it is learned, if
    `[0x03004A20] == 7` (EG-6), the explanation, the learning (opcode 22) and
    the "was taught" mark 0x03004860 are all skipped (0x0848AFEC →
    0x0848B150, 0x0850DF78 → 0x0850E14C). The second scene is also skipped
    if 0x03004860 is set (0x0850DF9C). The conversation still flows after
    the skip. → The EG-6 in the story never learns the reverse drift.
  - The explanation (Confirmed): the reverse drift is described as "a
    technique where you enter the first corner of an S-bend in a drift and
    then flick the sliding rear the other way; an application of the feint
    motion" (0x0848C1C8–0x0848C3B0). This matches the code exactly (a drift
    in an 'E' or 'F' corner → 22 at the next corner). It is written as an FR
    technique of sliding the rear wheels (Speculative).
  - Rival AI tables (Confirmed): the only FF rival is Shingo (ID 6), and his
    table has no 22 (instead 21, 23, 16 and 20).
  - Code (Speculative): the FF branch is written separately from the FR
    branch and only lacks the mark row. It is natural to read this as an
    intentional omission.
  - However, the mark and the pre-braking menu do not check the drive type
    (bug 7 in [known-bugs.md](known-bugs.md)).

#### Where the learned flags come from

Status: Confirmed.

- In the story, they are loaded from save slot +0x22C and added to by script
  opcode 22.
- They are 0 right after power-on. The boot routine (0x08000280) clears IWRAM
  0x03002080–0x03007EEF with 0x0802604C (the soft reset A + B + SELECT +
  START at 0x08000420– returns to the same place).
- **The driving techniques of the normal cars in Free Battle are those of the
  data loaded last (a story save that was continued, or a saved car in Free
  Battle)** (treated as by design; not confirmed in an emulator).
  - On entering the Free Battle car selection (screen mode 19, 0x0854D40C),
    the current 0x0300679C is saved to 0x03004A54 (0x0854D410–0x0854D41C).
  - Choosing a saved car (car number 0x03004A2C = 8–10) loads that save, which
    also overwrites 0x0300679C (0x0854D78C → load 0x0801B940).
  - Choosing a normal car (0–7): the battle setup (0x080A4CEC → 0x080A4C88;
    in screen modes 24 and 25) sets the player level 0x03004600 to 0 (max
    spirit 10000) and restores 0x0300679C from 0x03004A54
    (0x080A4CAC–0x080A4CB8). No other code sets the learned flags for a
    normal car.
  - Probably meant to avoid spoilers (Speculative). If the normal cars had
    every driving technique, the names of techniques not yet learned in the
    story would show up in Free Battle.
- In screen mode 25 (Link battle), all driving techniques are learned
  (0x080A4228 sets 0x0300679C = 0xFFFFFFFF).

### Success check

Status: Confirmed.

0x0862EB34 (Thumb). Called right after the player chooses a command.

```text
C = -cost_table[cmd].spirit
success = (rng_next() mod C) <= min(current spirit BS+0x18, C)
```

- **If spirit ≥ C, the command always succeeds.** Otherwise the success rate
  is about (spirit + 1) / C.
- The result goes to runner struct +0x00 and BS +0x20.
- Random number rng_next (0x0862D920):
  `seed = (1978 * seed + 1121) mod 65535` (seed at 0x03004E98); returns
  `seed & 0xFFFF` (also confirmed in an emulator).

### Cost table and how it is applied

Status: Confirmed.

- Cost table 0x0863F6EC: 24-byte entries [pointer to the name map, a, b,
  tire change, brake change, spirit change].
- Segment table 0x0863F9EC + command × 0x30: the line for each segment and
  the value at +0x28. Copied to BS +0x58– after the check (0x08629238).
- `apply_cmd_cost` 0x0862E9E4, `resolve_corner` 0x0862624C:

```text
tire   += cost_table[cmd].tire     // kept within 0..max
brake  += cost_table[cmd].brake
spirit += cost_table[cmd].spirit   // consumed whether the command succeeds or not
recalculate the ratings
speed limit (BS+0x48, +0x4C, +0x50) += cost_table[cmd].b * 1024
                                   // added speed limit from the technique
speed -= S3 * cost_table[cmd].a * (-1024) / 1000   // resolve_corner only
if (failed) restore the speed limit
```

- The slowdown in resolve_corner never actually happens, because a is 0 for
  every corner command (11–26). The slowdown of the braking commands (1–10)
  is done in the braking section, and S3 is not applied (also confirmed in an
  emulator: throttle off with an AE86 (S3 = 3430) lowered the speed by
  exactly 4 × 1024, and light braking by the rival (S3 = 2860) by 8 × 1024).

## Braking sections

Status: Confirmed.

0x08624E10 → 0x08624D60 (braking amount) → 0x08629018 (Thumb). Also
confirmed in an emulator: the numeric example below matches the values in RAM.

```text
// 0x08624D60 (each car)
a = apply_cmd_cost(cmd)      // a from the cost table (0 or less);
                             // consumes tire, brake and spirit
amount = -a * 1024
C = max(1, cost_table[cmd].spirit)   // the change is negative, so C is always 1
amount = max(amount / 3, amount * min(C, spirit after the cost) / C)
                             // -> all of it if spirit is 1 or more, 1/3 if 0
// 0x08624E10
factor = min(1024, 512*tire/tire_max + 512*brake/brake_max
                   + 1024*spirit/spirit_max)
amount = min(amount, amount * factor / 1024)
                             // cmd 5: min with (rival's amount - own amount) * factor
// 0x08629018
time t for each car = amount / max(1, S2) + (leader's position - own position) / max(1, speed)
                             // integer division
advance the car with the shorter time by (time difference * own speed)
speed -= amount
-> then apply blocking and rubber banding
```

- **Braking amount and spirit**: the formula at 0x08624D60 looks as if it
  scales the braking amount between 1/3 and all of it by the remaining
  spirit, but it uses C (a field that the success check uses with its sign
  flipped) as it is, so C is always 1 and there are only two outcomes: all
  of it if the spirit after the cost is 1 or more, 1/3 if it is 0. Treated as
  a balance design (by design).
- **Braking amount of 5 (brake later than the rival)**: own 2 km/h. If the
  rival did not choose 5, min(2, (rival's amount − 2) × factor) km/h. If both
  choose 5, the calculation of the rival's value uses the player's value
  after the replacement ((2 − 2) = 0), so the formula gives the player 0 and
  the rival (0 − 2) × factor = about −2 km/h (the speed rises while
  braking) (0x08624E10). Confirmed (formula). However, **this never happens
  in single-player games**: 5 is offered to the player only when the player
  is one car length or more behind (BS +0x39 ≤ −2; 0x0862EB98) or, in the
  menu before a reverse drift, when BS +0x39 < 1. The rival tables contain 5
  only in the columns where the rival is one car length or more behind (the
  rival's BS +0x39 ≤ −2) (6.3 of bug 6 in [known-bugs.md](known-bugs.md)).
  The two cannot hold at the same time.
- **In Link battles, both sides can get 5 only when both choose 5 in the
  menu before a reverse drift, and then the two GBAs compute different
  races.** Confirmed (static analysis) (see
  [Link battle races](#link-battle-races)). Whether it actually happens is
  Speculative (it can happen).
- **When a command fails for lack of spirit**: only the speed limit is
  restored (0x08624D60, 0x0862624C). The line and the acceleration start of
  the corner command remain. Only for 25 and 26, the acceleration start is
  set to the value of 12 (65%) (0x0862624C), but the line stays that of 25
  and 26, because 0x0862631C copies the tables of 25 and 26 again with
  0x08629238. Confirmed.
- 0x08629018 is called from 0x0862529E. Arguments: r0 = context
  (0x03006110), r1 and r2 = the braking amounts of the player and the rival.
  0x086287C0 (which car is ahead) swaps them. The floor of 1 for S2 is at
  0x08629056 and 0x08629084, the division for t at 0x08629060 and 0x0862908E
  (`bl DIVSI3`), the position advance at 0x08629102– and the slowdown at
  0x08629130–. It also calculates t × speed − t × amount / 2, but the result
  is never used.
- **The speed lost in braking and the tire and brake consumed depend only on
  the command (S2 and S3 play no part).** S2 only affects the time taken
  (= the gap after the section).
- The time is truncated to an integer, so a difference of 1 makes a
  difference of about 0.5–0.7 car lengths (1 = the distance covered at the
  speed). There are steps: a braking amount of 0.99 × S2 gives 0, 1.0 × S2
  gives 1, and so on.
- Because the new position of the rear car is set to its "difference from the
  front car", the gap from before is almost canceled every time a section
  begins (bug 2 in [known-bugs.md](known-bugs.md)).
- Numeric example (emulator): the player (S2 = 3600, throttle off, 5 cars
  behind) and the rival (S2 = 2900, light braking). The times are 1 + 6 = 7
  for the player and 2 for the rival. The rival advanced 5 × 0x17C00 =
  0x76C00, and the block put the player at 0x76C00 − 0x20000 = 0x56C00.

### Inside 0x08629018

Status: Confirmed.

After the swap by 0x086287C0 (which car is ahead), A = front and B = rear.

```text
tA = amountA / max(1, S2A)                     // 0x08629060
tB = amountB / max(1, S2B)                     // 0x0862908E
lead = max(posA, posB)                         // 0x086290B2
dA = lead - posA (= 0), dB = lead - posB (= gap)
tA += dA / max(1, speedA), tB += dB / max(1, speedB)   // 0x086290E2, 0x086290F8
if (tA > tB) dB += (tA - tB) * speedB  else  dA += (tB - tA) * speedA
                                               // 0x08629102-
speedA -= amountA, speedB -= amountB           // 0x08629130-
posA = dA, posB = dB                           // 0x08629148- (lead is not added)
if (|lineA - lineB| < widthA + widthB  &&  posA - 0x20000 < posB)
                                               // 0x08629164-0x086291BA
    posB = posA - 0x20000                      // block
if the difference exceeds 0xA0000, put the rear car at front - 0xA0000
                                               // 0x086291BC-
```

- Every division truncates toward 0 (0x0863D6A4). The speeds are the values
  before braking. The return value (the leader's position) is not used by the
  caller (0x08624E10).
- When the positions are equal and the lines differ, the order check
  (0x086287C0) uses the left/right of the check record 0x03005F44 ('C' and
  'E' = left). During the braking section, 0x03005F44 still points to the
  check record of the previous corner (the 'C'–'F' of this corner comes after
  braking). This matters only when the positions are exactly equal.

### When the lines differ

Status: Confirmed (static analysis). Not confirmed in an emulator.

- **When the lines differ, no block applies, and the rear car often gets
  ahead.** "The lines differ" = the difference between the lines (BS +0x2C,
  −127 to 127) is at least the sum of the two car widths (runner struct
  +0x08), normally 0x33 + 0x33 = **0x66 (102)**.
- The cause is the same code as bug 2: the positions are set to "the
  difference from the leading car", so the front car restarts from 0 and the
  rear car from "the gap before the section", which shifts the rear car
  forward by the gap. If the lines overlap, the block puts the rear car back
  one car length behind the front car; if the lines differ, it does not.
- The gap after the section (rear car − front car; positive means the rear
  car got ahead):
  - If both speeds are about the same, **≈ (the gap before the section
    modulo the speed) + (front car's braking time − rear car's braking time)
    × speed**.
  - Exactly, with b = ⌊braking amount ÷ S2⌋, v = the speed before braking
    (BS +0x40) and gap = the gap before the section (0 or more):
    - If b_front ≤ b_rear + ⌊gap ÷ v_rear⌋: gap − (b_rear + ⌊gap ÷ v_rear⌋
      − b_front) × v_front
    - Otherwise: gap + (b_front − b_rear − ⌊gap ÷ v_rear⌋) × v_rear
  - Then the gap limit (5 cars) applies.
- Rough values (both at 100 km/h; the gap before the section is 1, 2, 3 and
  5 cars behind):

| Braking time | Gap after the section (rear − front) |
| --- | --- |
| Equal | +0.22, +0.44, +0.66, +0.31 cars (the rear car gets ahead) |
| Rear car 1 longer | −0.56, −0.34, −0.12, −0.47 cars (stays behind) |
| Rear car 1 shorter | +1.00, +1.22, +1.44, +1.09 cars (gets ahead) |

- The braking time (b) is an integer, and a difference of 1 is the distance
  covered at the speed (about 0.8 cars at 100 km/h). When the lines differ,
  the rear car gets ahead if its braking time is equal or shorter. If its
  time is 1 longer, it cannot get ahead and the gap becomes less than one
  car.
- **When the lines overlap**, the rear car is placed exactly one car length
  (0x20000) behind the front car (or stays where it is if the formula above
  puts it farther back). The order does not change.
- With the same values as the numeric example above but different lines, the
  player would be at 0xA0000 and the rival at 0x76C00, so the player would
  get about 1.3 cars ahead (calculated from the formula).
- The author's race logs were all recorded with a ROM whose braking section
  code had been modified, so they cannot confirm this for the original game.
  → Not confirmed in an emulator.

### Interaction with the pre-braking techniques

Status: Confirmed.

At the start of the braking section (0x08624E10), both car widths are reset
to 0x33 (0x0862511C), and then the chosen command (BS +0x54) does the
following.

- **Line-cross attack (8; 30 in gentle corners)**: moves the car's own line to
  the rival's line ±0x76 (+0x76 if the rival's line + 0x7F is 0x66 or less,
  otherwise −0x76; 0x08625140–0x086251CC; the same when the rival chooses
  it). The difference 0x76 (118) ≥ 0x66, so no block ever applies → by the
  formula above, the rear car can get ahead. **This is why the line-cross
  attack works as a passing technique** (it is offered when one car length or
  more behind).
- **Feint motion (9)**: moves the car's own line to the fast edge of the
  corner (+0x7F for '9', −0x7F for ':') and sets the car width to 0xB1
  (0x086251D2–0x0862522A). The sum of the widths becomes 0xE4 (228), so a
  block applies unless the rival is near the opposite edge (a difference of
  228 or more). The width 0xB1 has an effect only on the block in this
  braking section (0x08629018). Inside the corner, the animation routine
  0x08637D14 rewrites the width (runner +0x08) from the direction, and the
  collision of the two cars is decided by the shape table (see
  [Overlap of the two cars in a corner](#overlap-of-the-two-cars-in-a-corner)).
  It returns to 0x33 in the next straight (0x08623C14, 0x08623DF4,
  0x08628D44 and others).
- For 8, 9 and 30, the speed limit is recalculated with the new line
  (0x08628A28). As a result, the added speed limit (b) of 8, 9 and 30 is lost
  (see [Command effects](#command-effects)).
- This code does not check success (BS +0x20). Even if the command fails for
  lack of spirit, the line and the width still change (a failure restores
  only the speed limit; 0x08624D60).
- The line moved by the line-cross attack is not kept within ±0x7F. When the
  rival's line is −24 to −10, the car's own line becomes −142 to −128
  (0x08625168–). The speed limit formula (0x08628A28) does not clamp it
  either, so the limit drops up to about 0.6 km/h below the slow side (or
  rises above the fast side in a right corner). Confirmed (values). The
  out-of-range value remains only until the first frame of corner segment 1,
  and until then it affects only the speed limit (not the display or the
  next straight). The effect is very small (bug 10 in
  [known-bugs.md](known-bugs.md)).

### Hint after braking

0x0862E0A8. The result goes to 0x030068C0.

| Speed − speed limit | Hint |
| --- | --- |
| −8 km/h or less | 十分減速 (well slowed) |
| 0 or less | 適正速度 (right speed) |
| 8 km/h or less | オーバースピード気味 (slightly too fast) |
| More | あきらかにオーバースピード (clearly too fast) |

- A gutter run succeeds when the car is faster than the speed limit (see
  [After the corner check](#after-the-corner-check)). At a corner with a
  gutter, "right speed" suits the normal driving techniques and "slightly
  too fast" suits the gutter runs.

## Corner check

Status: Confirmed.

0x08628A28 (speed limit), 0x0862615C (result) (Thumb).

```text
line = BS+0x2C + 0x7F                 // 0..255 (255 - line for a ':' corner)
[fast, slow] = table 0x08640AC4[corner type]
               // [90,80] [85,75] [80,70] [75,65] (km/h)
adj = (S3 - 1000) / 125
limit = (slow*1024 + adj) + line * (fast - slow)*1024 / 255
diff = entry speed - limit
normal commands:    diff <= -0x2000 -> 1 (too slow), <= 0 -> 0 (success),
                    <= 0x1000 -> 2, <= 0x2000 -> 3, larger -> 4 (clear overspeed)
cmd 0x19, 0x1A (gutter runs): <= 0 -> -2, <= 0x2000 -> -1 (success), larger -> -3
cmd 0x20: <= 0 -> -4, <= 0x1000 -> -5, <= 0x2000 -> -6, larger -> -7
```

- BS +0x4C = slow side, BS +0x50 = fast side.
- Results −4 to −7 of cmd 0x20 are used to redo the check when a gutter run
  succeeded but the rival blocked the inside (see
  [Gutter run retry (cmd 0x20)](#gutter-run-retry-cmd-0x20)).
- **The line** (D-pad) changes the speed limit by up to 10 km/h.
- **The S3 adjustment adj is not multiplied by 1024**, so it has almost no
  effect on the speed limit (+19 / 92160 for an AE86, about 0.02%; bug 1 in
  [known-bugs.md](known-bugs.md)).
- When one car gets 4, −3 or −7 and the other gets 0 or −1, BS +0x74 is moved
  by ±0x99 (limited to ±0x66; 0x0862631C).
- Processing of one corner (0x0862631C): save the state to 0x03006470 →
  resolve_corner for both cars → results → set the segment tables at BS
  +0x58– → line offset.

## After the corner check

Status: Confirmed.

0x086275C8. Also confirmed in an emulator: matches a trace.

| Check | Condition (normal) | Condition (gutter run) | Speed | Tire, brake | Acceleration start |
| --- | --- | --- | --- | --- | --- |
| Success | −8 < diff ≤ 0 | 0 < diff ≤ 8 | Unchanged | – | Decided by the command (no acceleration without a driving technique or technique) |
| Too slow (1) | diff ≤ −8 | – | Unchanged | – | 78% (0x1BA000) |
| Overspeed small (2) | 0 < diff ≤ 4 | – | −15 km/h (cmd 0x1C) | Tire −30 | 42.9% |
| Overspeed medium (3) | 4 < diff ≤ 8 | – | −30 km/h (cmd 0x1D) | Tire −60 | 50.7% |
| Overspeed large (4) | 8 < diff | 8 < diff (−3) | −50 km/h (cmd 0x1B) | Tire and brake −100 | 78% |
| Gutter run failure (−2, −4) | – | diff ≤ 0 | −40 km/h (cmd 0x1F) | Tire −40, spirit −2500 | 78% |

- diff is in km/h. The speed floor is 0xA000 (40 km/h).
- The acceleration start on success = 0x237000 − segment table[cmd] +0x28.
- On too slow, the segment table becomes that of command 12 and +0x6C is set
  to 0. The effect of the chosen command is canceled.

### Gutter run retry (cmd 0x20)

Status: Confirmed.

When a gutter run succeeded (result −1) but the rival is on the inside and
the two cars are almost side by side, the check is redone.

- Where: the beginning of the routine after the check, 0x086275C8
  (0x08627604–0x08627700). It runs after corner segment 1 has been driven
  (check 0x0862631C → segment 1 in 'M' 'N' → 0x086275C8).
- Conditions:
  1. The difference between the two positions is 0xAAA9 (about 1/3 of a car)
     or less (0x08627616–0x0862765A; if they are farther apart, neither car
     redoes the check).
  2. Player: result −1 and 0x08628864(player, rival) = 1. Rival: result −1
     and 0x08628864 = 0.
  - 0x08628864: if the lines differ, 1 if "the rival is on the inside of the
    corner" (for a left corner, rival's line ≤ own line; the opposite for a
    right corner). If the lines are the same, 1 if "own position ≤ rival's
    position (not ahead)"; if the positions are also the same, 0x03005FC0. →
    1 means the player, 0 means the rival, is "the blocked side".
- The retry: BS +0x54 = 0x20, the speed limit (BS +0x48, +0x4C, +0x50) is
  restored from the copy made right before the corner check (0x03006470;
  before the command's addition), the check runs at 0x0862615C (−4 to −7)
  → runner +0x6C and BS +0x54 are set to 0. Only these two places
  (0x08627682 and the equivalent for the rival) set cmd 0x20, and it is
  cleared right away, so no other code ever sees it (the cost table has no
  entry for 0x20, but it is never read).
- Possible results: removing the addition can only make the difference
  (speed − speed limit) larger → **−4 (difference 0 or less) never
  happens**. 25 (added +4) has a difference in (4, 12], giving −6 or −7; 26
  (added 0) and a 25 or 26 that failed for lack of spirit have (0, 8], giving
  −5 or −6.
- What follows (rest of 0x086275C8; table above): −5 = overspeed small
  (−15 km/h, tire −30, 42.9%), −6 = medium (−30 km/h, tire −60, 50.7%),
  −7 = large (−50 km/h, tire and brake −100, segment table 27, 78%), −4 =
  the same as a gutter run failure. The code that "moves the line to the
  inside edge (±0x6F–0x7F)" after a successful gutter run is not run. The
  command is set to 0, so nothing remains in the drift mark 0x03006058 or
  elsewhere.
- Messages: the check result message ('M' 'N', table 0x0862E15C) is shown
  before the retry, so it stays 「ラインにのれるか！？」 "Can you hold the
  line?!" (the one for −1). At the start of segment 2 (table 0x0862E20C):
  「インのラインを／ふさがれて／ミゾに落とせない！！」 "The inside line is blocked,
  you can't drop into the gutter!!" (0x0800B078; shared by −4 to −7). At the
  exit (table 0x0862E2CC), only −7 shows 「大きくラインを／ふくらませ失速！！」
  "You run wide and lose speed!!" (0x0800B2F8); −4 to −6 leave the message
  unchanged. The segment 2 records are 'O' 'P' for −4 to −6 ('`' 'a' if the
  rival's result is −1) and 'b' 'c' for −7.
- When it happens: at corners with a gutter (Akina 4–7, 10; Irohazaka 9, 10),
  when one car succeeds with a gutter run while almost side by side and the
  other car is on the inside. The rival AI tables also contain 25 and 26, so
  it can happen to either car.

## Corner segments

Status: Confirmed.

- A corner is processed in four segments. FUN_0862989c(context, length,
  start) is called for each in turn (the display side also calls
  FUN_08629494 with the same start).

| Segment | Start | Length |
| --- | --- | --- |
| 1 | 0 | 0x7D000 |
| 2 | 0x7D000 | 0x5C000 |
| 3 | 0xD9000 | 0x7D000 |
| 4 | 0x156000 | 0xE1000 (ends at 0x237000) |

- Each segment lasts until the rear car reaches the end of the segment
  (decided by the end of the animation 0x03006918 and both positions). When
  the segment changes, the rear car is placed again "behind by the gap" (a
  negative position).
- The condition for accelerating inside a corner is "position + start >
  acceleration start (BS +0x80)". The acceleration is done in four places in
  0x08629494 and 0x08629690. The position update inside a corner is
  0x08628C58.
- The front car keeps accelerating while the rear car drives the segment
  again, and its acceleration has no cap. With a large gap, the front car
  approaches 300 km/h, and rubber banding pulls the rear car along at the
  same speed (it suddenly looks fast on screen; bug 3 in
  [known-bugs.md](known-bugs.md)).
- Rounding of the position: 0x08629494 and 0x08629690 write runner +0x18 =
  position ÷ 1024 every time (if negative, +0x3FF is added before `asr` =
  rounding toward 0; branches are the `bge` at 0x0862964A, 0x08629660,
  0x086296B4 and 0x086296CA), and after the animation routine read it back
  as position = runner +0x18 × 1024. A rear car before the start of the
  segment (negative position) moves forward by 512 on average each time, and
  the front car moves back by 512 on average (bug 4 in
  [known-bugs.md](known-bugs.md)).
- The speed of a car leaving a corner is not capped by the section top speed
  BS +0x44 (inside a corner BS +0x44 keeps the value of the previous
  straight).

### The last corner segment

Status: Confirmed.

0x08627F44, called at the end of segment 3 ('Q' 'R'), calculates segment 4
in advance and then calls the next common record.

- Check record 'E' or 'F': always list 46 'U' (the bits are not checked).
- 'C' or 'D': if **all** of the conditions below hold, list 44 '[' (left;
  animation 43) or list 45 'Z' (right; animation 42) = the 「すきま Nセンチ!!」
  "N cm gap!!" scene; otherwise list 42 'S' (left) or 43 'T' (right)
  (0x086281C8–).
  1. Bit 1 of check record +0x02 is 1 (the per-course list is in
     [Record types and handlers](data-structures.md#record-types-and-handlers))
  2. The player's check succeeded (0x03005F4C = 0)
  3. Compared with the start of the corner (the copy 0x03006350 made by the
     start of '9' ':', 0x086255B0), the player's order has not changed
     (result 2, 3 or 7 of 0x08629B1C below)
  4. The player is on an outer line relative to the rival (for a left
     corner own > rival, for a right corner own ≤ rival), or the gap is
     larger than one car (0x20000)
  5. The gap at the exit, 0x030060F8, is less than 16 (left: 0x7F − line;
     right: 0x7F + line − random 0 or 1. The line after segment 4 has been
     calculated = the exit line)
- The start of '[' 'Z' (0x08626FE0) keeps the gap within 0–24, shows
  「すきま Nセンチ!!」 "N cm gap!!" (0x0862E364 → table 0x08759E10[min(gap,
  9)]) and clears the mark 0x03006058. Its per-frame handler (0x08627050)
  does not display segment 4; it waits for the animation to end and then
  copies the calculated result to the display copy 0x03006230. The start of
  animations 42 and 43 (0x086342BC, 0x08634334) places sprite 0x08552CD8 at
  the positions in tables 0x08643B38 (42) and 0x08643B88 (43) for the
  player's car (see
  [Display position and dimension tables](data-structures.md#display-position-and-dimension-tables)).
  The scene tables are 0x08646160 and 0x08646190 (three scenes each,
  overlaid with sprites 0xFDB, 0xF45, 0xFDB and 0xFDA, 0xF44, 0xFDA).
  - **The close-up of the player's car is the rear view 0xE50 + car shown by
    0x08552CD8** (state 6 for animation 42, state 4 for 43); it slides in
    sideways from the position in table 0x08643B38 / 0x08643B88. Confirmed
    (static analysis; rendering).
  - The overlaid 0xF44, 0xF45, 0xFDA and 0xFDB are single-color shapes
    (color 144 inside, edges stepped through 145–159): 0xF44 and 0xF45 are
    pointed arcs (about 24 × 40, a mirrored pair), 0xFDA and 0xFDB thin
    diagonal bands (about 24 × 24, a mirrored pair). Confirmed (rendering).
    The car's child sprite 0x08552E1C shows the number that scene motion 11
    stores in 0x03004AC0 at screen position (120, 40), semi-transparent
    (+0x20 = 1, BLDCNT 0x0F40). The blend strength changes with the car's
    x; where the car stops, EVA and EVB are both 8 (half and half).
  - The scene images (drawing method 2, battle tiles) show the edge of a
    road at night: scenes 0 and 2 a guardrail, scene 1 a rock wall. Rendered
    together, the thin bands sit on the guardrail lines and the arcs follow
    the edge of the wall, covering where the side of the car meets the road
    edge. What they represent (for example, the road edge appearing over the
    car) is Speculative. Where the colors of these shapes (sprite palette
    entries 144–159) are set has not been found (Not investigated).
- The start of 'S' 'T' (0x08627280) chooses the message by how the rival's
  order changed (compared with the copy 0x03006590 made right after the
  check; 0–6 from table 0x086272E4, 7 and 8 from 0x0862E66C), and its
  per-frame handler (0x0862736C) displays segment 4. When the rival AI row
  0x030068D8 is 45 (Irohazaka corner 10), 「1つめの橋・・！！」 "The first
  bridge...!!" (0x0800C658) is shown instead (also for 'U').
- **Passing in a corner transfers spirit**: at the same place, 0x08627F44
  compares with the start of the corner for 'C' and 'D': 4 (passed) gives
  the player −3000 and the rival +3000, 6 (passed the rival) gives the
  player +3000 and the rival −3000 (BS +0x18; 0x086280F6–0x08628164). For 'E'
  and 'F' it compares with right after the check: 0, 6, 8 (moved ahead) give
  the player +3000 and the rival −3000, and 1, 4, 5 (fell behind) the
  opposite (0x08627FE0–).

### How the order of the cars changes

Status: Confirmed.

0x08629B1C(A, B) returns the number below from the gap +0x39 (in half-car
units; side by side = within ±1) at B (the earlier time) and A (now).

| Earlier \ now | Ahead | Behind | Side by side |
| --- | --- | --- | --- |
| Side by side | 0 | 1 | 2 |
| Ahead | 3 | 4 | 5 |
| Behind | 6 | 7 | 8 |

- When A and B are the player and the rival at the same time, the result is
  only 2, 4 or 6.
- Used in [The last corner segment](#the-last-corner-segment) and the
  [straight scenes](data-structures.md#straight-scenes).

### Overlap of the two cars in a corner

Status: Confirmed.

Inside a corner, instead of blocking, the collision of the two car images in
the animation keeps the cars from overlapping.

- The two cars of the corner animation are at 0x03006960 (player) and
  0x0300699C (rival) (0x3C bytes each; see
  [Runners and battle](ram-map.md#runners-and-battle)). The segment routine
  (0x08629690) advances the animation by one frame (0x08639634) every frame
  and reads the moved position and line back from runner +0x18 and +0x14.
- 0x08637E24 decides the front car (0x03006920) and the rear car
  (0x030069F8) (compared by the rear ends; if equal, by the front ends; if
  still equal, by 0x03005FC0), and sets their directions (0x03006938,
  0x030068FC) and their entries in shape table 0x087FDFD0 (0x030069EC,
  0x03006914) (the contents of the shape table are in
  [Detailed ranges](rom-map.md#detailed-ranges)).
- **The side-by-side mark 0x030060E8** (0x0863923C; called by the animation
  frame 0x08639634 and the animation start 0x0863948C): first 0. If the
  difference in longitudinal position (× 2) is at most the sum of [1] of the
  two shapes, it compares the rear side of the front car (if the direction is
  a multiple of 16 = straight, position × 2 − [1]; if diagonal, position ×
  2 + min([3], [5])) with the front side of the rear car (straight: position
  × 2 + [1]; diagonal: position × 2 + max([3], [5])), and sets 1 if the
  rear side of the front car is smaller. **The lateral position is not
  checked** (even if the cars are far apart sideways, the mark is 1 when they
  overlap longitudinally). For two straight directions this is the same as
  "the longitudinal difference is less than one car (0x20000)".
- **Collision handling** (0x08638EB4; when the two boxes overlap =
  0x0863812C): if 0x030060E8 = 0, the rear car is moved back by the overlap
  (0x0300691C). If 1, the cars are pushed apart sideways: the rear car moves
  sideways by 0x03006910; if it cannot move at the edge of the road
  (0x08638008), the front car moves the other way; if that fails too, the
  rear car moves back; if that fails too, it returns to the position of the
  previous frame (0x03006930 = 1). On the first frame of the animation
  (0x03006924 = 1), the rear car is moved back even if they are side by
  side.
- Only 0x0863923C sets 0x030060E8 to 1. It is set to 0 by 0x0863923C, the
  animation start (0x0863948C) and 0x08638EB4 in the scene where both cars
  do a gutter run (25, 26). Six instructions read or write it.
- Runner +0x08 (width) and +0x0C (half length) are rewritten from the
  direction by 0x08637D14 at the start of the animation and on every frame
  (+0x08 = shape table [0] × 2 + |difference in lateral position|, +0x0C =
  shape table [1] × 2048). The collision handling does not read these values
  and uses the shape table directly.
- The value of 0x030060E8 at the exit of the first corner of an S-bend is
  copied to 0x03005F30 and used by the pre-braking menu of the next corner
  (see [All menus](#all-menus)).

## Rival AI

### Table layout

Status: Confirmed.

- 0x08759FB8 + character ID × 0x18 = [start type, line selection table × 3,
  braking table, corner table] (see
  [Tables by character ID](data-structures.md#tables-by-character-id)).
- Table row = course × 12 + corner number. The starting row of each course
  is 0x0875A190[course] = 0, 12, 24, 36 (read at 0x08631524), and record 'f'
  advances one row. Row sizes: line selection tables 1 and 2 (+0x04, +0x08)
  12 bytes, line selection table 3 (+0x0C; 3 cases by gap × 12) 36, braking
  (+0x10; 36 cases × 12) 432, corner (+0x14; 36 rows × 12) 432 bytes (about
  11 KB per character per course).
- For the start type (+0x00), see [Rival start types](#rival-start-types).
- The command chosen by the rival is written to the rival's runner struct
  +0x6C (0x08631A9A, 0x08631BC2).

### Braking choice

Status: Confirmed.

- 0x08631960. 36 cases from the gap (BS +0x39, in half-car units) and the
  sides of the rival's and the player's lines. The table is ordered "ahead,
  behind, side by side, far behind", and the gap value is used correctly.
- The column switch for worn tires and brakes (below 60, below 30) compares
  values (BS +0x10 / +0x14) that are actual amounts (around 1000), not
  percentages, so it almost never switches (bug 5 in
  [known-bugs.md](known-bugs.md)).
- Many rows choose strong braking even when there is room before the speed
  limit (Speculative: from the author's race logs).

### Corner technique choice

Status: Confirmed.

- 0x08631AB0. The table rows are "course × 12 + corner" × 36 rows (3 kinds of
  order × 4 speed levels × 3 tire levels). Each row has three techniques, and
  one is chosen by a weighted random number (0x086318C0).
- Speed level: speed − speed limit is divided at −8, 0 and 4 km/h (level 3 =
  −8 km/h or less). The tire level is always 0 because of the same unit
  mix-up as above.
- Order row: if |gap| (BS +0x39) is 1 or less (less than one car), row 1 (side
  by side). Otherwise row 2 if `[r7+0x14]` (an uninitialized variable) is
  negative, and row 0 if not. This variable holds the r4 pushed by the sound
  driver in the V-blank interrupt (0xFFFF0000 + newly pressed buttons, left
  by the key input routine), so it is always negative. → When the cars are
  one car length or more apart, row 2 (probably "behind") is always used,
  whether the rival is ahead or behind (bug 6 in
  [known-bugs.md](known-bugs.md)).
- Called from state 4 of the per-frame handler of records 'G' 'H'
  (0x086268BA) and state 3 of 'I' 'J' and 'K' 'L' (0x08626BB2, 0x08626E06).
  Each is called after the player has decided in the menu (see
  ['G'–'L': menus at the corner entry](data-structures.md#gl-menus-at-the-corner-entry)).
  In screen mode 25 (Link battle) it is not called; the game waits for the
  connected opponent's choice instead (0x0863D9FC).

### Line selection choice

Status: Confirmed.

- In the line selection of records '7' '8', 0x08631770 chooses a "motion"
  from line selection table 3 (+0x0C) by the gap and the time remaining.
  Motion table 0x0875A120 = [start, per frame] × 14. Motions 4, 5, 8 and 9
  (0x0862FD04, 0x0862FF1C, 0x08630590, 0x086307F4) decide the direction to
  move the line (±0x7F, ±0x3F) by the record type ('7' / '8').
- Command 13 (close the inside line) is in the corner tables of every
  character (IDs 0–14), almost always in rows of speed level 3. Choosing it
  at level 3 always gives "too slow", which cancels its effect. It only has
  an effect when Nakazato (ID 4) chooses it at level 2. 14 and 17 are in no
  table.

## Link battle races

Status: Confirmed (static analysis). Not confirmed in an emulator.

- Position and speed are not exchanged. Each GBA computes the race with
  itself as the "player" (0x03004650) and the connected opponent as the
  "rival" (0x030046F0). Only the following are exchanged (the type is
  stored in 0x03004B00 and sent with 0x08556974; received from 0x03004B10,
  or +0x10 when 0x03004B50 = 8).

| Type | Sender | Content |
| --- | --- | --- |
| 0x1C | 0x080A4718 (called from 0x086258E0, 0x08625B58, 0x0862689C, 0x08626B94, 0x08626DE8) | Runner +0x6C (chosen command) and +0x00 (success). The received values go into the rival's +0x6C and +0x00 → they replace the rival AI (0x08631960 and others) and the success check (0x0862EB34) |
| 0x30, 0x05 | 0x080A4664, 0x080A48E4, 0x080A4914 | Runner +0x14 (line selection value) |
| 0x18 | 0x080A46A0 | Runner +0x30 (engine RPM at the start) |
| 0x20, 0x28 | 0x080A459C, 0x080A481C | Synchronization |
| 0x10–0x16 | 0x080A42F0– (before the race) | Car data |

- Which car is ahead at the same position is decided by 0x03005FC0 (set at
  the battle start 0x08622C4C depending on whether 0x03004B50 is 0), so that
  both GBAs put the same car in front.
- **If both choose 5 (brake later than the rival), the two GBAs compute
  different results.** Confirmed (static analysis).
  - The gap BS +0x39 is stored by 0x08629A34 as "own − rival" truncated
    toward 0, and the rival side has the sign flipped, so the two GBAs always
    hold the same value with opposite signs. In the braking menu
    (0x0862EB98), 5 needs "own gap ≤ −2", which both cannot satisfy. With one
    side in the braking menu and the other in the menu before a reverse
    drift (own gap < 1), it cannot hold either.
  - **Both can get 5 only when both choose 5 in the menu before a reverse
    drift ([1, 2, 5]).** There, 5 needs "own gap < 1 and 0x03005F30 = 0", so
    for both sides the gap must be 0 (a difference of less than half a car =
    0x10000) and the "side by side" mark at the exit of the first corner of
    the S-bend must be 0. In addition, both must have chosen a drift (16, 18,
    19, 20) in that 'E' or 'F' corner so that the mark 0x03006058 is set (in
    Link battles all driving techniques are learned). The corners where this
    can appear are Myogi 4, 8, 9, 11; Akagi 3, 8; Irohazaka 12.
  - 0x03005F30 and the gap come from the same positions: in segment 4 of an
    'E' or 'F' corner, 0x08627F44 calls 0x086298D0 (runs the segment routine
    0x08629690 to the end and copies the last 0x030060E8 to 0x03005F30), and
    right after that 0x08629A34 stores the gap. If both cars face straight
    (a multiple of 16), "side by side" is 0 only with a difference of one car
    or more, which cannot go with a gap of 0. With diagonal directions,
    "side by side" can be 0 even with a difference below half a car
    (0x0863923C compares, for diagonal directions, the rear of the front car
    = position × 2 + min([3], [5]) with the front of the car behind =
    position × 2 + max([3], [5]). The shape table is a 104 × 256 rectangle
    rotated, so with both cars at 45 degrees they are "not side by side"
    from about 0.42 cars, and both conditions hold between 0.42 and 0.5
    cars). Confirmed (formula). Whether the two cars actually stay diagonal
    within half a car at the exit of an S-bend has not been traced through
    the animation (Speculative: it can happen).
  - The formula for 5 (0x08624E10) replaces the player first and uses the
    player's replaced value in the rival's calculation, so on each GBA it
    gives "own 0, connected opponent (0 − 2) × factor = about −2 km/h (the
    speed rises while braking)" (see [Braking sections](#braking-sections)).
    Position and speed are not exchanged, so from then on the race and the
    result go on separately on the two GBAs (unlike the order at equal
    positions, which is aligned by 0x03005FC0, this imbalance stays).
  - Not listed as a bug (whether it actually happens is not decided; checking
    it needs two GBAs).

## Win and loss

Status: Confirmed.

0x08629A34, 0x0862E4F0 (Thumb). Also confirmed in an emulator: a story loss
gives result 2.

```text
gap = (pos_player - pos_rival) >> 16   // signed gap in units of 0x10000
if (gap >= 2)        result = 1 (win)
else if (gap <= -2)  result = 2 (loss)
else                 result = 1 if the player is ahead, 0 if behind
```

- The result is 0x030068C4. The win/loss flag is 0x03004648 (1 = win, 2 =
  loss).
- The win/loss flag is cleared to 0 by the battle setup (0x080A5228 inside
  0x080A51A8). Only 0x08635174 sets 1 or 2, called from three places in the
  goal routines (0x08635CBC, 0x086361F0, 0x0863666C). It compares the two
  positions (0x03006960 + 0x14 / + 0x50, plus half the value of table
  0x08644A3C [car sprite number + 1] × 12): 2 if the player is behind, or at
  the same position with 0x03005FC0 = 0; 1 otherwise.
  - [0] of 0x08644A3C is the length of the car (see
    [Display position and dimension tables](data-structures.md#display-position-and-dimension-tables)),
    so **the fronts of the cars are compared**. In these units 128 = 0x20000
    = one car, so a longer car gains by the difference in length at the goal
    (BNR32 against EG-6: (128 − 114) ÷ 2 = 7, about 0.05 cars). Confirmed
    (formula).
- After the goal: 0x08635124 shows a sprite by the result (2 → 0x080A40C8
  "Lose", sprite 0xFD6; 1 → 0x080A4050 "Win", sprite 0xFD7; checked by
  rendering). After showing it for 300 frames, the sprite fades out the
  course music with speed 4 (0x080A40C0 → 0x08000A80; see
  [Music](text-and-script.md#music)), but the fade-out actually happens only
  on Akina and Irohazaka (see "Music after the goal" below). A third routine
  of the same form, 0x080A4164 (sprite 0xFD4 "Draw", a draw display), is not
  pointed to from anywhere.
- **Only the last record of a course (types 0x08, 0x10, 0x18, 0x20; handler
  0x086285E4) ends the battle screen.** After 90 frames it chooses a voice by
  the result (0x0800BB18 for 1, 0x0800BBB8 otherwise) and ends the screen
  240 frames later (0x0863DA0C → 0x08028F54; this is the only caller of
  0x08028F54). The last records of each course are 06, 07, 08, FF (Akina),
  0E, 0F, 10, FF (Myogi), 16, 17, 18, FF (Akagi) and 1F, 20, FF (Irohazaka)
  (0x1E is in the middle).
- The record before the last (types 0x07, 0x0F, 0x17, 0x1F; 0x08628548)
  starts the run to the goal. Its per-frame handler (0x08628584) only checks
  the goal mark 0x030069F0 to play a voice and always returns 1. → This
  record ends when the goal animation returns 0 (see
  [Conditions for moving to the next record](#conditions-for-moving-to-the-next-record)).
- **The goal animation can end only after the result has been decided**, so
  when the record after the goal is reached, the result is always 1 or 2.
  Confirmed (static analysis). Goal animations (none has bit 1 of [3]):

| Course | Animation (per frame) | Goal processing (0x030069F0 = 1, result 0x08635174) | Returns 0 (end of the animation) |
| --- | --- | --- | --- |
| Akina | 0x50 (0x08635B0C) | State 3: decreases 0x03006A08 by 0xA0000 every frame; where it reaches 0 or less (0x08635CBC) | In state 4 (after the goal), when both cars pass 400 |
| Myogi, Akagi | 0x5A, 0x64 (0x08636108) | State 1: where +0x10 of either car's sprite exceeds 0xD998 (0x086361F0). **Always frame 220 of the animation** | In state 2 (after the goal), when the animation counter 0x030069DC is 180 or more (frame 240 of the animation) |
| Irohazaka | 0x6E (0x086364AC) | State 3: increases 0x03006A08 by 0xA0000 every frame; where it exceeds 0x15FFFFF (0x0863666C) | In state 4, when both cars pass 400 |

  - On every course, 0 is returned only in a state after the goal
    processing. These three places are the only callers of 0x08635174.
  - In state 3 on Akina and Irohazaka, 0x03006A08 moves by a fixed amount, so
    the goal comes within 72 frames on Akina and 36 frames on Irohazaka.
  - **On Myogi and Akagi, regardless of the cars' positions, the goal
    processing happens at frame 220 of the animation and the animation ends
    at frame 240.** Confirmed (static analysis). The animation counter
    0x030069DC is incremented by the per-frame routine 0x08639A1C before it
    calls 0x08636108 (cleared to 0 at the animation start 0x08639814).
    - State 0: while the counter is 1–59, the front car's depth (+0x0C of
      the animation car 0x03006960 + i × 0x3C) is set to 0 (0x08636A30 sets
      the front car's depth and moves the car behind keeping the
      difference). At 60 it goes to state 1 and resets the counter to 0 (60
      frames).
    - State 1: every frame, the front car's depth is set to (0x9982D ×
      counter) >> 16, and then the counter is added to the depth of both
      cars. → Front car's depth = ⌊629805k / 65536⌋ + k (k = the counter in
      state 1).
    - Sprite +0x10 is the scale, set by 0x086322B8 → 0x086371D8 →
      **0x08636D88** as 0x10000000 ÷ (((0xAAAC × zz) >> 11) + 0x1000). zz is
      derived from the depth (kept within 0–0x6BF); [0] of table 0x08642BA0
      is −1, so zz = 0x6BF − depth. → The larger the depth, the larger the
      scale. 0xD998 is exceeded at zz ≤ 33 (scale 55924; zz = 34 gives
      55680), that is, depth ≥ 1694. The front car's depth is 1686 at
      k = 159 and 1697 at k = 160 → the front car exceeds it on frame 160
      of state 1.
    - When it is exceeded: the sprite 0x080A411C, the result 0x08635174,
      sound effect 0x27 (when 0x03006900 ≠ 100) and state 2. In state 2 it
      returns 0 when the counter reaches 180.
- **The screen changes at the end of frame 364 of the record after the
  goal.** Confirmed (static analysis). (Counting: the first frame of the
  record after the goal is frame 0; frame k afterwards is the k-th call of
  the record's per-frame handler and animation counter k.)
  - The per-frame handler of the record after the goal (type 0x08 and the
    like) is 0x086285E4. Its counter 0x03004CEC is incremented on every call
    and checked by the value before the increment (cleared at its start
    0x086285BC). Stage 0 moves to stage 1 when the previous value is 90 (the
    91st call). Stage 1 plays the result voice at previous value 0 (the
    92nd call), and at previous value 240 (**the 332nd call**) calls the
    routine that ends the screen, 0x0863DA0C → 0x08028F54.
  - 0x08028F54: fade +0x10 = 1 (end the screen when done), type 2, +0x0D and
    +0x0E = 2, brightness +0x0F = 0, BLDCNT = 0xFF, BLDY = 0. The fade
    routine 0x08028AC4 runs in V-blank (0x08000BC4) only while the main loop
    has set the end-of-frame mark 0x030027A8 (set to 0xFF by 0x080003E8) →
    once per main frame. Type 2 decreases +0x0E by 1 and, when it reaches 0,
    sets it back to 2 and raises the brightness by 1 → one step every two
    calls. On the 32nd call, when the brightness reaches 16, it stores the
    value of +0x10 in the mark that ends the screen, 0x030027B0
    (0x08028BD0).
  - The battle screen loop (0x080A3EFC– and others) waits in 0x080003E8 →
    race routine (0x08622E04) → … → finally checks 0x030027B0 with
    0x080004AC, in this order. → The fade starts on frame 332, and its calls
    1–32 run in the V-blanks that follow. The 32nd (fully black) is the
    V-blank after frame 363. After the race routine of frame 364 the mark is
    seen and the game moves to the result screen.
  - Animations after the goal: on Akina (0x51) and Irohazaka (0x6F), the
    per-frame routine always returns 1 (never ends). On Myogi (0x5B,
    0x08636284) and Akagi (0x65, 0x08635F50), it returns 1 while the
    animation counter is ≤ 389 (0x185) and 0 at 390 → on frame 390 the
    record is skipped and the next one (0xFF) follows. The start of the
    record (0x0862303C) also starts the animation (0x086230B8 → 0x08639814,
    counter 0), and from the next frame the animation (0x08639A1C) and then
    the record (0x086285E4) are called every frame, so the animation counter
    and the record's frame count stay in step. → Frames 365–389 are not
    used, and **the margin is exactly 26 frames**. If the change of screen
    came 26 frames later, the record would advance to 0xFF on frame 390, and
    since the code restarts from Akina's record list with 0x08623120(0),
    things would go wrong (a caution when changing the length of animations
    or waits). Slowdown that lengthens main frames does not change this,
    because the animation, the record and the screen fade all advance once
    per main frame.
  - The "Win" / "Lose" display (0x08635124; reads the result) appears at the
    start of the animation after the goal on Akina and Irohazaka (0x08635E14,
    0x086367B4; frame 0) and at frame 120 of the animation after the goal on
    Myogi and Akagi (when the animation counter is 0x78). All of these come
    after the goal processing.
- **Music after the goal.** Confirmed (static analysis). Not confirmed in an
  emulator. On Akina and Irohazaka, the game moves to the result screen
  right after the course music has faded out to volume 0 (in the same
  V-blank in which the screen becomes fully black). On Myogi and Akagi, it
  moves to the result screen before the fade-out starts (the course music
  plays at full volume until the screen is black and stops without a fade at
  the start of the result screen). In both cases, the start of the result
  screen (0x08540B10) stops all music players and plays song 9 (see
  [Screen modes](story.md#screen-modes)).
  - 0x08635124 puts the "Win" / "Lose" sprite in a free slot (0x030066F4 =
    0x080AF7F8; searches the first 16 slots and does not call it at once),
    and the routine table (0x0802F354 in the battle screen loop) runs it
    once per frame. On its first call it sets the counter +0x40 = 300, from
    the second call it decreases it by 1, and on the 301st call, when it
    reaches 0, it calls 0x08000A80(speed 4). The animation start frees the
    routine table (0x030066C4 = 0x0802F2B8) before placing the car sprites
    and calls the initialization last, so "Win" / "Lose" is added after the
    table has been freed and is not removed during the record after the
    goal.
  - Akina and Irohazaka: added on frame 0 and called for the first time in
    the same frame → the fade-out starts on frame 300. The sound fade
    advances once per V-blank (the V-blank handler calls SoundMain at
    0x08000E18 every time). Speed 4 is one step every 4 V-blanks, and the
    volume goes down from 0x101 by 0x10, so it reaches 0 on the 64th → the
    volume is 0 in the V-blank after frame 363, the same V-blank as the
    32nd step of the screen fade (in the same interrupt, the screen fade
    0x08000BC4 → SoundMain 0x08000E18). 300 + 64 = 364 and 332 + 32 = 364,
    so the sound and the picture fade out at the same time, probably by
    design (Speculative). Slowdown that lengthens main frames does not delay
    the sound, which advances by V-blank, so the volume reaches 0 at the
    same time as the black screen or earlier.
  - Myogi and Akagi: the first call is on frame 120, so the fade-out would
    start on frame 420, but the screen changes at the end of frame 364, so it
    never starts (56 remain on the counter at that point). The result screen
    initialization frees the routine table, so the fade-out does not start on
    the result screen either. Not listed as a bug (no actual effect, and
    intent or mistake cannot be decided).
  - The Free Battle (mode 24 → 28) and Link battle (mode 25 → 33) screens
    run in the same order (wait → race routine → routine table → … →
    0x080004AC) and their result screens go through the same 0x08540B10, so
    the same applies. Whether the communication routines of a Link battle
    (0x08556270 and others) lengthen main frames has not been checked (if
    they do, the sound simply ends first, as with slowdown).

### Conditions for moving to the next record

Status: Confirmed.

- The routine that moves to the next record, 0x08622E04 (every frame): if the
  record's animation number is not 0 and the per-frame animation routine
  0x08639A1C returns 0, it moves on without calling the record's per-frame
  handler. Otherwise it calls the record's per-frame handler and moves on
  when that returns 0.
- 0x08639A1C returns 1 only while both the animation frame routine
  0x08639634 and the animation's own per-frame routine return 1 (if bit 1 of
  [3] in the animation table is set, it sets 0x030068F8 = 1 and continues
  even after the end).
- The animation start 0x0863948C sets the end position 0x03006918 only for
  animations 7–0x21 (except 0x10). For the others it is 0, and 0x08639634
  always returns 1 → whether they end depends only on each animation's
  per-frame routine.
- Animation 0x10 ('7' '8' line selection, 'e' MAP display) never ends,
  because its per-frame routine (0x08632440) always returns 1. → These two
  records last until the record side returns 0 (see
  [Line selection](#line-selection) and
  ['e' (0x65): MAP display](data-structures.md#e-0x65-map-display)).

## Tuning points

Status: Confirmed.

0x08540C20 (ARM), 0x0853FEB0– (addition). Also confirmed in an emulator:
losing to Takumi gave +1000 (6650 → 7650).

```text
gain   = table 0x08540C4C[rival character ID][win ? 0 : 1]
points = min(points + gain, 999999)      // 0x03004A6C
```

| Character ID | Rival | Win | Loss |
| --- | --- | --- | --- |
| 0 | Koichiro Iketani (chapter 0) | 400 | 100 |
| 1 | Koichiro Iketani | 500 | 150 |
| 2, 3 | Takeshi Nakazato (chapter 5, start of chapter 6) | 600 | 200 |
| 4 | Takeshi Nakazato | 700 | 250 |
| 5 | Mako & Sayuki | 800 | 250 |
| 6 | Shingo Shoji | 800 | 250 |
| 7 | Keisuke Takahashi (chapter 12) | 900 | 300 |
| 8 | Keisuke Takahashi (chapters 13, 15) | 1000 | 400 |
| 9 | Keisuke Takahashi | 2000 | 650 |
| 10 | Kyoichi Sudo (chapters 19, 20) | 1500 | 500 |
| 11 | Kyoichi Sudo | 1500 | 500 |
| 12 | Ryosuke Takahashi | 3000 | 1000 |
| 13 | Takumi Fujiwara | 3000 | 1000 |
| 14 | Bunta Fujiwara | 500 | 50 |

- Against some rivals, a loss pays more than a win against Iketani (for
  example, losing to Ryosuke or Takumi gives 1000, beating Iketani 500).

## Player level

Status: Confirmed.

0x08540B98 (ARM). Also confirmed in an emulator: the level changes after a
story battle.

```text
level += table 0x08540C00[rival character ID][win ? 0 : 1]
         + (experience remainder 0x03004630 >> 8)
level = min(level, 120)                  // 0x03004600
max spirit = 10000 + 200 * level         // 0x080A4E34; 34000 at most
```

- Main increases (win / loss): Iketani 3 / 1 (ID 0 in chapter 0: 2 / 1),
  Nakazato 5 / 2 (IDs 2 and 3 in chapters 5 and 6: 4 / 2), Mako & Sayuki
  and Shingo 6 / 3, Keisuke 10 / 5, Sudo 9 / 4, Ryosuke and Takumi 12 / 6,
  Bunta 5 / 1.
- The routine that adds to the experience remainder (0x0809D238) adds 0 in
  every branch, so it does nothing.
- **Nothing reads the level during a battle** (also confirmed in an
  emulator: with watchpoints and with static analysis). The level only
  affects the maximum spirit. No code matches "the higher the level, the
  slower the tires and brakes wear". More spirit makes commands succeed more
  often, so that statement probably describes this indirect effect
  (Speculative).
