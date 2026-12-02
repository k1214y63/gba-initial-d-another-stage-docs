# Story and Hidden Characters

Screen changes, the flow of a story day and the unlock conditions of the
hidden characters. Script opcodes are in
[text-and-script.md](text-and-script.md). Status labels are explained in the
[README](../README.md#status-labels).

In-game text is quoted in Japanese with an English translation.

## Screen modes

Status: Confirmed.

- The current screen mode is 0x030027AC. 0x080002E8 reads it and dispatches
  to the `b` instruction at 0x080002F8 + mode × 4 (44 screens, 0–0x2B).
- The next screen mode is usually stored at 0x03004A5C. The mark that ends
  the current screen is 0x030027B0 (set by 0x080004BC; each screen checks it
  with 0x080004AC and exits).

| Mode | Routine | Screen |
| --- | --- | --- |
| 0 | 0x080A52E4 | Title (song 1; 256-color image 0x080A6ADC). 0x080A5540– sets the next screen to mode 8 (mode select) or 0 |
| 1 | 0x080A3EB0 | Story battle. Goes to mode 23 when it ends |
| 2 | 0x0809D34C | Screen that runs the script (dialogue, events). When the script stops, goes to the mode in 0x030044EC (9 if 0) |
| 3 | 0x0845A814 | Chapter map (0x0845A910 points to the map routine 0x0862DC74. The background is drawn by 0x0809D62C with the number in 0x03004634) |
| 4 | 0x080004D4 | Not a screen but the function that plays the course music (song = course + 3) itself (returns with `bx lr`). Nothing requests it (Speculative: unused) |
| 5 | 0x08542700 | Story car selection (car selection set A. After opcode 10(5) in the main story at 0x084F9F54, the script branches to a scene for each car by 0x03004A20) |
| 6 | 0x0801F55C | Auto save (see [Garage time](#garage-time)) |
| 7 | 0x08550444 | Name entry (main story 0x084F9D7C; right before it 「悪い、名前なんだっけ？」 "Sorry, what was your name again?", right after it 「{name}です。」 "I'm {name}."). The screen uses the battle tiles (map 0x08550F54 drawn by 0x0854C5B8, 0x08550AA0 by 0x0802F550; palette 0x085506A0). Builds the name image at 0x02020000 |
| 8 | 0x08552F68 | **Mode select** (the title menu. Menu routine 0x085557C4, state table 0x085557CC, cursor 0x03004AC4; song 7). See [Mode select](#mode-select). B goes to mode 0 |
| 9 | 0x080A5670 | **GAME OVER**. If the last battle was won (0x03004648 = 1), goes to mode 40 (ending). Otherwise it plays song 10 (0x080A5698), shows the 256-color image 0x080A6F8E (30 × 20, palette 0x080A5734; the words "GAME OVER") and then goes to mode 2. Reached by script opcode 69 (0x030068B8 = 0, 0x030044EC = 9; two places in chapter 25, 0x084CD3C4 and 0x084CD3D8) and when mode 2 finds 0x030044EC = 0 after the script stops |
| 10, 35 | 0x0801BBE4 | Screen for choosing a save slot and saving (text "Data Save", "1 2 3", "Name", "Car"). **35 = the first save screen**: the same routine as 10; only the start differs. If 0x030027AC is not 10, 0x0801BCA8 draws the 30 × 20 map 0x0801BCEC on BG1 (0x0600F000) (a frame in battle tiles reading 「セーブエリアを選択してください。」 "Please choose a save area."), and 0x0801F15C sets the initial state to 12 (1 for 10). State 12 (0x0801F488) waits for A, B, SELECT or START, hides BG1 (bit 9 of DISPCNT) and goes to state 1 (the normal slot choice; B closes it). Mode 35 is entered only from mode 6 (auto save) when the save slot number 0x03004060 is 0 (after a new game, before any save or load). From SAVE/LOAD in the garage, mode 10 is used |
| 11 | 0x08096D48 | SAVE/LOAD in the garage (two choices; cursor 0x03004564) |
| 12, 38, 39 | 0x080AF898 | Load (a shared routine; 「データ1をロードします。」 "Loading data 1." and the like; 0x080AFE40, 0x080B02F4, 0x080B07A8). 12 is LOAD in the garage, 38 comes from the confirmation screen of "start from the beginning". **39 is the save slot choice for Free Battle**: if there is no save data it goes straight to mode 19 (Free Battle car selection), and after choosing and loading a save slot it also goes to mode 19 (0x080B13C4; for 12, mode 36 = the garage). B returns to mode 8 (36 for 12). Song 7 only for 39 |
| 13 | 0x08026ED8 | **Option** (routine 0x0802816C; song 7). Items: 「メッセージスピード」 message speed (fast, normal, slow), 「ボイスSE」 voice SE (ON, OFF), 「オートセーブ」 auto save (ON, OFF) and 「バックアップ」 backup. The values are save header +0x20–+0x22 ([sram-map.md](sram-map.md)). On leaving, it saves only the header and goes to mode 8 (0x080282FC) or, for backup, mode 14 (0x080282C4) |
| 14 | 0x0801F618 | **Back Up** (routine 0x08024FE4). Choose save slot 1–3 (Name and Car shown) and 「コピー」 copy (0x08025700: save slot 0x03004088 to 0x03004089), 「消去」 erase (0x080258A0: clear one save slot to 0) or 「初期化」 initialize (0x08025AC0–: the whole save). Every write stores the checksum and writes SRAM. Goes to mode 13 when done |
| 15 | 0x080979F4 | Phone (「携帯電話」 "cell phone" in the garage). Also leads to the battle record screen (mode 30; requested at 0x08097E04) |
| 16 | 0x08098DE4 | Custom (installing and removing parts) |
| 17 | 0x0809C094 | List of driving techniques (the screen reads 「ドライビングレベル」 "driving level") |
| 18 | 0x080AAB68 | Free Battle course selection (song 7). 0x080AAEB0 = the course cursor (called from one place, a conditional `b` at 0x080AAE84): right, R or SELECT (0x114 in 0x030044AE) goes to the next course, left or L (0x220) to the previous. It cycles through the four courses, skipping those whose unlock flag 0x03004058[course] is 0. Stores the course at 0x030047B8 and plays sound effect 1 when it changes. 0x080AAFA8, right after it, draws the image of each course (with a different table for the other side in mode 26, Link battles) |
| 19 | 0x0854D40C | Free Battle car selection (car selection set B; song 7) |
| 20 | 0x0854DCC4 | **Link battle car selection** (car selection set C; song 7). Confirming goes to mode 26 (0x0854E364; stores the car at 0x03004A20) |
| 21 | 0x0844E61C | **Link** (connecting the link cable. Routine 0x0844F26C; song 7. Text 「GBA専用通信ケーブルをつないで、電源を入れてください。」 "Connect the GBA link cable and turn the power on." and images for 1P and 2P). B goes to mode 8; when the data exchange is done, mode 20 (0x0844F3E4, 0x0844F460) |
| 22 | 0x084501A8 | Free Battle opponent selection |
| 23 | 0x0853BC24 | Story result screen (photo of the course and the records; song 9. First calls the result screen initialization 0x08540B10). Adds to the battle records, points and level (0x0853FDF8–) |
| 24 | 0x080A4190 | Free Battle battle. Goes to mode 28 when it ends |
| 25 | 0x080A4210 | **Link battle**. Exchanges the data of the two cars before the race (0x080A4290). Goes to mode 33 when it ends (0x080A4274) |
| 26 | 0x080AD5AC | **Link battle course selection** (`and #3`; 0x080AD818 and 0x080AD880 check that the received course is below 4; song 7). A or START goes to mode 25 (0x080AD6F8; the other path, 0x080AD8C4, also goes to 25), B to mode 20 (0x080AD720) |
| 27 | 0x084501A8 | The same routine as the Free Battle opponent selection (mode 22). On confirming, there is a branch that goes to mode 18 for 22 and to mode 26 otherwise (0x0845402C), but nothing (script or code) requests 27 (Speculative: unused) |
| 28 | 0x08540940 | Free Battle result screen (song 9; 0x08540B10). Adds to the battle records (0x085409DC–), saves (the save slot for a saved car, the header for a normal car; 0x08540950–) and goes to mode 8 |
| 29, 42 | 0x08540D28 | Entry of the garage time. Nothing requests 42; probably unused (Speculative) |
| 30 | 0x0854FAF0 | Screen that shows the story battle records of the slot in 0x03004A80 (0x08550318–; the background is a 256-color photo; see [256-color tile store](graphics.md#256-color-tile-store)). Entered from the phone; goes to mode 43 when done |
| 31 | 0x084542C4 | Shop |
| 32 | 0x080A3600 | **Dialogue screen with an illustration**. The same script screen as mode 2 (0x0809D34C), but BG1 is also shown (DISPCNT 0x1740; mode 2 uses 0x1540). The background is drawn with 13 rows only in this mode (`cmp #0x20` at 0x08001354, 0x08001460, 0x08001060). The script shows the image with opcodes 41 and 71 right after opcode 10(32) and returns with opcode 10(2) after the dialogue. Five places in the main story: chapter 5 (0x0846F9A4, 0x0846FF3C), chapter 6 (0x0847A5A4), chapter 12 (0x08495778) and chapter 19 (0x084B0F6C; the scene with Nakazato and Seiji). Five more in the development script. Goes to the mode in 0x030044EC when done |
| 33 | 0x08540074 | **Link battle result screen** (song 9; 0x08540B10. Reads SIOCNT 0x04000128; 0x08540180– adds to the battle record 0x03004A00). "Once more" goes to mode 20, quitting to mode 8. It sends the player's choice as 0x0C / 0x0D (0x085403D8–) and branches the same way on the value received from the other side (0x08540250–) |
| 34 | 0x0844F73C | **Link Error** (「通信エラーです。本体の電源、通信ケーブルの接続を確認してください。モードセレクト画面に戻ります。」 "Communication error. Check the power and the link cable connection. Returning to the mode select screen."). Routine 0x084500C4. Entered through 0x0800046C (jumped to by the Link routine 0x0844F568 and the communication routine 0x08556350; it resets the stack and sets mode 34). Goes to mode 8 when done |
| 36 | 0x0854E5C0 | Garage (song 11) |
| 37 | 0x080A365C | Ends the garage time |
| 40 | 0x080A7E28 | Ending (see [Ending](#ending); song 1). Goes to mode 0 when done (0x080A801C; RAM is not cleared) |
| 41 | 0x08540D6C | Rings a challenge call at once, without checking the challenger |
| 43 | 0x080979F4 | The same routine as the phone (mode 15). Used when returning from the battle record screen (mode 30), which is entered from the phone (0x0854FB58). **It skips the slide-in of the phone sprite**: the sprite motion (0x08097C4C–) normally waits for the fade to end (0x030044E4), subtracts the speed (+0x40) from x every frame while also subtracting 0x4000 from the speed, and stops at 152 when x reaches 152 (0x980000) or less (sliding in from the side). For 43 it places x = 152 at once and moves to the next state |

- Result screen initialization 0x08540B10 (called only by modes 23, 28 and
  33): 0x080A5188 (screen initialization; 0x0802F2DC frees all 19 slots of
  the routine table 0x03002080–) → 0x0863DAAC (stops all four music
  players) → 0x0800055C(9) (song 9). → Every result screen plays song 9, and
  the battle sprites ("Win", "Lose" and others) do not remain on the result
  screen.
- Where every one of the 44 screens (0–0x2B) leads is known. Script opcode 10
  requests 29 (70 places), 1 (28), 3 (21), 31 (12), 32 (10), 2 (6), 5 (2)
  and 7 (2).
- When 0x030027AC is 0x19 (25 = Link battle), the character ID used for the
  AI and the lines (0x03004F94) becomes 15 (the rival runner +0x04 is not set
  to 15), and the lines in battle become commentary (the ID 15 table). The
  rival AI is not called; the game waits for the connected opponent's choice
  (see [Tables by character ID](data-structures.md#tables-by-character-id)).
  All driving techniques are learned.

### Mode select

Status: Confirmed.

- The name comes from the text of the link error screen,
  「モードセレクト画面に戻ります。」 "Returning to the mode select screen."
  Destinations of the items (0x085558F8–; cursor 0x03004AC4):

| Item | Destination |
| --- | --- |
| 0 Story | Start of the story (see [New game initialization](#new-game-initialization). Initializes with 0x08556038 and sets the script to the new game, 0x0845A91C). If there is any save data, a confirmation screen (state 4); otherwise mode 2 |
| 1 Free Battle | Mode 39 (save slot choice for Free Battle). Clears the learned flags 0x0300679C to 0 |
| 2 Link | Mode 21 (0x0855599C) |
| 3 Option | Mode 13 |

- The background is a 256-color image for each item (see
  [256-color tile store](graphics.md#256-color-tile-store)). When the cursor is
  on Free Battle and the Free Battle unlock flags (0x03004058, 0x03004050,
  0x03004054) are all 0, the image reads
  「ストーリーモードで対戦した相手、走行したコースで遊べるようになります。」 "You can
  play against the opponents you raced and on the courses you drove in Story
  mode."

### Link battle screen flow

Status: Confirmed (static analysis). Not confirmed in an emulator.

- Link on the mode select → 21 (Link) → 20 (car selection set C) → 26
  (course selection) → 25 (battle) → 33 (result) → 20 (once more) or 8. On a
  link error, 34 (Link Error) → 8. Each destination was checked from the
  value stored in the next screen mode 0x03004A5C (table above).
- Evidence that these are the Link battle screens: the text on screens 21
  and 34 (link cable, communication error). 25 exchanges the data of the two
  cars before the race. 26 checks that the received course is below 4. 33
  reads SIOCNT and adds to the Link battle record (0x03004A00). In 25, the
  special handling of character ID 15 takes effect.
- The cursor of set C is 0–10 (8 normal cars and 3 saved cars). Whether a car
  can be chosen is decided at 0x0854CEAC (see
  [Car selection screen](graphics.md#car-selection-screen)).
- What is exchanged during the race (position and speed are not exchanged;
  each GBA computes the race with itself as the player) is in
  [Link battle races](race-mechanics.md#link-battle-races).

## Script and screen changes

Status: Confirmed.

- The script VM (0x0862D038) runs only while 0x030068B8 is −1. Opcode 10
  stores a value there (a screen mode number), which stops the script and
  moves to that screen.
  - When the script stops, 0x0862A4F8 calls the routine in 0x03006700
    (= 0x08029030; set by the initialization 0x08629EBC), which stores the
    number in 0x030044EC (= 0x030044D8 + 0x14) and starts a fade. For 0x29
    (41), it sets 0x03004A5C = 41 and sets the mark that ends the current
    screen.
  - Opcode 26: 0x030068B8 = 29, 0x03006790 = 0, 0x03004A10 = −1. Opcode 65:
    0x030068B8 = 2, 0x0300675C = 0. Opcode 64: sets 0x0300675C (the script
    run when the garage time ends). Opcode 55: 0x030068B8 = 0x29.
- Start of an event (0x0862A688)
  - If 0x03006718 (the slot chosen on the phone) is 0–7 (`cmp #7; bhi`,
    unsigned), 0x0862A5EC runs: if there is no appointment
    (0x030067B0 = −1) and that person has not been called today,
    0x03006790 = 0x03006770[slot] (the phone script registered by opcode 34),
    the bit is set in 0x030067A8 and 0x03006720 = 1. Otherwise the script for
    "a call that leads nowhere" runs (0x030067B4, set by opcode 72; in normal
    play 0x084D7D44 「ん、まてよ・・・」 "Hm, wait..."
    「今からなんの電話しようってんだ？／バカだな俺・・・。」 "What am I calling
    about now? How stupid of me..."), and 0x03006720 stays 0.
  - **0x03006720 = the mark "a person who can make an appointment was called
    from the phone screen".** It is read or written in only four places
    (cleared at 0x0862A028, cleared every time at the start of an event
    0x0862A690, set at 0x0862A648, read at 0x0862A530). When the script stops
    (0x0862A4F8), if the stop value is not 0x29, 0x03006720 = 1 and an
    appointment was made (0x030067B0 ≠ −1; set by opcode 68 in the phone
    script), it sets 0x03004A5C = 6 and ends the current screen at once →
    mode 6 (auto save; saves on the spot if ON) → mode 36 (garage). If no
    appointment was made (not reached, 19%, or declined), the normal stop
    (0x08029030: fade, then end the screen) leads to mode 36, stored earlier
    by the phone screen, without saving. → An appointment made on the phone
    is saved at once. Probably meant to prevent changing the appointment by
    resetting and trying again (Speculative) (challenge calls also go through
    the save, mode 29 → 6).
  - If 0x03006790 is not 0, that script runs (the current position is saved
    to 0x03006798 and restored by 0x0862A4F8 after it stops). When the player
    moves on without choosing a call (0x03006718 = −1), the challenger's
    script set by opcodes 39 and 25 runs here.
  - If 0x03006790 is 0, the previous screen was 29 and 0x0300675C is set,
    that script runs.
- Mode 2 sets 0x030027AC = 2, runs 0x0862A688 as its routine and waits until
  the script stops. The display is DISPCNT 0x1540 (BG0, BG2, OBJ; dialogue
  text is on BG0). Mode 2 is requested by opcode 65 (at the end of the
  end-of-day scripts and others) and by 0x0862A688 when 0x0300675C is not
  set. Both mean "return to the main script and continue".

## A day in the story

### Garage time

Status: Confirmed.

1. The script moves to the garage time with opcode 10(29) (just before
   that, opcode 39 draws a challenger).
2. **Mode 29** (0x08540D28): sets 0x03004A5C = 6. If 0x03004A10 is 0 or more
   (a challenger was chosen), it runs the challenge call screen (0x08541E4C)
   and then goes to mode 6. If −1, it goes to mode 6 at once.
3. **Mode 6** (0x0801F55C–0x0801F5E0): on entry it clears 0x03004A60 (the
   garage cursor) and 0x0300405C. If the auto save option is ON
   (0x030044CE = 0), bit 0 of [0x02032004] (SRAM usable) is set and the
   current save slot number 0x03004060 is not 0, it calls the save routine
   0x0801B528 directly, sets 0x0300405C = 1 and goes to mode 36. Otherwise
   it also goes straight to mode 36 (mode 35 if the number is 0). Either way
   it moves on at once, without waiting a frame. → **With auto save ON, the
   game saves automatically every time the garage time begins.** Auto save is
   OFF when the save has been initialized (see
   [Header](sram-map.md#header-shared-by-all-slots)).
   - **No confirmation screen appears.** Confirmed (static analysis). The
     save routine 0x0801B528 draws nothing: it lays out the RAM values in
     EWRAM 0x02030000–, copies the name image by DMA, runs 0x0801B50C (an
     8-word copy) and the checksum 0x0801B4C8, and writes SRAM with
     0x0863DA88 → Thumb 0x0863D630 (write 0x0863D55C and verify 0x0863D5CC,
     up to three times).
   - **The garage shows an "auto save complete" banner.** Confirmed (static
     analysis; checked by rendering). State 0 (0x0854F6D8) of the sprite
     routine 0x0854F6B8, placed by the garage initialization (0x0854E628),
     checks 0x0300405C. If it is 1, it waits for the fade to end
     (0x030044E4 = 0), clears 0x0300405C and shows sprite 0xFF9 (a green
     banner reading 「オートセーブ完了」 "Auto save complete"; 240 × 16
     pixels) at (120, 120), across the full width at screen y 112–127
     (state 3). If it is 0, the menu starts at once (state 1). State 3
     (0x0854F8A8) removes the banner and goes to state 1 after 118 frames
     (0x76; about 2 seconds) or when a button is pressed (0x030044AE not 0).
     While the banner is shown, the menu cannot be used, and the menu does
     not react in the frame in which a button removes the banner.
   - Only 0x0801F568, 0x0801F5B0 and 0x0854F6D8 read or write 0x0300405C.
     A manual save (mode 10) shows no banner.
   - 0x0300405C is set to 1 without checking the return value of the save
     routine (r4 = 1 on success). → Even if all three writes to SRAM fail
     verification, "Auto save complete" is shown. Confirmed (static
     analysis). (Mode 6 checks the SRAM-usable bit 0 first, so this normally
     does not happen.)
4. **Mode 36** (0x0854E5C0) = garage: shows the player's car and plays song
   11. Menu (cursor 0x03004A60, 0x0854F734–; the text
   「携帯電話・カスタム・ドラテク・SAVE/LOAD・EXIT」 "Cell phone, Custom, Driving
   techniques, SAVE/LOAD, EXIT" is in the background map 0x080993FC and
   others):

| Item | Destination |
| --- | --- |
| 0 Cell phone | Mode 15 |
| 1 Custom | Mode 16 (reads the installed parts 0x030045D8, the purchased marks 0x03004818, the part effects 0x080A36B0 and the player's runner 0x03004650. The screen shows 「最高出力 ○ PS」 "Max output ○ PS") |
| 2 Driving techniques | Mode 17 (reads the learned flags 0x0300679C and the level 0x03004600) |
| 3 SAVE/LOAD | Mode 11: [0] → mode 10 (save). [1] → mode 12 (load) if any of bits 1–3 of [0x02032004] (save slots 1–3 have data) is set, otherwise sound effect 3 (the cancel sound). B returns to the garage |
| 4 EXIT (also B) | Mode 37 |

5. **Mode 37** (0x080A365C): runs 0x0862A688 (0x03006718 = −1 and
   0x03006790 = 0, so the "end of the garage time" script in 0x0300675C
   runs) → goes to mode 2 + [0x030047B4].

- Mode 12 (0x080AF898) calls the load routine 0x0801B940 (reads the data
  from SRAM; 0x03004060 = save slot number + 1). It also sets 0x03004A50 =
  save slot number + 1 (the saved car in Free Battle). When coming from mode
  39, it plays song 7 and later goes to mode 19 (Free Battle car selection).

### Phone

Status: Confirmed.

- Phone screen (mode 15, ARM 0x08097DB0–): people already called today (bits
  in 0x030067A8) cannot be chosen (buzzer). Choosing a person sets
  0x030027AC = 29, 0x03004A5C = 0x24 (36) and 0x03006718 = slot, and goes to
  0x0862A688 (0x08097ED8).
- **Only one appointment can be made by phone per day.** Each person can be
  called only once a day.
- When an appointment is made on the phone, the auto save (mode 6) runs
  before returning to the garage (see 0x03006720 in
  [Script and screen changes](#script-and-screen-changes)).
- **The phone book lists only the people whose bit is set in 0x03006754**
  (0x08097AC4–0x08097BEC; bit 1 Iketani, 2 Nakazato, 3 Sudo, 4 Keisuke,
  6 Mako & Sayuki, 7 Shingo). Script opcode 24 (0x0862B4A0) sets the bit with
  the number from "person number → slot" (table 0x0863E88C). Opcode 24
  appears 30 times in the script (Nakazato 7, Shingo 6, Iketani 5, Sayuki 4,
  Keisuke 4, Sudo 4), always in a scene where the player is given that
  person's cell phone number.
- Phone scripts (0x084D61DC–0x084D7C70): opcode 29(100, 0x03004888) draws a
  random number 0–99 (0x0863D884 is an unsigned modulo). Above 80 (19%) the
  person cannot be reached (no opcode 68). Otherwise (81%) opcode 68 sets the
  opponent and the player chooses the course (two or three choices with no
  option to cancel; fixed to Akina for Iketani).
- Character IDs of the people on the phone: Nakazato 4, Sayuki 5, Sudo 11,
  Shingo 6, Iketani 1, Keisuke 8 (9 from chapter 19).
- Sounds of the phone screen: calling plays sound effect 8 (a looping sound;
  probably the sound while waiting for the person to answer, Speculative;
  played by sprite 0x08098638 and stopped by 0x080986F0).
- **The standard phone reply 0x0852AD50**: the initial value of 0x030067B4
  and of the per-slot phone scripts (0x03006770) [0]–[6] (new game
  initialization 0x0862A028). It contains placeholder texts that branch on the person
  being called (0x030067A4): 「相手が不明です。」 "Unknown person.",
  「拓海との電話」 "Call with Takumi", 「池谷との電話」 "Call with Iketani",
  「中里との電話」 "Call with Nakazato" … 「慎吾との電話」 "Call with Shingo"
  (8 people). In normal play the phone and challenge scripts are registered
  (0x084D5FDC) before the first garage time (chapter 1, 0x08460FB8) and
  0x030067B4 becomes 0x084D7D44, so it never appears. Confirmed (static
  analysis).
- How to make the standard reply appear with the development menu (see
  [Development menu](#development-menu)). Confirmed (static analysis). Not
  confirmed in an emulator.
  - 「フル装備」 "Full equipment" (0x0845AAEC–0x0845AC20: points + 50000 →
    opcode 10(7) name entry → 12 driving techniques → opcode 10(5) car
    selection → opcode 35(0–7) → opcode 10(31) shop → opcode 10(29) garage
    time → jump 0x0845A91C) passes neither the registration 0x084D5FDC nor
    opcodes 34, 38, 72 or 24. → When the garage time begins, 0x03006770 and
    0x030067B4 still hold the values from the script initialization. But the
    phone book 0x03006754 is 0 (both 0x085560B4 in "start from the
    beginning" and 0x0862A028 clear it), so the list of the phone screen
    (0x08097AC4–0x08097C10, count at +0x5C) is empty and 0x08097CA8 goes to
    state 9 (0x08097EF0; A, B or START plays sound effect 3 and returns to
    mode 36). → **"Full equipment" alone does not let the player make a
    call, so the standard reply does not appear.**
  - Use 「全携帯番号取得全技取得」 "Get all phone numbers and all
    techniques" on page 2 of the main menu first (opcode 24 adds six people
    to the phone book; nothing is registered), then enter the garage time
    with "Full equipment" and call someone. If there is no appointment
    (0x030067B0 = −1) and that person has not been called today,
    0x0862A5EC sets 0x03006790 = 0x03006770[slot] (= 0x0852AD50) and
    0x030067A4 = table 0x0863E648[slot] (slot → person number × 16). → The
    standard reply shows 「池谷との電話」 "Call with Iketani" (32),
    「中里との電話」 "Call with Nakazato" (128), 「須藤との電話」 "Call with
    Sudo" (96), 「啓介との電話」 "Call with Keisuke" (64) or 「沙雪との電話」
    "Call with Sayuki" (176) and ends with opcode 26. The same happens in the
    garage time after 「携帯電話テスト」 "Cell phone test" in the test menu
    (it only adds to the phone book with opcode 24 and sets a challenger
    with opcode 25; no opcode 34).
  - 「相手が不明です。」 "Unknown person.": when there is an appointment
    (0x030067B0 ≠ −1), 0x03006790 = 0x030067B4 (= 0x0852AD50) and
    0x030067A4 is not changed. 0x030067A4 is set only in the case above in
    0x0862A5EC and is 0 after the script initialization. The development
    "CPU battle" (0x0851F170–0x0851F28C: opcode 33, opcode 68, opcode 10(1))
    sets 0x030067B0 = slot with opcode 68 (table 0x0863E8AC: character ID →
    slot) and does not clear it with opcode 32. → After a CPU battle, a call
    made in the garage time with a filled phone book takes the 0x030067B4
    side, and if no call of the kind above has been made before,
    0x030067A4 = 0 gives "Unknown person.".
- **Slot 7 (Shingo) of the phone script table gets no initial value.**
  Confirmed (static analysis). 0x0862A028 stores 0x0852AD50 only in
  0x03006770 [0]–[6] (seven stores, 0x0862A0D0–0x0862A0F8) and not in [7]
  (0x0300678C; no instruction points to 0x0300678C directly). Shingo (person
  12) is slot 7 in table 0x0863E88C (person number → slot). The save and
  load of the script state (0x0862A260, 0x0862A3C0) copy all eight slots. In
  normal play the registration 0x084D5FDC sets [7] = 0x084D7570 before the
  first garage time, so there is no effect.
  - Calling Shingo through the development menu sets 0x03006790 = [7].
    After power-on (and after a soft reset) it is 0 because IWRAM is
    cleared (0x0802604C), so no script runs. With 0x03006790 = 0,
    0x030067AC (the value the script last stopped with) = 29 (opcode 10(29)
    of "Full equipment") and 0x0300675C = 0, 0x0862A688 calls 0x03006700
    (0x08029030) with value 2 and returns (no dialogue). Confirmed (static
    analysis). After that the game probably returns to mode 36 (garage),
    stored earlier by the phone screen (Speculative; the screen flow has not
    been traced to the end). After loading a save (RAM is kept even after
    returning to the title), [7] holds the value from that save.

### Challenge calls

Status: Confirmed.

- Draw: script opcode 39(50) (0x0862B840). It clears 0x03004A10, 0x03006790
  and 0x030067A8, and then, if there is no appointment, with 50% chance
  picks one of the people who have both a phone book bit (0x03006754; added
  by opcode 24) and a challenge script (registered by opcode 38). → Only
  people whose cell phone number the player knows make challenge calls. This
  happens just before the script moves to the garage time with opcode
  10(29).
- When the call comes: **right after the garage time begins** (mode 29),
  before the auto save (mode 6) and the garage screen (mode 36), and before
  the player can use the menu.
- Challenge call screen (0x08541E4C): over the garage car (0x0854E698) as the
  background, it shows the sprite of the caller (0x370 + 0x03004A10 − 1;
  0x08541CA4) and slides the screen in. It plays sound effect 7 (the phone
  ringing) and repeats showing the sprite for 60 frames and hiding it for 30
  (0x08541DAC; rings again every 1.5 seconds). A or START stops the sound
  (0x08000614) and runs the challenge script. **B does not close it**, so
  the call must be answered.
- Challenge scripts: menu item [0] 「バトルを受ける」 "Accept the battle" →
  opcode 68 (an appointment is made); [1] 「断る」 "Decline" → no opcode 68
  (the menu text was checked at 0x084D8AC4, 0x084DBB60, 0x084DDAD4,
  0x084E121C, 0x084E2DC0 and 0x084E5998). The final opcode 26 sets
  0x03004A10 = −1, so the phone does not ring twice on the same day. After
  accepting, choosing a person on the phone screen that day only gives the
  standard reply. The auto save right after includes the result of accepting
  or declining.
- **Shingo's forced challenge**: as long as the player does not know Shingo's
  cell phone number (0x03004874 = 0), Shingo himself makes challenge calls.
  1. Conditions (in 0x084D5FDC, which registers the phone and challenge
     scripts, 0x084D60F8–0x084D61C4): chapter 9 or later (0x03004838 ≥ 9),
     no challenger chosen for the day (0x03004A10 = −1), no opponent decided
     for the day (0x03006794 = 0) and the number not yet obtained
     (0x03004874 = 0). When all four hold and a random number 0–99 (opcode
     29, 0x03004888) is below 80 (80%), opcode 25 sets Shingo's challenge
     script 0x0848D4D8 and 0x03004864 = 1. In that case the normal challenge
     draw (opcode 39(50)) is not done. Otherwise (20%, or when the conditions
     do not hold), the normal draw follows.
  2. Challenge script 0x0848D4D8 (conversation with Shingo → menu
     0x0848E10C):
     - [0] Accept: opcode 68(6) (appointment with Shingo = character ID 6) →
       choose the course (two choices up to chapter 12, three from chapter
       13; 0, 1, 2 of opcode 33). Since 0x03004864 = 1, the conversation
       before the battle that day is the one for the forced challenge
       (0x0848D8B8–; branch at 0x0850D5EC), which clears 0x03004864 to 0.
     - [1] Decline (0x0848D7D8–): Shingo gives his number → opcode 24(192),
       the message 「『慎吾の携帯番号』を入手した」 "Got 'Shingo's cell phone
       number'", 0x03004874 = 1 and 0x03004864 = 0.
  3. After the first race with Shingo (0x0850EAE0–): if 0x03004870 is 0, it
     is set to 1 and the win scene (0x0850EBAC) or the loss scene
     (0x0850EED0) follows. In both, the player learns 21 and 23 with an EG-6,
     and gets the number if not yet obtained (opcode 24(192), the message,
     0x03004874 = 1). The same whether the race came from the forced
     challenge, a phone appointment or a normal challenge. Chapter 24 has a
     different flow (0x0850F3BC).
  4. Start of chapter 21 (0x084BAD88–): if the number has still not been
     obtained, Shingo gives it ("you didn't know my number, did you?";
     opcode 24(192), the message, 0x03004874 = 1). → The number is always
     obtained by the start of chapter 21 at the latest.
  - Once the number is obtained, the forced challenge stops, and Shingo
    enters the phone book and the normal challenge draw (50%).
  - Only the script reads and writes 0x03004874 (reads at 0x084D6164,
    0x0850EE18, 0x0850F144, 0x084BAE78; set to 1 at 0x0848D848, 0x0850EE80,
    0x0850F1B8, 0x084BAEE0). No ARM or Thumb code reads or writes it. All
    four places that set it to 1 are preceded by opcode 24(192) and the
    message (0x0848FAC8, 0x084BBC5C, 0x085196CC, 0x0851B17C).
- The call from Nakazato (only once): after making an appointment with
  Keisuke and choosing Akina or Myogi, if 0x03004868 is 0 (set to 1 here),
  script opcode 55 (0x084D6C34; mode 41) makes Nakazato call at once (script
  0x084A1898: the player learns the line-cross attack, and opcode 68(8)
  remakes the appointment with Keisuke).

## New game initialization

Status: Confirmed.

- **Boot and soft reset**: the boot routine at 0x08000280 calls 0x0802604C,
  which clears IWRAM 0x03002080–0x03007EEF (0x5E7 × 16 bytes) and VRAM. The
  soft reset (A + B + SELECT + START) is checked at the end of the per-frame
  wait routine 0x080003E8 (0x08000420–), which resets the stack and returns
  to 0x08000280. → After power-on and after a soft reset, all story
  variables are 0 (the screen mode too: 0 = title).
- **"Start from the beginning" on the mode select** (item 0 "Story" of mode
  8; menu state 3, 0x03004AC4 = 0; 0x08555918–):
  1. Calls the initialization 0x08556038 (clears what is stored in a save
     slot, in the order of the slot layout; 0x030067E0 is not included).
     Three instructions in it are mistyped, so it does not clear the installed
     parts and the experience remainder, and fills the Free Battle records of
     the saved car with the experience remainder. The experience remainder is
     always 0, so only the installed parts are actually affected: when there
     is no save data, the previous playthrough's parts take effect from the
     first battle of the new game (Iketani in chapter 0) (bug 8 in
     [known-bugs.md](known-bugs.md)).
  2. Script initialization (0x0862A029).
  3. If there is no save data (`[0x02032004] & 0xE` is 0), the main script
     starts directly (value 2 of opcode 10; 0x08555950–).
  4. If there is save data, a confirmation screen follows (state 4,
     0x085559DC– → state 5, 0x08555EC0–; cursor 0x03004AD0). On confirming,
     the purchased marks, the save slot number, points, level, 0x03004830
     and installed parts are cleared (0x08555EF8–0x08555F40), the full
     initialization 0x0854D314 and the script initialization run, and then
     the main script (mode 2) starts for cursor 0, or mode 38 (load
     confirmation) for 1.
- The full initialization 0x0854D314 clears: battle records (0x030048B8,
  0x03004958), points, level, 0x03004830, installed parts, 0x03004A90,
  0x03004AA0 × 8, the shop unlock marks, the phone book, 0x03006718,
  0x030067D0, 0x030068AC, 0x030067B0, the purchased marks, 0x030067E0 (0x30
  words) and the save slot number. Not the experience remainder 0x03004630.
  It is called only by the confirmation of "start from the beginning"
  (0x08555F54) and in two places of the car selection screens (0x0854D76C,
  0x0854DFB4).
- **Use on the car selection screens**: the Free Battle (mode 19,
  0x0854D484) and Link battle (mode 20, 0x0854DD28) car selections call
  0x0854CDF4 on entry. For each of save slots 1–3 that has data (bits 1–3 of
  [0x02032004]), 0x0854CDF4 loads it with 0x0801B940 and keeps the car
  (runner +0x10) and color (+0x40) at 0x03004A38 + number × 8 (to show the
  images of the saved cars). → After entering, RAM holds the contents of the
  last save slot loaded (story state, points, parts, battle records and so
  on).
  - Choosing a normal car (0x03004A2C = 0–7) (0x0854D734–, 0x0854DF80–) sets
    the color 0x03004A28 = 0 (mode 20 also sets the save slot number
    0x03004060 = 0 first), runs 0x0854D314 and plays sound effect 2. → The
    loaded contents are erased and the battle starts in a state that belongs
    to no save slot. The save slot number also becomes 0, so nothing
    afterwards writes to a save slot.
  - Choosing a saved car (8–10) loads that save slot again with 0x0801B940.
  - Only mode 20 backs up and restores slot 9 of the story records
    (0x03004948) around 0x0854CDF4 (see
    [Battle records](data-structures.md#battle-records)).
- Only 0x08556038 was meant to clear the experience remainder 0x03004630
  (and that is where the mistake is). However, the experience remainder is
  always 0 in normal play (every branch of the routine that adds to it adds
  0; see [Player level](race-mechanics.md#player-level)).
- Ways back to the title without turning the power off: after the ending
  (mode 0). After a Free Battle or Link battle result, and from the screens
  inside the mode select (Option and others; 0x08028304), the game returns
  to mode 8. None of these clears RAM.
- 0x030067E0–0x0300689F (48 words that are saved but never used) is cleared
  by the full initialization 0x0854D314 but not by 0x08556038. When there is
  no save data, 0x0854D314 is not run.
- The save screens (modes 10 and 35) can be closed with B, which goes on to
  the garage without saving (0x0801F194–). → The game can be finished
  without ever saving.

## Ending

Status: Confirmed.

- Mode 40 (0x080A7E28):
  1. `if (0x03004840 == 1) 0x030047D8 = 1` (Bunta; see
     [Bunta Fujiwara](#bunta-fujiwara)). In that case it then calls
     0x0801B528 with r4 = 3 to write only the header
     (0x080A7E28–0x080A7E44).
  2. If the last opponent was character ID 13 (Takumi), the player won
     (0x03004648 = 1), 0x030044CE = 0 and the current save slot number
     (0x03004060) is not 0: it backs up Takumi's battle record (the 16 bytes
     of slot 0), the tuning points (0x03004A6C) and the player level
     (0x03004600), loads that save slot again (0x0801B940), restores the
     values and saves (0x0801B528) (0x080A7E48–0x080A7EEC). → Probably meant
     to discard the progress after the last save and keep only the record,
     points and level of the final battle (Speculative).
  3. Ending image: switched by whether the total losses (+8) of the story
     records over 8 slots is 0 (0x080A7F78–0x080A7FB4).
  4. When it ends, screen mode 0 (title; 0x080A801C). RAM is not cleared.

## Chapter progression

Status: Confirmed.

- The chapter number is 0x03004838 (0–25). Chapter 0 is the first scene of a
  new game: the new game script sets 0 at 0x084F9C3C and the start of
  chapter 1 (0x08460168) sets 1.
- There are no chapters 10 and 14 (no place in the script stores 10 or 14 in
  0x03004838; every store in the script was checked). Chapter 21 is set at
  0x084BAD88.
- The five chapters called 「X　用バトル」 "X … battle" (chapters 4, 7, 9, 20
  and 23; the names in the chapter selection of the development menu) all
  jump back to the start of their own chapter from inside: they repeat until
  the player wins.
- Chapter map scenes: opcode 15 clears the places, opcode 16 registers places
  (up to 7; 0x03004EA0 + i × 0x14: [enabled, visited, x, y, place script]),
  and opcode 17 (0x0862DC1C) moves on "if every enabled place has been
  visited". The map screen (0x0862DC74) draws all enabled places but offers
  only the places with visited = 0 to the cursor (visited places are drawn
  but cannot be chosen). → **A chapter does not advance until every place
  has been visited.**
  - Opcode 16 (0x0862DE30): the entry index i is decided by the person number
    (table 0x0863F4FC[person number]). It stores [enabled = 1, visited = 0,
    x, y, script]. Opcode 15 (0x0862DDD0) clears enabled, visited and script
    of the 7 entries, and 0x0862DEA4 clears all 0x8C bytes.
  - **The visited mark is set the moment a place is chosen with A.** Cursor
    routine 0x0862DA04: up and left −1, down and right +1 (cycling within
    0x03004F30, the list of the places not yet visited; count 0x03004F54,
    cursor 0x03004F50; sound effect 1 when it moves). A (bit 0 of
    0x030044AE) sets the script position to +0x10 (place script) of the
    entry under the cursor (0x0862D120), immediately sets +0x04 (visited) =
    1 and closes the map with sound effect 2. Nothing closes it with B (the
    map stays open until a place is chosen).
  - Each place script ends with a jump back to the opcode 17 before the map
    (for example, jump(0x0847E4D4) at 0x0847E718 in chapter 8), so the mark
    stays regardless of the conversation or the menu choices.

### Chapter 0 (the first scene of a new game)

Status: Confirmed.

1. New game script (0x0845A91C → 0x084F9C2C): 0x03004838 = 0. After the first
   conversation (song 8; 0x084F9D20 「・・・と言うわけで、今日からここで働く・・・」
   "...and so, starting today, I work here..."), the player enters a name
   (opcode 10(7); 0x084F9D7C) and chooses a car (0x084F9F48 sets
   0x03004A20 = 0 → opcode 10(5); 0x084F9F84– branches to a conversation for
   each car, which rejoins at 0x084FA7F8).
2. The first map (opcode 10(3); three opcode 16 at 0x084FAA60–). After every
   place has been visited, 0x084FB1AC.
3. Iketani says 「じゃー、時間どおり秋名に来いよ。色々教えてやるからな。」 "Then
   come to Akina on time. I'll teach you all sorts of things." At 0x084FB500:
   opcode 68(0) (Iketani = character ID 0), opcode 33(0) (Akina), opcode
   64(0x0852B900) and opcode 10(29) (garage time).
4. After the garage time (0x084FB530–): at Akina, Iketani introduces Kenji,
   and Kenji says 「池谷、軽く（主人公）の実力をチェックしてた方がいいんじゃないか？」
   "Iketani, shouldn't we check what (the main character) can do?" → battle
   with opcode 10(1) (0x084FB710).
5. Whether the player wins (0x084FB75C–) or loses (0x084FB918–), the player
   learns driving technique 16 (handbrake drift) (0x084FB898, 0x084FBA70)
   and, after the garage time, goes to the start of chapter 1 (0x08460158).
   → The result of the chapter 0 battle does not change what follows.

### The fork in chapter 5

Status: Confirmed.

- Chapter 5 (0x0846ED00–): at 0x0846F864, opcode 68(2) (Nakazato = character
  ID 2) and opcode 33(0) (Akina) are set, and the garage time follows. Then
  the player meets Nakazato at Akina, and a menu appears (0x0846FC84;
  「バトルを申し込む／そのままやり過ごす」 "Challenge him / Let him pass").
  - [0] Challenge: battle (0x0846FEB8; a start where the player leaves
    first). A win leads to chapter 8 (0x0847E120; 0x08470288 sets
    0x03004844 = 1 just before), a loss to chapter 7 (0x0847CC10).
  - [1] Let him pass: chapter 6 (0x0847A510). After the conversation at the
    start of chapter 6 (「後ろから速いのが来る…！」 "Something fast is coming from
    behind...!", 「中里…！？まだ残ってたのか…！！」 "Nakazato...!? He was still
    here...!!", 「行ってみるか！！」 "Let's go!!") and an illustration (mode
    32), opcode 68(3) (Nakazato = character ID 3) is set at 0x0847A654 and
    opcode 70(1) starts the battle at once (a start where Nakazato leaves
    first). A win leads to chapter 8, a loss to chapter 7.
  - On every path, the player gets Nakazato's cell phone number (opcode
    24(128)) and goes on to the next chapter through a garage time (opcode
    10(29)).
- **The course of the chapter 6 battle is Akina** (from opcode 33(0) at
  0x0846F870 in chapter 5). The battle course is 0x03006758 (the battle
  setup 0x080A3EB0 copies it to 0x030047B8), which is written only by opcode
  33 (0x0862B6EC), the new game initialization (0x0862A028; 0) and the
  loading of the script state (0x0862A3D8). There is no opcode 33 between
  opcode 33(0) in chapter 5 and the chapter 6 battle (opcode 70(1) at
  0x0847A678) (in the garage time of chapter 5 there is an appointment, so
  the phone only gives the standard reply and the challenger draw fails; the
  narration at the end of the garage time, 0x0852B900, has no opcode 33
  either). The only exception is loading another save slot in the garage
  (the state is replaced by that save's). 0x03006710 is "the previous value"
  that the start of an event (0x0862A688) copies from 0x03006758, and it is
  not used for battles. The development items 「CPU中里（ゲリラ）」 "CPU
  Nakazato (guerrilla)" and 「中里ゲリラバトル」 "Nakazato guerrilla battle"
  also use Akina and character ID 3.
- Chapter 12 has the same form: opcode 68(7) (Keisuke = character ID 7) and
  opcode 33(2) (Akagi) at 0x084956A0. After the conversation
  (「速いのが来る・・・！！」 "Something fast is coming...!!", 「FCか！？FDか！？」
  "The FC!? The FD!?", 「くっそ、はえぇ！行くしかない・・・！！」 "Damn, it's fast!
  I have to go...!!"), opcode 70(1) (0x08495810) starts the battle (a start
  where Keisuke leaves first).

### Chapter 7 (the day repeated until Nakazato is beaten)

Status: Confirmed.

Its name in the development menu is 「CC中里　用バトル」.

1. Chapter = 7, song 8, morning conversation (0x084D2D9C, 0x084D2D24).
2. Map (four places: Itsuki, Iketani, the manager, Takumi). Itsuki, Iketani
   and Takumi have conversations only for chapter 7 (0x084EAFE4, 0x084EB2C8,
   0x084EB57C), each a driving hint chosen with opcode 73 so as not to
   repeat (suspension, tires, out-in-out, "late turn-in" and others; records
   at 0x0300484C, 0x03004848, 0x03004858). The manager has the normal
   conversation (0x084D2EB8 = small talk or the shop).
3. Evening (0x084D2E04, 0x084D2E40) → registration of the phone and
   challenge scripts and the challenger draw (0x084D5FDC) → garage time
   (narration at the end, 0x0852B800).
4. Night: if the appointment is with Nakazato (0x03006794 = 128), the battle
   with Nakazato (「待ってたぜ」 "I've been waiting"). Nakazato is character
   ID 4, and the course is chosen in the phone or challenge script (two
   choices, Akina or Myogi, before chapter 12). If the appointment is not
   with Nakazato, after the battle with that person (0x0850D4DC; no battle
   without an appointment), the game returns to the start of chapter 7 (the
   next day).
5. Beating Nakazato: his line (「明日中には走り屋仲間に負けの噂が広まって」 "by
   tomorrow the rumor of my loss will have spread among the street racers")
   → garage time → the hint conversation records are cleared (0x0845ACA8) →
   chapter 8. Losing: his line (「どうしたんだ、今日の走りは？」 "What's wrong with
   your driving today?") → garage time → start of chapter 7.

- → To leave chapter 7, the player must call Nakazato (reached 81% of the
  time) or accept Nakazato's challenge call (drawn 50%), and win.
- 0x0845ACA8, which clears the hint conversation records, runs when leaving
  chapter 7 with a win, but not when going from chapter 5 or 6 to chapter 8
  (it is also called from the entry of the development menu and from six
  places around chapters 4, 9, 15, 20 and 22).

### Chapter 8 (the race with Mako & Sayuki)

Status: Confirmed.

Its name in the development menu is 「DA真、沙バトル」.

1. Chapter = 8, morning conversation (0x084D2DD0), conversations with
   Itsuki, Iketani and Takumi (about beating Nakazato, and about the engine
   and a turbo for Takumi's AE86). **If 0x03004844 = 1 (Nakazato was beaten
   in chapter 5), the opening lines 「おまえ、中里に勝ったんだって！？」 "I hear you
   beat Nakazato!?", 「バトルを見てたって奴に聞いたんだ！！」 "I heard it from someone
   who saw the battle!!" and the reply are skipped** (0x0847E184).
   0x03004844 is read and written only in these two places (0x08470288,
   0x0847E184).
2. Map (four places):
   - Itsuki (Iketani also appears): explanation of left-foot braking →
     opcode 22(10) 「『左足ブレーキ』を覚えた」 "Learned 'left-foot braking'".
   - Iketani: two-choice menu (talk about the navigator seat / he turns you
     down because he is busy). Nothing is learned.
   - The manager: 「妙義の走り屋に勝ったんだってなぁ」 "I hear you beat the Myogi
     racers" → 0x084D3040 (unlocks the intake and exhaust category in the
     shop with opcode 35(2), then small talk or the shop).
   - Takumi: two-choice menu (talk about drifting / talk about turbos). In
     both, unless the car is the EG-6, opcode 22(19) 「『ゼロカウンタードリフト』を覚えた」
     "Learned 'zero-countersteer drift'". With the EG-6 (0x03004A20 = 7), the
     explanation and the learning are skipped (0x0847EB00, 0x0847EC44).
3. In the evening Nakazato calls: 「オレのダチで庄司慎吾って奴が／いるんだが、そいつの知り合いが／今日、妙義に来るんだ」 "There's a buddy of mine called Shingo
   Shoji, and some people he knows are coming to Myogi today" → opcode 68(5)
   (Mako & Sayuki) and opcode 33(1) (Myogi) → registration of the phone and
   challenge scripts and the draw (0x084D5FDC) → garage time (narration at
   the end, 0x0852B928).
4. Myogi at night: Nakazato introduces Shingo (Shingo: 「一度、オレとバトルしてみねーか？」
   "Want to race me sometime?"), and the player meets Sayuki and Mako →
   battle (opcode 10(1)).
5. A win gives Mako and Sayuki's cell phone number (opcode 24(176)) and the
   feint motion (opcode 22(9)) → garage time → **chapter 11** (0x08490450;
   chapters 9 and 10 are skipped). A loss also gives the number and the feint
   motion, then garage time → chapter 9 (0x0848AC80; 「DB真、沙　用バトル」).

### The end of chapter 25

Status: Confirmed.

- Winning the final battle shows
  「こうして俺は、『D』の3番目のドライバーとして選ばれた・・・。」 "And so I was chosen
  as the third driver of 'D'..." (0x084CD2FC; song 10), and opcode 69 enters
  the GAME OVER screen (mode 9). Since the player won, it goes on to the
  ending (mode 40, song 1).
- Losing: after GAME OVER via opcode 69 (song 10 and the "GAME OVER" image),
  the game returns to mode 2 and goes to 0x084CD3E4 (song 8, background 4;
  the manager says 「おまえとも今週いっぱいでお別れだな。」 "So this is your last
  week with us.").

## Bunta Fujiwara

### Unlock conditions

Status: Confirmed.

When both of the following are met, "Bunta Fujiwara (AE86, ★7)" is added to
the Free Battle opponents.

1. **In chapter 24 (after beating Keisuke Takahashi), talk to the manager at
   the gas station and choose 「世間話」 "small talk"**
   - The manager talks about Bunta, and at the end of the conversation the
     flag 0x03004840 becomes 1 (script 0x084C4CBC). The other choice,
     「パーツを手に入れる」 "Get parts", does not set the flag (it goes to the
     shop).
2. **Win the final battle of the story (chapter 25, against Takumi
   Fujiwara)**
   - In the ending after the win (mode 40: 0x080A7E28),
     `if (0x03004840 == 1) 0x030047D8 = 1`.
   - On the Free Battle opponent selection (0x08454260), only slot 8 (Bunta)
     checks 0x030047D8 to decide whether to show him.

- Also confirmed in an emulator (on a working copy): with save data where
  0x03004840 = 1, changing the result flag of the final battle to "win" in
  RAM and continuing changed 0x030047D8 from 0 to 1. In that state, the Free
  Battle opponent selection showed "Bunta Fujiwara" between Takumi and
  Shingo.
- There is no scene in the story where the player races Bunta. No battle
  opcode in the script uses Bunta (person number 224).
- In normal play, neither Bunta's face (224) nor his name tag appears in
  dialogue (no speaker opcode 7 uses person number 14). His face appears only
  in the development expression test (0x0851E498). The 「世間話」 in chapter 24
  (0x084C4BC0–) is a scene where the manager talks about Bunta. The only
  image of Bunta shown is his battle face in Free Battle (character ID 14,
  0x08001E20).

### Common theories

| Theory | Verdict |
| --- | --- |
| Theory A: "Beat Fujiwara after small talk with the manager" | **Correct.** 「世間話」 "small talk" is a choice in the conversation with the manager in chapter 24, and "beat Fujiwara" means winning the final battle against Takumi |
| Theory B: "Clear the story after beating Ryosuke" | **Wrong as a condition.** The result of the battle with Ryosuke is not checked anywhere. That the final battle must be won is correct |
| Theory C: "Win every battle (or lose at most once)" | **Wrong.** Whether every battle was won (whether the total losses against the 8 people is 0) only switches the ending image (0x080A7FB4) |

## Ryosuke Takahashi

### Condition for Free Battle

Status: Confirmed.

- He appears once the player has raced him at least once in the story
  (**win or lose**).
- The result screen routine (0x0853FD88) sets the opponent unlock flag
  `0x03004050[slot] = 1` before the branch on the result. The other
  opponents work the same way.

### Condition for racing him in the story

Status: Confirmed. Not confirmed in an emulator.

1. **Race Keisuke Takahashi in chapter 22**: a win brings Ryosuke on stage
   and leads to chapter 24; a loss leads to chapter 23.
2. **Chapter 23 (after losing to Keisuke)**: race Keisuke that day; chapter
   23 repeats until the player wins (`if ([0x03006794] == 64)` for the race
   with Keisuke). A win joins the winning flow of chapter 22.
   - The race with Keisuke happens when the player calls Keisuke and reaches
     him (81%; opcode 68(9) from chapter 19) or accepts Keisuke's challenge
     call. Racing anyone else repeats chapter 23.
3. **Chapter 24** (script 0x084C4DF8–): after the garage time,
   `if ([0x03006794] == 0)`, the event and the race with Ryosuke (then
   chapter 25, whatever the result). Otherwise, after the race with that
   person, the game goes to **chapter 25 without the race with Ryosuke**.
   - On entering chapter 24, 0x03006794 is 0 (after beating Keisuke in
     chapter 22 the game passes opcode 32 (0x084BCB84); a win in chapter 23
     takes the same path from 0x084BC6D4).
   - **In chapter 24, the race with Ryosuke happens if the player does
     neither of the following in the garage:**
     - Call Nakazato, Sayuki, Sudo, Shingo or Iketani and make an
       appointment (each is reached 81% of the time; once reached, the player
       only chooses the course, with no option to cancel).
     - Choose "Accept the battle" on a challenge call (it comes with 50%
       chance from one of the five above who is registered as a challenger).
   - Things that do not matter: calling Keisuke (only a conversation in
     chapter 24), calls that do not reach anyone, and declining a challenge.
- **This is the only time the player can race Ryosuke in the story** (opcode
  68(12), which makes Ryosuke the opponent, appears in the whole ROM only at
  0x084C4F6C; 160 (Ryosuke) is not an argument of opcodes 24, 25, 31, 34 or 38
  either).

Script flow of chapter 24:

1. call 0x084D5FDC: registers the challenge scripts (opcode 38) and the phone
   scripts (opcode 34) for six people: Nakazato, Keisuke, Sayuki, Sudo,
   Shingo and Iketani. If Shingo's forced challenge does not trigger, opcode
   39(50).
2. Opcode 38(0, 64): removes Keisuke's challenge script. Opcode 39(50)
   (0x084C4E24): challenger draw (this overwrites the draw in step 1 and
   Shingo's forced challenge).
3. Opcode 34(0x084D7054, 64): replaces Keisuke's phone script with the one
   for chapter 24. 0x084D7054 is only a conversation (opcodes 7, 1, 40, 26; no
   opcode 68).
4. Opcode 64(0x084C4E90), opcode 10(29): to the garage time.
5. End of the garage time (0x084C4E90): narration for each appointment
   (0x0852B900–) → opcode 65.
6. Main script (0x084C4E54–): `if ([0x03006794] == 0) goto 0x084C4F6C`.
   - 0: opcode 68(12) = Ryosuke, opcode 33(2) = Akagi → battle (opcode
     10(1)). After a win (0x084C5324–) or a loss (0x084C542C–), opcode
     64(0x0852B8D8), opcode 10(29) and opcode 32, then chapter 25
     (0x084CC994).
   - Not 0: call 0x0850D4DC (branches by 0x03006794 to the battle script for
     Nakazato, Sayuki, Sudo, Keisuke, Iketani or Shingo; at the end,
     0x0850D610 runs opcode 64(0x0852B8D8), opcode 10(29) and opcode 32) →
     chapter 25.

### Rumors

| Rumor | Verdict |
| --- | --- |
| "Challenge him many times and keep accepting challenges" | No check of a number of times was found |
| "Keep calling Keisuke and beating him" | Applies only after losing to Keisuke in chapter 22 (chapter 23) |

## Free Battle unlocks

Status: Confirmed.

- Opponents: the result screen routine (0x0853FD88) sets
  `0x03004050[slot] = 1` (whatever the result; one race is enough). Bunta
  uses 0x030047D8 (see [Bunta Fujiwara](#bunta-fujiwara)).
- Courses: the result routine (0x0853FDA0) sets `0x03004058[course] = 1`.
- Both are saved in the save header (shared by all save slots; see
  [sram-map.md](sram-map.md)).

## Flags and variables

| Address | Name (tentative) | Content | Status |
| --- | --- | --- | --- |
| 0x03004840 | f_bunta_smalltalk | 1 after "small talk" with the manager in chapter 24 | Confirmed |
| 0x030047D8 | f_fb_opp8_unlocked | Shows Bunta in Free Battle (shared by all save slots; saved in the header) | Confirmed |
| 0x03004050–0x03004057 | f_fb_opp_unlocked[8] | Shows the Free Battle opponents (slots 0–7: Takumi, Iketani, Nakazato, Sudo, Keisuke, Ryosuke, Mako & Sayuki, Shingo) | Confirmed |
| 0x03004058–0x0300405B | f_fb_course_unlocked[4] | Shows the Free Battle courses | Confirmed |
| 0x03004838 | chapter | Story chapter number (0–25; 0 = the first scene of a new game) | Confirmed |
| 0x03004648 | last_win | Result of the last battle (1 = win, 2 = loss; cleared by the battle setup) | Confirmed |
| 0x030068C4 | battle_result | Battle result code | Confirmed |
| 0x030048B8 + slot × 16 | rec[ ] | Story battle record for each opponent [battles, wins, losses, battles without a result] (the fourth is always 0 in the story; see [Battle records](data-structures.md#battle-records)) | Confirmed |
| 0x03006794 | called_person | Person number × 16 of the opponent decided for the day (0 = none). Set by opcode 68 (character ID → table 0x0863E8CA) and opcode 31, cleared by opcode 32. Set by a phone appointment, an accepted challenge and story battles. Saved (as part of the script state) | Confirmed |
| 0x03006754 | phonebook | Bits of the people in the phone book (whose cell phone numbers the player knows). Also the candidates for challenge calls (added by opcode 24) | Confirmed |
| 0x03004A10 | challenger | Person who makes a challenge call that day (−1 = none) | Confirmed |
| 0x030067B0 | promised_slot | Slot of the person with an appointment (−1 = none) | Confirmed |
| 0x030067A8 | called_today | Bits of the people called today | Confirmed |
| 0x03004874 | f_shingo_number | Mark that Shingo's cell phone number was obtained. While 0, from chapter 9 Shingo makes a challenge call 80% of the time (the forced challenge) | Confirmed |
| 0x03004864 | f_shingo_forced | Mark that Shingo's forced challenge call came. Set to 1 at 0x084D61C4; cleared on declining (0x0848D85C) and in the conversation before the battle (0x0848D95C). Decides whether the conversation before the battle is the one for the forced challenge (0x0850D5EC) | Confirmed |
| 0x03004870 | f_shingo_met | Mark that the player has raced Shingo. Decides whether to show the scene after the first battle (21, 23 and the number) (read at 0x0850EB04, set to 1 at 0x0850EB18) | Confirmed |
| 0x03004868 | f_nakazato_call | Limits Nakazato's call after an appointment with Keisuke to once | Confirmed |
| 0x0300679C | dratech_flags | Learned driving techniques (opcode 22 sets bit n) | Confirmed |
| 0x03006750 | shop_unlocked | Unlocks of each shop category (opcode 35) | Confirmed |
| 0x03004600 | player_level | Player level (max 120) | Confirmed |
| 0x03004A6C | tuning_points | Tuning points (max 999999) | Confirmed |
| 0x030045D8– | parts_installed[8] | Installed parts | Confirmed |

- 0x03006794 is read and written in six places: opcode 68 (0x0862B3D4; also
  sets 0x03006760 = character ID and 0x030067B0 = slot), opcode 31
  (0x0862B428; stores the value as it is; used only at 0x0851F50C and
  0x0851F6A0 in a block of the script that is never reached), opcode 32
  (0x0862B470; 0; also sets 0x030067B0 = −1 and 0x030067A8 = 0), the new
  game initialization (0x0862A028) and the saving and loading of the script
  state (0x0862A2F4, 0x0862A43C). No ARM code reads or writes it. Only the
  script's if_jump reads it (30 places). → In normal play, only opcode 68
  sets a value.

## Script not reached in normal play

Status: Confirmed.

### Unreached parts

- Method: the script area (0x0845A000–0x0852D000) was read as a sequence of
  opcodes (excluding the dialogue maps; 18,000 opcodes), and the following
  edges were followed from the entry points.
  - To the next opcode (except after jump (opcode 2) and ret (opcode 28);
    every other opcode was assumed to continue, which overestimates what is
    reached).
  - If a pushed value (opcode 0002) points to the start of an opcode, also to
    that place (this catches jump, if_jump, call, menu targets and the
    registration of phone, challenge and garage scripts all at once).
  - Entry points: in the whole ROM there are only two values outside the
    script that point to script opcodes: the new game 0x0845A91C
    (0x0862A114, 0x0863E4F0) and the standard phone reply 0x0852AD50
    (0x0862A168, 0x0863E544) (three more were found, but they are chance
    values inside image data; adding them as entry points gives the same
    result).
- Result: 1,754 opcodes are never reached, in only these three places.
  - 0x0845A928–0x0845ACA4 (144 opcodes): after the jump at the start of the
    new game script (0x0845A924 jumps to 0x084F9C2C). **The entry of the
    development menu** (below).
  - 0x0851D5B4–0x0851FCFB (1,608): the rest of the development menu (chapter
    selection, test menu, CPU battle). The dialogue map at 0x0851D4C0 ends
    exactly at 0x0851D5B3. 0x0851FCFC–0x0852AD4F holds the dialogue maps used
    by this block, followed directly by the standard phone reply 0x0852AD50.
  - jump(0x084B8E8C) at 0x084B90F4: the preceding 0x084B90E8 is also a jump
    to the same target, so it cannot be reached (a meaningless single
    opcode).
- Of the 3,072 dialogue maps, the reached script uses 2,884. **188 are used
  only by the unreached script** (0x0845AD24–0x0845AF0C and
  0x0851FCFC–0x0852AC5C). Of these, 24 have the same text in the main story
  and 164 have text not found in the main story (the development menu and
  tests, notices of new parts arriving, older versions of main story lines
  and so on).
- Every image shown by the development script (opcode 41) is also used in the
  main story (there are no images only for development).

### Development menu

- Controls: up and down choose an item, A confirms, **R goes to the next
  page and L to the previous page** (opcode 14).
- The entry (0x0845A928) calls 0x0845ACA8 (clears the six words of random
  conversation records 0x03004848–0x0300485C), shows background 17 with
  opcode 11(17) and then the first page of the main menu.

**Main menu (0x0845A940, 0x0845A974, 0x0845A9A8)**

| Page | Item | Target | Content |
| --- | --- | --- | --- |
| 1 | 最初から (From the beginning) | 0x084F9C2C | Start of the main story (chapter 0). The same as a normal new game |
| 1 | フル装備 (Full equipment) | 0x0845AAEC | +50000 points → name entry (screen mode 7) → all 12 driving techniques learned → car selection (screen mode 5) → all 8 shop categories unlocked → shop (mode 31) → garage time (mode 29; passes through the save on entry) → 0x0845A91C |
| 1 | バトル (Battle) | 0x0851F0D4 | The CPU battle menu (same as "CPU battle" on page 3) |
| 2 | 全携帯番号取得全技取得 (Get all phone numbers and all techniques) | 0x0845A9DC | All 12 driving techniques (8, 9, 10, 16, 18, 19, 20, 21, 22, 23, 25, 26) learned and six people in the phone book (opcode 24: Iketani 32, Nakazato 128, Sudo 96, Sayuki 176, Shingo 192, Keisuke 64) → 0x0845A91C |
| 2 | レベルMAX (Level MAX) | 0x0845AACC | Player level 0x03004600 = **99** → 0x0845A91C. The current level cap is 120 (the code does min(…, 120) on 0x03004600), so the cap during development was probably 99 (Speculative) |
| 2 | 全パーツ取得 (Get all parts) | 0x0845AC24 | All 8 shop categories unlocked (opcode 35(0–7)), +50000 points, shop (mode 31) → 0x0845A91C |
| 3 | テストメニューへ (To the test menu) | 0x0851D754 | Test menu |
| 3 | パート選択 (Part selection) | 0x0851D5B4 | Chapter selection |
| 3 | CPUバトル (CPU battle) | 0x0851F0D4 | CPU battle menu |

- R and L: page 1 R → 2, L → 3; page 2 R → 3, L → 1; page 3 R → 1, L → 2.
- "Full equipment" and "Get all parts" do not give parts; they unlock every
  shop category and give 50000 points. "All driving techniques" includes the
  FF-only 21 and 23 (in normal play only the EG-6 learns them). The phone
  book only gets its bits set; the challenge and phone scripts (opcodes 38,
  34) are not registered (for the standard reply that appears if a call is
  made in this state, see [Phone](#phone)).

**Part selection (8 pages, 0x0851D5B4–0x0851D74F)**: each target script sets
the chapter number (0x03004838) right after it, which identifies the chapter.

| Page | Item → chapter (target) |
| --- | --- |
| 1 | ABAプロローグ (Prologue) → chapter 0 (0x084F9C2C), BA京一登場・池谷バトル (Kyoichi appears, Iketani battle) → chapter 1 (0x08460158), BBハチロク負け (The 86 loses) → chapter 2 (0x08469658) |
| 2 | BCすごいぜ高橋兄弟 (The Takahashi brothers are amazing) → chapter 3 (0x0846CF14), BD池谷　用バトル → chapter 4 (0x0846D5E4), CA中里メインバトル (Nakazato main battle) → chapter 5 (0x0846ECF0) |
| 3 | CB中里サブバトル (Nakazato sub battle) → chapter 6 (0x0847A510), CC中里　用バトル → chapter 7 (0x0847CC10), DA真、沙バトル (Mako, Sayuki battle) → chapter 8 (0x0847E120) |
| 4 | DB真、沙　用バトル → chapter 9 (0x0848AC80), EA涼介登場 (Ryosuke appears) → chapter 11 (0x08490450), EB啓介ゲリラバトル (Keisuke guerrilla battle) → chapter 12 (0x08495054) |
| 5 | ECなつきバイト (Natsuki's part-time job) → chapter 13 (0x0849E118), EE啓介レクチャーバトル (Keisuke lecture battle) → chapter 15 (0x084A3A80), FA冬モノローグ (Winter monologue) → chapter 16 (0x084A66D0) |
| 6 | FBバレンタイン (Valentine) → chapter 17 (0x084A7024), GA慎吾事故る (Shingo crashes) → chapter 18 (0x084AB754), GB京一バトル (Kyoichi battle) → chapter 19 (0x084B0750) |
| 7 | GC京一　用バトル → chapter 20 (0x084B8E8C), HA啓介マジバトル (Keisuke serious battle) → chapter 22 (0x084BBE44), HB啓介　用バトル → chapter 23 (0x084C3948) |
| 8 | IA涼介マジバトル (Ryosuke serious battle) → chapter 24 (0x084C44AC), JA最終バトル (Final battle) → chapter 25 (0x084CC994), メインに戻る (Back to main) → 0x0845A91C |

- The first two letters are probably scene codes (A = prologue, B =
  chapters 1–4, C = chapters 5–7 … J = chapter 25) (Speculative). Some, such
  as ED and GD, are missing.
- The five 「X　用バトル」 items (chapters 4, 7, 9, 20, 23) are all chapters that
  jump back to their own start from inside (repeated until the player wins;
  chapters 7 and 23 are the chapters after a loss). The character before 用
  is the blank character code itself (0009/0009), so what it was is unknown
  (Not investigated; no way to decide).
- There are no items for chapters 10, 14 and 21.

**Test menu (6 pages, 0x0851D754–0x0851D88B)**

| Page | Item | Target | Content |
| --- | --- | --- | --- |
| 1 | 表情テスト (Expression test) | 0x0851DB7C | Background 17. Shows each person's faces in turn (「池谷笑・・・／あああ…」 "Iketani laughing... / aaah...", 「目パチ待ち」 "waiting for a blink"). Bunta and Seiji come last (see [Dialogue faces and name tags](graphics.md#dialogue-faces-and-name-tags)) |
| 1 | BGテスト (BG test) | 0x0851E7EC | Opcode 11(1)–(17): shows backgrounds 1–17 in turn |
| 1 | 携帯電話テスト (Cell phone test) | 0x0851D88C | For Nakazato, Iketani, Sudo, Keisuke, Sayuki and Shingo in turn: add to the phone book (opcode 24) → set the challenger and script (opcode 25) → a challenge call during the garage time (mode 29) (placeholder texts 「・・・」, 「池谷ですけど」 "It's Iketani", 「俺だ」 "It's me", 「啓介電話」 "Keisuke call", 「沙雪電話」 "Sayuki call", 「慎吾電話」 "Shingo call") → 「ガレージ抜け」 "leaving the garage" at the end of the garage time (registered with opcode 64, returned with opcode 65). For Iketani, 「もう一回かける。」 "Call once more." tests opcode 55 (ring the phone at once; 0x0851DAB4) with 「池谷二回目」 "Iketani, second time". 「真子電話」 "Mako call" (0x0851DB28) is not used |
| 2 | ガソリンスタンド (Gas station) | 0x0851E50C | A test of the chapter map (opcodes 15, 16 × 6, 17; mode 3). After visiting the six places Itsuki, Iketani, the manager, Natsuki, Takumi and Kenji: 「おつかれさまでーす。」 "Good work today!" |
| 2 | パーツショップ (Parts shop) | 0x0851E8C4 | For n = 0–7, the manager says "(part name) has arrived", opcode 35(n) unlocks category n and the shop (mode 31) opens. The order of the part names (brake kit, S tires, ultra-light titanium muffler, high-power turbine kit, complete engine, mechanical LSD, coilover kit, bucket seat; the second part of each category) matches the shop unlock bits (see [Shop stock](data-structures.md#shop-stock-unlocking-by-chapter)). The main story has no "has arrived" lines |
| 2 | 50000ポイント取得 (Get 50000 points) | 0x0851EA88 | +50000 points (opcode 50) |
| 3 | 京一登場 (Kyoichi appears) | 0x084604A8 | Jumps into the middle of chapter 1 (the main story script), which then continues |
| 3 | 中里登場 (Nakazato appears) | 0x0851EC48 | Mode 32 with illustrations (opcode 41 0x081A8D2E, opcode 71 0x081CE55E), opcodes 49 and 51 (the animation of Nakazato's R32) |
| 3 | 涼介登場 (Ryosuke appears) | 0x0851ECEC | Background 6, opcodes 57, 45, 46(2), 43, 44 (the animation of Ryosuke's FC3S) |
| 4 | 中里ゲリラバトル (Nakazato guerrilla battle) | 0x0851EAA0 | Text of the chapter 6 scene (main story 0x0847AD90–) → an immediate battle at Akina with character ID 3 (opcode 70(1)) |
| 4 | 啓介ゲリラバトル (Keisuke guerrilla battle) | 0x0851EB68 | Text of the chapter 12 scene (main story 0x084998A8–) → an immediate battle at Akagi with character ID 7 |
| 4 | 中里VS清次 (Nakazato VS Seiji) | 0x0851ED20 | The same flow as the scene with Nakazato and Seiji before the race with Sudo in chapter 19 (0x084B0F6C– inside 0x084B0DB4–; shows the same images 0x081BE57E and 0x081C0776 with opcode 41), with slightly different text (test: 「2台並んでゴールに入る・・・！！／どっちだ！？」 "Two cars side by side at the finish...!! Which one!?", 「引き分けか・・・！」 "A draw...!"; main story: 「2台並んでる！！／どっちだ！？」 "They're side by side!! Which one!?", 「引き分けか・・・！！」). Probably an older version of the main story (Speculative) |
| 5 | 雪 (Snow) | 0x0851EE1C | The scene with Keisuke and the snow in chapters 15–16 (main story 0x084A4850–, 0x084A6790). Snow opcodes 61, 62 and others |
| 5 | 風花 (Wind-blown snow) | 0x0851EF5C | The scene with Itsuki and the monologue in chapter 25 (main story 0x084CDEFC–, 0x084CF8B8–). Opcodes 66, 67 |
| 5 | 技取得テスト (Technique learning test) | 0x0851FB34 | Learn one driving technique, show 「『…』取得」 "Got '…'" and go to the garage time (mode 29), 12 times (in the order 16, 25, 18, 10, 19, 9, 21, 23, 26, 8, 20, 22; the main story says 「『…』を覚えた」 "Learned '…'") |
| 6 | ランダム会話 (Random conversation) | 0x0851F7CC | Opcode 73 picks one of 「1です」 "It's 1" – 「5です」 "It's 5" without repeats (record at 0x0300488C). 「囲外です」 when none is left |
| 6 | ランダム会話リセット (Random conversation reset) | 0x0851F920 | 0x0300488C = 0 |
| 6 | メインに戻る (Back to main) | 0x0845A91C | |

- After an item, almost all return to page 1 (0x0851D754) (only "Kyoichi
  appears" continues into the main story).
- **Mistakes in the R and L targets**: pages 1–4 have R → next and L →
  previous, but L on page 5 points to page 5 itself, and on page 6, R points
  to page 6 itself and L to page 1 (0x0851D824, 0x0851D858, 0x0851D754). →
  L does not go back from page 5, and R does not wrap from page 6 to page 1.
  Confirmed (values) / Speculative (that they are mistakes).
- Other texts not found in the main story: 「あ、藤原です。／よろしく。」 "Oh, I'm
  Fujiwara. Nice to meet you.", 「180SXに乗ってる健二だ。／若葉なのは池谷から聞いてるよ。」
  "I'm Kenji, I drive a 180SX. Iketani told me you're a beginner.",
  「あ～、早く夜にならねーかな。」 "Ah, I wish it were night already.",
  「今日も一日がんばったっす。」 "Another good day's work." and others. The cell
  phone test has 「CALLテストです。」 "This is a CALL test.", 「囲外です」 and 「0です」
  – 「5です」 and so on (「囲外です」 is written with the character 囲, but means
  圏外 "out of range"; see [Dialogue text](text-and-script.md#dialogue-text)).

**CPU battle (3 pages, 0x0851F0D4–0x0851F16F)**: each runs opcode 33
(course), opcode 68 (character ID) and opcode 10(1) (battle) and then returns
to page 1 of the CPU battle menu.

| Page | Item | Course | Character ID |
| --- | --- | --- | --- |
| 1 | CPU池谷（手ほどき） (CPU Iketani, lesson) | 0 Akina | 0 |
| 1 | CPU中里（秋名後追い） (CPU Nakazato, chasing at Akina) | 0 Akina | 2 |
| 1 | CPU中里（ゲリラ） (CPU Nakazato, guerrilla) | 0 Akina | 3 |
| 2 | CPU啓介（ゲリラ） (CPU Keisuke, guerrilla) | 2 Akagi | 7 |
| 2 | CPU啓介（レクチャー） (CPU Keisuke, lecture) | 1 Myogi | 8 |
| 2 | CPU京一（いろは後追い） (CPU Kyoichi, chasing at Iroha) | 3 Irohazaka | 10 |
| 3 | メインへ戻る (Back to main) | – | – (items 1 and 2 have target 0, so the cursor does not move) |

- These test directly the IDs used only in fixed story situations (0, 2, 3,
  7, 8, 10) in [Tables by character ID](data-structures.md#tables-by-character-id).
  "Chasing" corresponds to the start where the player leaves first (IDs 2,
  10), and "guerrilla" to the start where the rival leaves first (IDs 3, 7).

**Parts not reachable even from the menu** (not the target of a menu or of
any other opcode)

- 0x0851F290–0x0851F75B: a test of a day's flow (「ガソリンスタンド前／中／後」
  "before / during / after the gas station" → phone (opcode 34) and challenge
  (opcodes 38, 39) for Iketani and Nakazato → garage time → a battle if
  there is an appointment (「池谷バトル前セリフ」 "Iketani pre-battle lines" and
  so on). The only way out is a jump back to its own start). The two uses of
  opcode 31 (0x0851F50C, 0x0851F6A0) are in here.
- 0x0851F75C–0x0851F7CB: 「コール前」 "before the call" → call 「CALLテストです。」
  → 「コール後」 "after the call".
- 「0です」 at 0x0851F83C and 0x0851F940–0x0851FB33: an older version of the
  random conversation (a row of ifs on the value 0–5 of 0x0300488C showing
  「囲外です」, 「0です」 – 「5です」; opcode 30 adds 1).

### How to enter it

Status: Confirmed (static analysis). Not confirmed in an emulator.

- There is no way to enter it in the retail game, and no hidden command. The
  script position (0x030067D0) is written only by script opcodes (jump,
  call, ret, if, menu, opcode 73), registered scripts (phone, challenge,
  chapter map, end of the garage time), the new game (0x0862A028 stores
  0x0845A91C), saving and loading (0x0801B6E8, 0x0801BA78) and the
  initializations that clear it (0x0854D3B4, 0x085560D4). No value outside
  the script points to the development script (see
  [Unreached parts](#unreached-parts)).
- It can probably be entered by removing the jump at the start of the new
  game script (Speculative; not confirmed in an emulator): in a copy of the
  ROM, change `2C 9C 4F 08` at file offset 0x45A920–0x45A923 (the jump
  target 0x084F9C2C) to `28 A9 45 08` (0x0845A928), or change `02 00` at
  0x45A926–0x45A927 (opcode 2, jump) to `15 00` (opcode 21 = discard a value).
  Either way, "start from the beginning" shows the development menu, and the
  return target 0x0845A91C of "Back to main" and the like also becomes the
  development menu.
- Right after entering, the name and car are not decided yet (still as set by
  the new game initialization). "Full equipment" includes the name entry and
  the car selection, so it was probably meant to be used first
  (Speculative).
