# Known Bugs

Bugs, and possible bugs, in the code of the original game (ROM).

- Only bugs with an actual effect, or with a real possibility of one, are
  listed here. Things that cannot happen, things whose intent only the
  developers could know, things with no effect and things that can be seen
  as balance decisions are described as facts in the related documents
  instead.
- The numbers are in the order of discovery and never change.
- Each entry follows this order: summary → mechanism → bug or intent →
  effect → what has not been confirmed.
- How to fix the bugs is not covered here.
- Status labels are explained in the [README](../README.md#status-labels).

## List

| No. | Bug (in brief) | Affects | Details |
| --- | --- | --- | --- |
| 1 | The cornering rating adjustment is not in the units of speed (it has almost no effect) | Both cars | [1](#1-the-cornering-rating-adjustment-is-not-in-the-units-of-speed), [Corner check](race-mechanics.md#corner-check) |
| 2 | Every braking section cancels the gap from before | Both cars | [2](#2-every-braking-section-cancels-the-gap), [Braking sections](race-mechanics.md#braking-sections) |
| 3 | Acceleration inside a corner has no cap (with a large gap, the front car approaches 300 km/h) | Both cars | [3](#3-acceleration-inside-a-corner-has-no-cap), [Corner segments](race-mechanics.md#corner-segments) |
| 4 | The rounding of positions inside a corner is biased and pulls the rear car forward | Both cars | [4](#4-biased-rounding-of-positions-inside-a-corner), same |
| 5 | The rival AI's check for worn tires and brakes confuses actual amounts with percentages | Rival only | [5](#5-unit-mix-up-in-the-rivals-tire-and-brake-check), [Rival AI](race-mechanics.md#rival-ai) |
| 6 | The rival's choice of corner technique uses an uninitialized variable to decide whether it is ahead or behind | Rival only | [6](#6-the-rivals-choice-of-corner-technique-ahead-or-behind), same |
| 7 | The reverse drift mark is set even for FF cars, and the pre-braking menu of the next corner switches to the reverse drift version | Player (when an FF car has learned the reverse drift) | [7](#7-the-reverse-drift-mark-is-set-even-for-ff-cars), [How the menus are built](race-mechanics.md#how-the-menus-are-built) |
| 8 | The "start from the beginning" initialization reads three places it should clear to 0 (the installed parts are not removed; the experience remainder is always 0, so that part has no effect) | Player (after finishing the game without ever saving and then choosing "start from the beginning") | [8](#8-the-start-from-the-beginning-initialization-reads-what-it-should-clear), [New game initialization](story.md#new-game-initialization) |
| 9 | Stopping the BGM with script opcode 9 reads, instead of clearing, the record of the current song (the same song then does not play after the stop; no effect in normal play) | None (does not happen in normal play) | [9](#9-stopping-the-bgm-with-script-opcode-9-does-not-clear-the-current-song), [Routines that play and stop music](text-and-script.md#routines-that-play-and-stop-music) |
| 10 | The line moved by the line-cross attack is not kept within ±0x7F (the speed limit is off by up to about 0.6 km/h) | Both cars (when the line-cross attack is used) | [10](#10-the-line-moved-by-the-line-cross-attack-is-not-kept-within-0x7f), [Interaction with the pre-braking techniques](race-mechanics.md#interaction-with-the-pre-braking-techniques) |

---

## 1. The cornering rating adjustment is not in the units of speed

- Summary (Confirmed): the corner speed limit calculation (0x08628A28) adds
  the adjustment (S3 − 1000) ÷ 125. The speed limit is in units of × 1024,
  but the adjustment is not multiplied by 1024. For an AE86 it is about
  +19 / 92160, almost no effect.
- Bug or intent (Speculative): possibly a mix-up of units during development.
- Effect: differences in the cornering rating S3 (tire, suspension,
  lightness) hardly show in the corner speed limit.

## 2. Every braking section cancels the gap

- Summary (Confirmed): the braking section code (0x08629018) leaves "the
  difference from the front car" as the new position of the rear car. As a
  result, the gap is almost canceled every time a section begins (also
  confirmed in an emulator: on a working copy with a wider gap limit, −20
  cars → −1 car and +20 cars → +0.4 cars).
- Effect: the choice of braking and differences in the braking rating S2
  leave almost no trace in the result.
- When the lines differ (Confirmed (static analysis); not confirmed in an
  emulator): no block applies, so the rear car stays shifted forward by "the
  gap before the section", and gets ahead if its braking time is equal or
  shorter (this is why the line-cross attack works as a passing technique).
  The formula and rough values are in
  [When the lines differ](race-mechanics.md#when-the-lines-differ).
- Not confirmed: in an emulator (there are no race logs of the original
  game).

## 3. Acceleration inside a corner has no cap

- Summary (Confirmed): the corner code (0x08629494 / 0x08629690) has no cap
  on acceleration, which continues until the rear car has passed the corner
  segment. With a large gap the front car approaches 300 km/h, and rubber
  banding pulls the rear car along at that speed (it suddenly looks fast on
  screen).
- Effect: normally the gap limit (5 cars) is small, so it is hard to notice.
  The larger the gap, the higher the speed of the front car.

## 4. Biased rounding of positions inside a corner

- Summary (Confirmed): 0x08629494 / 0x08629690 store the position ÷ 1024
  rounded toward 0 and read it back × 1024. A rear car before the start of
  the segment (negative position) moves forward by 512 on average each time,
  and the front car moves back by 512 on average.
- Effect: this repeats hundreds of times per corner, so the larger the gap,
  the more the rear car is pulled forward.
- Location: the branches for rounding toward 0 are the `bge` at 0x0862964A,
  0x08629660, 0x086296B4 and 0x086296CA.

## 5. Unit mix-up in the rival's tire and brake check

- Summary (Confirmed): the rival's braking AI (0x08631960) and corner AI
  (0x08631AB0) are built to switch table columns when tire or brake is
  "below 60" or "below 30". However, the values compared (battle struct
  +0x10 / +0x14) are actual amounts (around 1000), not percentages, so the
  columns almost never switch.
- Bug or intent (Speculative): apparently confused with the percentages
  (runner struct +0x54 / +0x58).
- Effect: the columns for worn tires and brakes (part of the rival AI tables)
  are never used.

---

## 6. The rival's choice of corner technique (ahead or behind)

- The author treats this as **a possible bug**. That it is an intentional
  balance decision cannot be ruled out.
- Static analysis only. Not confirmed in an emulator.

### 6.1 Summary

1. The rival CPU chooses its corner technique from three tables: "ahead",
   "side by side" and "behind". Confirmed.
2. Where it decides "ahead or behind", it reads **a variable that has not been
   set yet** instead of the gap. Confirmed.
3. By chance, that variable holds a leftover of the button input code, and
   its value is **always negative**. Confirmed (conditions in 6.4).
4. As a result, **when the cars are one car length or more apart, the
   "behind" table is always used, whether the rival is ahead or behind**.
   The "ahead" table is never used. Confirmed (the direction of the tables is
   Speculative).
5. Compared with a correct choice, Keisuke (early to middle story) and
   Ryosuke become tougher when they get ahead, and Nakazato drives more
   defensively. Speculative.

### 6.2 Mechanism

Status: Confirmed.

- The routine that chooses the corner technique: 0x08631AB0. The table rows
  are "course × 12 + corner" × 36 rows (3 kinds of order × 4 speed levels ×
  3 tire levels). Each row has three techniques, and one is chosen by a
  weighted random number (0x086318C0).
- The gap: the rival's battle struct +0x39 (0x08629A34 stores "own position −
  rival's position" in half-car units; negative = behind).
- How it chooses (0x08631AC4–):
  - If |gap| is 1 or less in half-car units (less than one car), the side by
    side row (row 1).
  - Otherwise, row 2 if `[r7+0x14]` (an uninitialized variable; `ldr r0,[r7,
    #0x14]` at 0x08631AE0) is negative, and row 0 if not. The code is "1 if x
    is negative, otherwise −1" plus 1, and x is this variable itself instead
    of the gap.
- The value of the variable:
  - The per-frame battle flow (the battle screen loop 0x080A3EFC /
    0x080A41AC, which pushes nothing on the stack): the wait routine
    0x080003E8 → 0x080A5030 → course records 0x08622E04 (after 0x08629D54
    draws the gauges, it calls the per-frame handlers of records G–L through
    0x0863D66C, which is only `bx r1`) → 0x08631AB0. No code writes to this
    slot (0x3C below the depth of the loop).
  - The V-blank interrupt that arrives during the wait uses the same stack
    as the game. The sound driver it calls last (0x0863B324) pushes r4 at
    its entry, and that lands exactly in this slot.
  - At that moment r4 holds "0xFFFF0000 + newly pressed buttons", left by the
    key input routine just before (0x08026E54). The upper 16 bits are always
    0xFFFF, so it is always negative. Between 0x08000E18 → 0x0863DA70 →
    0x0863C04C → 0x0863B324 in the V-blank handler (up to 0x0863B336), no
    instruction changes r4.
  - The slot where the value remains is **0x03007EC4** (0x3C below the
    loop's sp 0x03007F00). Confirmed (static analysis). The detailed flow is
    in [Stack and interrupts](ram-map.md#stack-and-interrupts).

### 6.3 Bug or intent

**Reasons to consider it a bug**

1. It reads before writing (Confirmed): reading a variable before it is set
   is a typical coding mistake. A design that relies on leftovers is not
   normal.
2. The form of the mistake (Speculative): the line just above checks the
   gap, so the intent reads as "if the gap is negative…". If so, row 0 = ahead
   and row 2 = behind.
3. A table that is never used has been filled in (Confirmed): the "ahead"
   rows have contents different from "behind" (52 rows for Nakazato, 64 for
   Keisuke and so on; see 6.5). There would be no need to make them if they
   were never meant to be used.
4. The source of the value has nothing to do with it (Confirmed): the value
   is left by the button input and the music code and has nothing to do with
   cornering decisions.
5. A routine of the same design elsewhere is correct (Confirmed): the braking
   choice (0x08631960) uses the same gap value and switches correctly between
   the ahead and behind tables.

**Evidence for the direction of the tables (row 0 = ahead)** (Speculative,
with strong evidence; cannot be decided in an emulator either)

- How the table is indexed (0x08631AB0) (Confirmed): row group = (x + 1). x is
  0 if |gap| ≤ 1 (side by side = group 1, rows 12–23), otherwise "1 if the
  uninitialized variable < 0, otherwise −1". → Which of group 0 (rows 0–11)
  and group 2 (rows 24–35) is "ahead" depends on which value was meant to be
  compared. Reading it as "1 if the gap (BS +0x39; negative = behind) < 0"
  gives behind = group 2 and ahead = group 0.
- The two correctly written choices in the same area both put "ahead" first
  (Confirmed):
  - Braking (0x08631960): gap ≥ 2 (ahead) is columns 0–11, ≤ −2 (behind)
    columns 12–23, ≤ −4 (far behind) columns 30–35, side by side columns
    24–29.
  - Line selection (0x08631770): 0 if the rival is one car length or more
    ahead, 0 if side by side, 1 and 2 when behind.
  - → It is natural to read the author's convention as "0 = ahead".
- The contents of the braking tables also follow the meaning of ahead and
  behind (Confirmed): 5 (brake later than the rival) and 8 (line-cross
  attack, a technique for passing from behind) appear only in the "behind"
  and "far behind" columns for every character (IDs 1–14; for example, in
  Nakazato's ID 4, 5 is 92% of the behind columns and 0% of the ahead
  columns).
- Among the characters whose corner tables differ between groups 0 and 2,
  Keisuke in chapter 12 (ID 7; a scene where the rival leaves first and
  stays ahead) has drifts mainly in group 0 (braking drift 47%,
  zero-countersteer 12%; group 2 has in to out 50%, braking drift 20%). Group
  0 is filled in for a character in a scene where he mostly runs ahead →
  consistent with group 0 = ahead (Speculative).
- Why an emulator cannot decide it either: because of this bug, group 0 is
  never chosen in the game (one car length or more apart always gives group
  2). Even racing with the bug fixed would not tell which direction the
  developers intended.

**The possibility of an intentional decision**

- The author does not rule it out.
- However, if the choice was not meant to depend on ahead or behind, pointing
  directly at the "behind" table would have been enough. There is no apparent
  reason to read an unset variable on purpose.

**Why it went unnoticed (Speculative)**

- The result is the same every time, so the behavior does not look unstable.
- The "behind" table also contains ordinary techniques, so the rival never
  stalls or uses strange techniques.
- The same routine also has bug 5, so this part was apparently not checked
  much.

### 6.4 When this conclusion holds

- Story (screen mode 1) and Free Battle (mode 24). Confirmed.
- When it does not hold:
  - When a frame's processing is not finished in time (slowdown; the
    interrupt arrives at a different depth)
  - In the frame where the game resumes from the START pause
  - Screen mode 25 (Link battle): the rival AI (0x08631AB0) is not called; the
    game waits for the connected opponent's choice (0x0863D9FC), so this bug
    does not apply. Confirmed (see
    [Code that branches on character ID 15](data-structures.md#code-that-branches-on-character-id-15))

### 6.5 Effect (compared with a correct choice)

Status: Speculative (the direction of the tables). The contents of the tables
are Confirmed.

- Only the choice of corner technique "when the rival is one car length or
  more ahead" differs. Side by side, rival behind, the braking choice and the
  player are unaffected.
- Rough frequency (Speculative: from the author's race logs): in 47 races
  (540 corners), the rival was one car length or more ahead after braking in
  282 cases (about 52%).
- Number of rows where row 0 and row 2 differ (out of 48 corners × 4 speed
  levels = 192 rows; the tire level is always 0 because of bug 5):

| Character ID | Character | Row 0 ≠ row 2 | Chosen in row 0 (meant for ahead) → now (row 2) |
| --- | --- | --- | --- |
| 0, 1 | Iketani | 0, 1 | Handbrake → in to out (1 row) |
| 2, 3, 4 | Nakazato | 0, 0, 52 | Late turn-in → in to out (44), close the inside line (8) |
| 5 | Mako & Sayuki | 2 | Zero-countersteer, reverse drift → in to out, braking drift |
| 6 | Shingo | 0 | – |
| 7, 8, 9 | Keisuke | 64, 22, 0 | Braking drift, zero-countersteer → in to out, late turn-in |
| 10, 11 | Sudo | 11, 47 | In to out, handbrake, zero-countersteer → braking drift, handbrake, zero-countersteer |
| 12 | Ryosuke | 20 | Zero-countersteer, braking drift and others → gutter run (entry focus) and others |
| 13 | Takumi | 0 | – |
| 14 | Bunta | 2 | Zero-countersteer → late turn-in |

- Differences in driving (averages over the rows where row 0 ≠ row 2: added
  speed limit, acceleration start, spirit):

| Rival (situation) | Now (row 2) | Row 0 | Difference in driving |
| --- | --- | --- | --- |
| Keisuke ID 7 (chapter 12) | +0.5, 74%, 200 | +5.6, 56%, 1797 | Gets away faster once ahead. Uses more spirit |
| Keisuke ID 8 (chapters 13, 15; phone and challenges before chapter 19) | +0.1, 67%, 200 | +6.0, 57%, 1750 | Same |
| Nakazato ID 4 (chapter 18; phone, challenges, Free Battle) | 0, 64%, 200 | +2.0, 100% (no acceleration), 200 | Fewer overspeeds, but slower exits |
| Sudo ID 10 (chapters 19, 20) | +4.0, 75%, 1023 | +3.6, 58%, 1718 | Faster exits when ahead |
| Sudo ID 11 (phone, challenges, Free Battle) | +5.3, 62%, 1580 | +2.9, 63%, 953 | Slightly more cautious when ahead |
| Ryosuke ID 12 (chapter 24, Free Battle) | +3.0, 42%, 3265 (many gutter runs) | +4.5, 57%, 1708 | Steadier when ahead |
| Bunta | +2.2, 95% | +4.0, 53% | Only 1–2 rows; almost no change |
| Mako & Sayuki | +3.0, 61% | +5.5, 65% | Same |
| Iketani ID 1 | 0, 65% | +7, 65% | Same (1 row) |
| Takumi, Shingo, Nakazato (chapters 5, 6), Keisuke ID 9 | – | – | No change (the ahead and behind tables are the same) |

- If the direction of the tables (row 0 = ahead) were the other way round,
  the difference would appear "when the rival is behind" instead. The
  per-character differences would be the same.
- Nakazato's (ID 4) "close the inside line" (command 13) mostly results in
  "too slow" at the check, which cancels its effect (see
  [Line selection choice](race-mechanics.md#line-selection-choice)).

### 6.6 Not confirmed

- In an emulator (which table the rival chooses from when it is one car length
  or more ahead)
- The direction of the tables (row 0 = ahead): the evidence in 6.3 makes it
  more likely, but there is nothing decisive (an emulator cannot decide it
  either)

---

## 7. The reverse drift mark is set even for FF cars

- Static analysis only. Not confirmed in an emulator.
- Summary (Confirmed): the mark 0x03006058 "the previous corner was taken
  with a drift" is set without checking the drive type. Even with an FF car
  (EG-6), if the reverse drift (22) has been learned, the pre-braking menu of
  the next corner switches to the reverse drift version (only three braking
  choices). But the corner menu for FF cars never offers the reverse drift,
  so the only result is the switched menu.
- Mechanism (Confirmed):
  - The routine that sets the mark (start of record 'U', 0x08627414) sets it
    if the player's command is 16, 18, 19 or 20 (0x08627440–0x08627452).
    16 handbrake drift and 20 inertia drift are also used by FF cars.
  - The pre-braking menu (0x0862EC44), when the mark is set and 22 has been
    learned, becomes [1, 2, 5] / [1, 2, 7] without checking the drive type
    (8, 9, 10 and "don't use a driving technique" are not offered).
  - The corner driving technique menu (0x0862EEC0) does not check the mark in
    its FF branch, so 22 is not offered.
- Bug or intent (Speculative): most likely a bug (a missed check).
  1. The absence of the reverse drift for FF cars is by design (see "FF
     branches" in [How the menus are built](race-mechanics.md#how-the-menus-are-built)).
     If so, there is no reason to switch an FF car's menu to the reverse
     drift version.
  2. Only the corner menu checks the drive type. Apparently, when the FF
     branch was added, only the corner menu was changed and the mark and the
     pre-braking menu were forgotten.
  3. The commands that set the mark do not include the FF commands 21 and
     23. The code was written with only the FR drifts in mind.
- When it happens (Confirmed (static analysis)):
  - Not in the story (the EG-6 is never taught the reverse drift).
  - With the normal EG-6 in Free Battle, when it inherits the driving
    techniques of save data that has learned the reverse drift (the driving
    techniques of the normal cars are those of the data loaded last; see
    [Where the learned flags come from](race-mechanics.md#where-the-learned-flags-come-from)).
  - Screen mode 25 (Link battle): all driving techniques are learned
    (0x080A4228 sets 0x0300679C = 0xFFFFFFFF).
  - The development menu (after the new game script) also has an item that
    teaches everything, but it is not reached in normal play.
- Effect (Confirmed (static analysis)):
  - The only 'E' or 'F' corner where an FF car can use 16 or 20 is Irohazaka
    11 (type 0; 20 after throttle off).
  - Using the inertia drift there removes the pre-braking driving techniques
    (10 left-foot braking, 8 line-cross attack) at Irohazaka 12 (type 0).
  - The three braking choices are the same as the usual ones for type 0,
    [1, 2, 7] / [1, 2, 5]. Only the condition for offering 5 (brake later
    than the rival) differs (normally one car length or more behind; after
    the switch BS +0x39 < 1 and 0x03005F30 = 0). 0x03005F30 is "whether the
    two cars were side by side at the exit of the first corner of the
    S-bend", so the switched condition also means roughly "one car length or
    more behind" (when the two cars face diagonal directions, it can also
    hold with a gap of less than half a car; see
    [All menus](race-mechanics.md#all-menus)). The corner
    driving techniques are as usual.
  - → The actual effect is very small.
- Not confirmed: in an emulator.

## 8. The "start from the beginning" initialization reads what it should clear

- Static analysis only. Not confirmed in an emulator.
- Summary (Confirmed): choosing "start from the beginning" on the title menu
  (screen mode 8) calls the initialization 0x08556038 (0x08555920; it runs
  first whether or not there is save data). In it, 0x08556110, 0x08556114
  and 0x0855611C are `ldr r5, [r6], #4` (read) instead of
  `str r5, [r6], #4` (write 0).
  - The installed parts (0x030045D8–0x030045DF) and the experience remainder
    (0x03004630) are not cleared.
  - Right after it, at 0x08556120–, the Free Battle records of the saved car
    (0x03004958, 10 slots × 4 fields) are filled with r5 = the value of the
    experience remainder instead of 0.
- Bug or intent (Speculative, with strong evidence): a typo.
  1. Every surrounding instruction is `str r5, …` (r5 = 0), and only these
     three are `ldr`. In machine code they differ by one bit (the L bit;
     0xE4865004 and 0xE4965004), and in the source by one letter, LDR versus
     STR. Confirmed.
  2. The order of the initialization is the same as the layout of what is
     written to a save slot (0x0801B608–), with only 0x030067E0 (0x30 words)
     missing. Confirmed. It reads as a routine meant to "clear everything that
     is saved in a slot", which would include the installed parts and the
     experience remainder.
  3. It goes on to fill the next records with r5 without resetting it to 0
     (it reads as if written on the assumption that r5 was still 0). If the
     values were meant to be kept, those lines could simply have been left
     out. Filling the records with the experience remainder is hard to see as
     intentional.
  4. The other initializations that clear the same variables (0x0854D364–,
     0x08555F38–) clear them with `str`. Confirmed.
- The experience remainder is always 0 in normal play (Confirmed (static
  analysis)): the routine that adds to 0x03004630 (0x0809D238–0x0809D2A4)
  adds 0 in every branch (see
  [Player level](race-mechanics.md#player-level)). The only other writes are
  the level calculation (0x08540BC0; writes back 0x03004630 & 0xFF) and
  loading (0x0801BB00; restores the saved value = 0). → Not clearing the
  experience remainder and filling the records with it both result in 0,
  with no actual effect.
- When the effect appears (Confirmed (code flow)): the only actual effect is
  that the installed parts are not removed.
  - No effect after power-on or a soft reset (A + B + SELECT + START): the
    boot routine (0x08000280) clears IWRAM 0x03002080–0x03007EEF with
    0x0802604C, so the three variables are 0.
  - In the story, the only way back to the title without turning the power
    off is after the ending (screen mode 0 at 0x080A801C). The Free Battle
    and Link battle results and the screens inside the mode select (Option,
    Back Up, Link and others) also return to the mode select (mode 8). None
    of them clears RAM.
  - **When there is save data**: start from the beginning → 0x08556038 →
    confirmation screen (state 4, 0x085559DC– → state 5, 0x08555EC0–) →
    0x08555F38 clears the installed parts, and the full initialization
    0x0854D314 clears the records. → No effect.
  - **When there is no save data at all** (`[0x02032004] & 0xE` is 0): start
    from the beginning → only 0x08556038, then the main script (0x08555950–).
    Values from the previous game remain only when the player finished the
    game without ever saving and chose "start from the beginning" on the
    title after the ending (the save screen can be closed with B, going on to
    the garage without saving: 0x0801F194–). In that case the installed parts
    remain from the previous game (the purchased marks 0x03004818 become 0).
    - **From the first battle of the new game, the car races with the effects
      of the previous game's parts.** Confirmed (static analysis). The flow of
      chapter 0 (0x084F9C2C–) is name entry (opcode 10(7), 0x084F9D7C) → car
      selection (opcode 10(5), 0x084F9F54) → chapter map (opcode 10(3)) →
      evening (call 0x084D2E04) → opcode 68(0), opcode 33(0) → garage time
      (opcode 10(29), 0x084FB524; the save slot number is 0, so the auto save
      becomes the first save screen = mode 35) → the battle with Iketani
      (opcode 10(1) at 0x084FB710). The shop (opcode 10(31)) is not passed.
    - Instructions that use the installed parts 0x030045D8 (20 places).
      Writers: load 0x0801BAEC; the custom screen (0x08099980–0x08099C10,
      0x0809BE9C and others; on entry 0x08098E38 only copies them to
      0x030045E0 and 0x030045F8 without changing them); a purchase in the
      shop (0x08455DA0 → 0x0845A6D4; installs the bought part in its
      category; for categories 3 and 7, a nonzero value is XORed with the
      current one); the full initialization 0x0854D364; the "start from the
      beginning" confirmation 0x08555F38 (only when there is save data).
      Readers: save 0x0801B75C, the story battle setup 0x080A4D20, the
      tachometer before the start 0x0853AB1C and 0x0853AB7C.
    - With no save data at all, choosing LOAD in SAVE/LOAD in the garage
      only plays sound effect 3 (bits 1–3 of [0x02032004] are 0). After
      saving on the first save screen, loading is possible, but it reads the
      same values that were just saved. → Before the first battle, the
      installed parts change only if the player changes them on the custom
      screen.
    - How the effect is applied: the story battle setup (0x080A4CEC–) looks
      up the per-car part effect table (0x080A36B0 + car × 0x100) with the
      value of each category of the installed parts, and 0x080A4F8C stores
      the result in the player's runner. → The previous game's parts work
      with the effect table of the car chosen in chapter 0. The tachometer
      before the start also uses the faster rise and fall if bit 1 of byte
      0 of the parts (the complete engine) is set (see
      [Tachometer before the start](rom-map.md#tachometer-before-the-start)).
- Not confirmed: in an emulator (finish the game without ever saving, with an
  empty save; or write a non-zero value to 0x030045D8 in RAM on the title
  menu, choose "start from the beginning" and check the installed parts).

## 9. Stopping the BGM with script opcode 9 does not clear the current song

- Static analysis only. Not confirmed in an emulator.
- Summary (Confirmed): when script opcode 9 specifies song 0, 0x080004E0
  stops the BGM (0x08000528 → 0x0863DA34). The code that should then clear
  the record of the current song (0x030027B4) is
  `ldr r1,=0x030027B4; mov r0,#0; ldr r0,[r1]` (0x08000534–0x0800053C), an
  `ldr` (read) instead of an `str` (write). After the stop, the record still
  holds the previous song.
- Mechanism (Confirmed): the routines that play songs (0x080004E0,
  0x0800055C) do not restart a song that is the same as the recorded current
  song (`cmp` at 0x08000504). → If the script asks for "the same song as
  before the stop" after stopping, it is considered the same song and is not
  played, leaving silence.
- Bug or intent (Speculative, with strong evidence): a typo.
  1. It loads into r0 right after making 0 in r0 with `mov r0,#0`. It reads
     as if `str r0,[r1]`, which writes 0, was intended. In machine code they
     differ by one bit (the L bit; 0xE5910000 and 0xE5810000), and in the
     source by one letter, LDR versus STR. Confirmed. The same kind of typo
     as bug 8.
  2. The playing side of the same routine (0x0800050C) writes the record of
     the current song with `str r4,[r5]`. Confirmed.
  3. The other stop routines rewrite the record of the current song:
     0x080005D4 sets −1, and the BGM fade-outs (0x08000A18, 0x08000A80) set
     0. Confirmed.
- Effect (Confirmed (static analysis)): no effect in normal play. Song 0 is
  used in four places in the script (chapter 6, 0x0847A660, and chapter 12,
  0x084957F8, in the main story, and two places in the development script),
  and each goes straight into a battle with opcode 70(1). The battle setup
  (0x080A51A8; called by screen modes 1, 24 and 25) always plays the course
  music (0x080A5200), which rewrites the record of the current song.
- Not confirmed: in an emulator (it does not happen in normal play, so it
  cannot be checked without changing the script).

## 10. The line moved by the line-cross attack is not kept within ±0x7F

- Static analysis only. Not confirmed in an emulator.
- Summary (Confirmed (values)): at the start of the braking section
  (0x08624E10), a car that chose the line-cross attack (8; 30 in gentle
  corners) moves its own line to the rival's line ±0x76 (0x08625140–0x086251CC;
  the same whichever car chose it). The moved value is written to the line
  (BS +0x2C) and BS +0x30 without being kept within the line range (−127 to
  127 = ±0x7F).
  - The direction: +0x76 if the rival's line + 0x7F is 0x66 or less,
    otherwise −0x76. → The value goes out of range only when the rival's line
    is −24 to −10, and the car's own line then becomes −142 to −128 (it never
    goes out on the + side).
- Mechanism (Confirmed): the speed limit formula (0x08628A28; for 8 and 30
  it is recalculated with the new line) does not clamp line = BS +0x2C +
  0x7F to 0–255 either. line becomes −15 to −1, and the speed limit drops
  below the "slow side" (by at most (fast − slow) × 15 / 255 = about
  0.6 km/h). For a right corner line becomes 255 − line, so the limit rises
  above the "fast side" by at most about 0.6 km/h. Details in
  [Interaction with the pre-braking techniques](race-mechanics.md#interaction-with-the-pre-braking-techniques)
  and [Corner check](race-mechanics.md#corner-check).
- Bug or intent (Speculative): possibly a forgotten clamp.
  1. The line selection with the D-pad (records '7', '8') keeps the line
     within ±0x7F. Confirmed (see
     [Line selection](race-mechanics.md#line-selection)).
  2. It goes out of range only when the rival's line is within a narrow range,
     and the code just adds a fixed amount (±0x76), which reads as a
     forgotten range check.
- Effect (Confirmed (values)): very small. At the corner after a line-cross
  attack, the speed limit drops up to about 0.6 km/h below the slow side in a
  left corner and rises up to about 0.6 km/h above the fast side in a right
  corner. That no block applies (which makes the line-cross attack work as a
  passing technique) does not change even out of range (the difference stays
  0x76).
- What happens to the out-of-range line afterward (Confirmed): **it returns
  within ±127 on the first frame of corner segment 1. Until then it affects
  only the speed limit and the order decision, not the display or the next
  straight.**
  - The out-of-range value is in battle struct +0x2C (line) and +0x30 (its
    copy) from the start of the braking section (0x08624E10). The reads of
    +0x2C until segment 1, and how they treat it:
    - Speed limit 0x08628A28: used without clamping (the effect above).
    - Block in the braking section 0x08629018: the difference is 0x76, so no
      block applies in the first place (unchanged even out of range).
    - Order decision 0x086287C0 (used only when the positions are equal): it
      only compares sizes, so the result is the same as for −127.
    - The rival's corner AI 0x08631AB0 does not read the line.
    - Corner check 0x0862631C → 0x08629238: stores the current line at the
      start of the segment table (BS +0x5C), but keeps all of segments 0–4
      within ±127 (the final loop of 0x08629238).
  - Where +0x2C itself returns: on the first frame in which 0x086274F0
    calculates segment 1 in advance (0x08629690). It writes the line (−142)
    to runner +0x14 → animation frame 0x08639634 → 0x08637914 builds the
    displayed lateral position as "line + 0x7F" and clamps it to 0–255,
    0x08638084 → 0x08638008 clamp it to the edges of the road (shape table
    [0] − 52 to 0xFE minus that), and the end of 0x08638EB4 writes "lateral
    position − 0x7F" back to runner +0x14 → 0x08629690 reads it back into
    +0x2C (−127 or more) → after moving toward the target, it is kept within
    ±0x7F.
  - Display: the display of the braking section and the check scenes
    (0x08637914) also clamps the lateral position to 0–255, so the car is
    drawn at the edge of the road and never off it.
  - Next straight: the line leaving the corner is the target in the segment
    table (within ±127), so no out-of-range value remains. The same when the
    rival chooses the line-cross attack.
- Not confirmed: in an emulator.
