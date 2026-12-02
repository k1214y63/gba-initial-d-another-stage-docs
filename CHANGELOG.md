# Changelog

## 1.1

- Added `japanese/`: the original Japanese documents, from which the English
  documents are translated.
- Corrections:
  - The start countdown is "5, 4, 3, 2, 1, GO", not "3, 2, 1", and the scene
    waits until 0x0300464C becomes 1.
  - Every result screen (screen modes 23, 28 and 33) plays song 9; the story
    result screen was listed as not changing the song.
  - The goal on Myogi and Akagi is computed at 0x08636D88 (not around
    0x08637308), and it always comes at frame 220 of the animation.
  - Script opcode 16 takes person × 16, x, y, script (the order, including x
    and y, was reversed).
  - Scene tables 0x08645ED8 and 0x08645FA4 have 16 entries, not 7 and 4, and
    the scene lists are not read one byte per record.
  - The table at 0x08648B38 is m4a's song table and is not used by the game.
  - The "N cm gap!!" scene shows the car from behind (0xE50 + car); sprites
    0xF44, 0xF45, 0xFDA and 0xFDB are single-color shapes.
- Many items that were Speculative or Not investigated are now resolved,
  including: the "auto save complete" banner; the standard phone reply in
  the development menu; the fourth battle record field; the effect of bug 8
  from the first battle; Link battle races (what is exchanged, and how the
  two GBAs can compute different races); the exact timing of the goal, the
  change of screen and the music after the goal; how dialogue text is drawn;
  the name flip marks at 0x03004AA0; script opcodes 16, 18, 25, 34, 38 and
  51; the songs of chapters 16 and 21; the snow; the layout of the script
  state in SRAM; the IWRAM copies; the stack slot of bug 6 (0x03007EC4);
  all small sprite numbers 0x000–0xFFF; how scene numbers are read; the
  range of illustration tiles; the visible area of the course map screen;
  and the names of the sound driver (m4a) parts.

## 1.0

Initial release.

- Documents: ROM, RAM and SRAM maps, data structures, race mechanics, story
  and hidden characters, text, script and sound, graphics and sprites, known
  bugs, and a Japanese–English glossary.
- Data: car and part values (`data/cars.csv`, `data/parts.csv`).
- Tool: `tools/telemetry.lua`, a race status display for mGBA 0.10.
