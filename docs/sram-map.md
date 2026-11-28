# SRAM Map

Layout of the save data (32 KB of SRAM). While running, the game works on an
image of the SRAM in EWRAM at 0x02030000 (SRAM offset n = 0x02030000 + n).
Status labels are explained in the [README](../README.md#status-labels).

## Overview

Status: Confirmed.

- The save type is 32 KB SRAM (the ROM contains `SRAM_V112` at 0x08759CF4).
- Layout:

| Offset | Content |
| --- | --- |
| 0x0000–0x07FF | Header (shared by all slots) |
| 0x0800–0x0FFF | Save slot 1 |
| 0x1000–0x17FF | Save slot 2 |
| 0x1800–0x1FFF | Save slot 3 |
| 0x2000–0x2003 | Checksum (see [Checksum and the check at boot](#checksum-and-the-check-at-boot)). Nothing is written from 0x2004 on |

- In the author's save file (only a copy was read), the header holds values
  up to +0x1C8 and each slot up to +0x580.

## Header (shared by all slots)

| Offset | Content | Status |
| --- | --- | --- |
| 0x0000– | Signature `INITIAL-D Another Stage for GBA` (ROM 0x0801B25C) | Confirmed |
| +0x20 | Option: message speed (0x030044CC; 0 fast, 1 normal, 2 slow) | Confirmed |
| +0x21 | Option: voice SE (0x030044CD; 0 ON, 1 OFF) | Confirmed |
| +0x22 | Option: auto save (0x030044CE; 0 ON, 1 OFF) | Confirmed |
| +0x23 | 0x030044CF (not used) | Confirmed |
| +0x24–+0x2B | Free Battle opponent unlock flags (0x03004050[8]) | Confirmed |
| +0x2C | Free Battle course unlock flags (one word at 0x03004058) | Confirmed |
| +0x30 | Free Battle Bunta flag (0x030047D8) | Confirmed |
| +0x40 + car × 0x90 | Free Battle records for each normal car (8 cars, up to +0x4C0). Each car has 9 slots × 16 bytes: [battles, wins, losses, battles without a result]. Read at 0x08454100–. See [Battle records](data-structures.md#battle-records) | Confirmed |

- The three option bytes are read at boot (0x0801B460) and written by the
  header-only save (0x0801B554, 4 bytes). After initialization the values are
  normal, ON and OFF (auto save starts OFF). The author's save has
  `00 00 00 00` (fast, ON, ON). The screen for these settings is Option
  (screen mode 13; see [Screen modes](story.md#screen-modes)).
- The positions of the unlock flags were confirmed in the save and load
  routines (0x0801B5A8–, 0x0801B484–; 0x0801B494, 0x0801B4A0, 0x0801B598).

## Save slots 1–3

Each save slot starts with the signature and is 0x800 bytes long.

| Offset | Content | Status |
| --- | --- | --- |
| +0x000– | Signature | Confirmed |
| +0x020–+0x21F | **Image of the main character's name** (0x200 bytes, 4bpp. One character = 8 × 16 pixels = two tiles = 64 bytes; room for 8 characters. Nibble 1 is the background and 2 is the text, so the bytes are 0x11, 0x12, 0x21 and 0x22) | Confirmed |
| +0x220– | [0x03004A90 (length of the name), 0x03004A20 (car, +0x224), 0x03004A28 (color, +0x228), 0x0300679C (driving techniques, +0x22C), 0x03004AA0 × 8 (+0x230–), …] (0x0801B608–) | Confirmed |
| +0x250–+0x2EF | Story battle records (0x030048B8; 10 entries × 16 bytes, up to slot 9) | Confirmed |
| +0x2F0– | [0x03006750, 0x03006754, 0x03006718, 0x03004A6C, 0x03004600 (level, +0x300), 0x030067D0, 0x030068AC, 0x030067B0, 0x03004818 × 4, 0x030067E0 × 0x30 words, 0x03004830 × 2, 0x030045D8 × 2 (installed parts, +0x3E8), 0x03004630 (experience remainder, +0x3F0)] (0x0801B6AC–0x0801B778) | Confirmed |
| +0x300 | Player level | Confirmed |
| +0x3E8 | Installed parts (8 bytes) | Confirmed |
| +0x400–+0x49F | Free Battle records for the saved car (0x03004958; 10 entries × 16 bytes) | Confirmed |
| +0x4A0 | Driving technique flags (same value as +0x22C) | Confirmed |
| – | Shop unlock marks (0x03006750) | Confirmed (that they are saved) |
| – | Script state (includes 0x03006794, 0x030067B4, 0x0300671C and the phone and challenge script tables. Written at 0x0862A260, read at 0x0862A3C0) | Confirmed (that they are saved) |

- "–" in the offset column means that the value is known to be saved but its
  offset in the slot has not been checked.
- Name image: the save routine (0x0801B7C8–) first fills the 0x200 bytes with
  `11111111`, then copies "length of the name (0x03004A90) × 64 bytes" from
  the name image in EWRAM (0x02020000) by DMA. The load routine
  (0x0801BB58–) copies the 0x200 bytes at +0x020 back to 0x02020000. In the
  author's save, the name lengths (+0x220) are 4, 3 and 3, and the number of
  64-byte blocks that contain something other than `11` is also 4, 3 and 3.
- 0x030067E0–0x0300689F (the 0x30 words in the +0x2F0 list) is saved, loaded
  and cleared to 0 by an initialization routine (0x0854D3E0), but nothing
  else reads or writes it (the script does not use it either).
- The script position (0x030067D0), the script that runs after the garage
  time (0x0300675C), the phone and challenge script tables (0x03006770,
  0x03006730; 8 words each) and 0x030067B4 are all saved as ROM addresses.

## Checksum and the check at boot

Status: Confirmed.

- 0x2000–0x2003 = the sum of all bytes in SRAM 0x0000–0x1FFF (header and
  three slots), as a little-endian u32. The author's save has `0E 0D 01 00`
  = 0x00010D0E, which matches the sum of 0x0000–0x1FFF (a working copy of the
  save also matches: sum 0x00010D10, stored value `10 0D 01 00`).
- Calculated at 0x0801B4C8. Every write recalculates it, stores it at
  0x02032000 and writes the 0x2004 bytes 0x0000–0x2003 to SRAM (save
  0x0801B860; Back Up copy, erase and initialize 0x0802576C, 0x08025928,
  0x08025B50).
- At boot (0x0801B2B0–), if the signature or the checksum does not match, the
  whole save is initialized (0x0000–0x1FFF cleared to 0, the signature, header
  +0x20–+0x23 = `01 00 01 00`, and the Free Battle records cleared to 0, then
  written).
- [0x02032004] (only in EWRAM, never written to SRAM): bit 0 = SRAM was usable
  at the boot check or initialization (0x0801B410; if a write fails, the bit
  stays clear and saving and loading do nothing). Bits 1–3 = the first word
  of slot 1–3 is not 0 (the slot has a signature).

## Save and load routines

Status: Confirmed.

| Routine | Address | Content |
| --- | --- | --- |
| Save | 0x0801B528 (entry) → 0x0801B5E0– | Writes the save slot at 0x02030000 + (number + 1) × 0x800 + 0x220–. The unlock flags are also written here. Does nothing if bit 0 of [0x02032004] is 0. With r4 = 3 it writes only the header (0x0801B548–; used by the ending, the result of a Free Battle with a normal car, and when leaving Option, for example 0x080282DC and 0x08028314) |
| Load | 0x0801B940 | Reads the save slot and sets 0x03004060 = number + 1 |
| Unlock flags | 0x0801B4A0, 0x0801B598, 0x0801B494 | Read and write the opponent, Bunta and course flags |
| Shop unlock marks | 0x0801B6AC, 0x0801BA3C | Restore the saved value |
| Back Up | 0x08025700 (copy: save slot 0x03004088 to save slot 0x03004089), 0x080258A0 (erase: clear one save slot to 0), 0x08025AC0– (initialize: the whole save) | Screen mode 14 |

- **Auto save**: screen mode 6 (0x0801F55C) calls 0x0801B528 directly when
  auto save is ON (0x030044CE = 0), bit 0 of [0x02032004] is set and the
  current save slot number 0x03004060 is not 0. This happens every time the garage
  time begins (see [Garage time](story.md#garage-time)).
- Manual saving is done with SAVE/LOAD in the garage (screen mode 11 → 10).
  Loading is screen mode 12 (12, 38 and 39 share the routine).

## Values not yet understood

- How 0x03004AA0– (8 words, slot +0x230–) is used in detail (all 0 in the
  author's save). Not investigated.
