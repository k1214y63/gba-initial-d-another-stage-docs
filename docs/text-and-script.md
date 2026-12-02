# Text, Script and Sound

Dialogue text, the story script, battle messages, music and sound effects.
Images such as faces and name tags are in [graphics.md](graphics.md). Status
labels are explained in the [README](../README.md#status-labels).

In-game text is quoted in Japanese with an English translation.

## Dialogue text

Status: Confirmed.

- There are no Shift-JIS, EUC-JP, UTF-16 or UTF-8 strings. Dialogue text is
  stored as **20 × 6 maps** of u16 values.
  - A map is the header `14 06 0E 00` followed by u16 × 120. There are 3,072
    maps at 0x0845AD24–0x0852CB67. The text opcodes of the script point to
    2,991 of them, and the other 81 are pointed to by data inside the script
    (menus and the like). → Every dialogue map is pointed to by the script.
- One character is 8 × 16 pixels and is defined by **the pair of the value in
  the upper row of the map (the upper half tile) and the value in the lower
  row (the lower half tile)**. Halves with the same shape share a tile, so
  "lower = upper + 1" does not always hold (for example ラ 0137/00CE, 、
  0009/000A). → Character codes are read as "upper/lower" pairs. Up to 20
  characters per line, 3 lines.
- Tile = 0x0800D47C + value × 32 (4bpp, 8 × 8). When displayed, the tiles
  are copied downward from tile 0xFF of BG0 (character base 3) in VRAM.
- Special values:
  - **0x0017 (both halves) = insert the main character's name.** The drawing
    routine (0x0800161C) compares the value with the map at 0x0800D2C4
    (1 × 2, [0x17, 0x17]) and copies the name image (0x02020000–; length
    0x03004A90) (0x08001768–).
    - The value of 0x03004AA0[character × 2] and [character × 2 + 1] (u16 ×
      2 × 8 characters; save slot +0x230–) is added to the top and bottom
      cells of each name character (`add` on the all-at-once path
      0x08001768–, `orr` on the character-by-character path 0x080019F8–).
      Confirmed (static analysis). The value is 0x400 (the horizontal flip
      bit of a BG map entry) or 0. When a character is chosen on the name
      entry screen (mode 7; 0x085519EC–0x08551AA0), the tile numbers (low 10
      bits) of the chosen character's top and bottom cells in the keyboard
      map (VRAM 0x0600F800–) are copied into the name image, and only the
      0x400 bit is stored here (deleting a character clears it;
      0x08551B30–). The name image is a plain copy of the tiles, so this
      value flips back, when displayed, the halves that the keyboard uses
      flipped. The name entry screen also uses it when drawing the name being
      typed (0x085526C4, 0x08552790; `orr`).
    - In the keyboard map 0x08550F54 (31 × 24, 4bpp battle tiles 0x0802FB28;
      bit 15 = horizontal flip), seven cells are flipped: small ォ (top), T
      (bottom), j (top), f (bottom), l (bottom), 1 (bottom) and （ (bottom)
      ([x, y] = [5,14], [20,17], [10,18], [6,19], [12,19], [2,21], [11,23]).
      Using any of these seven in the name stores a nonzero value.
  - **Bit 15 = use the tile flipped horizontally** (0x080016D0: `and
    #0x8000` → `lsr #5` gives bit 10 of the BG map). Used by seven
    characters: T, ォ, 今, 々, 下, 平 and 千 (reusing similar halves).
  - A position where both halves are 0 ends the line (0x0800162C–).
- The dialogue text drawing routine is 0x0800157C–0x08001B0F (ARM; copied to
  IWRAM 0x03001780 at boot). The dialogue display routine is 0x08001B10
  (it fills the text struct 0x03004028). Only the drawing routines
  (0x080016AC, 0x08001900) read the font.
  - **Dialogue text is drawn not by the main loop but in V-blank, every
    frame.** Confirmed (static analysis). The per-screen-mode part of the
    V-blank handler (table at 0x08000BD0) calls 0x08001550 from 0x08000D74
    and 0x08000E0C in modes 2, 29, 37, 41 and 42, and from
    0x08000DFC–0x08000E0C in mode 32. 0x08001550 sets r0 = BG map
    0x0600F850 and sb = the name mark (the value 0x17 at 0x0800D2C4), then
    jumps to IWRAM 0x03001780 with `add pc, r1, #0x1780`. No other value or
    call points to the entry (the whole ROM was searched).
  - Text struct 0x03004028: +0x00 BG map (nothing is done if 0), +0x04
    speed, +0x06 wait, +0x08 stage, +0x0C, +0x18, +0x24 row and column,
    +0x1C voice and mouth counter (= 0x03004044), +0x20 position in the name
    image.
  - **One routine has an "all at once" path and a "character by character"
    path.** Confirmed (static analysis). Stage 0 (a new text; 0x08001598–):
    sets the stage to 1; if the speed is not 0, it clears the box (20 × 6
    cells with 0xE001; 0x080015B0–) and returns → characters appear one by
    one from the next frame. **If the speed is 0, it draws everything at
    once** (0x080015E8–0x08001750; the name at 0x08001768–). This path uses
    neither the punctuation table nor the voice and mouth counter. Stages 1
    and 2 (character by character; 0x08001830–0x08001B00): decrement the
    wait, and when it reaches 0, reset it to the speed and draw one
    character (0x08001854–0x080019B8; each character is compared with the
    punctuation table 0x0800D2A4 to add to the counter +0x1C). At the name
    mark it goes to stage 2 (0x080019F0–) and draws the name one character
    at a time (the name path in "Punctuation moves neither the voice nor
    the mouth" below).
  - How the paths are chosen: the speed is 0 if the caller's r1 is 0.
    Otherwise it follows the message speed (0x030044CC): fast → 1, normal →
    r1 as is, slow → 8 (0x08001B10). Script opcode 1 (text; 0x0862A7F8)
    uses r1 = 4 → one character every 1, 4 or 8 frames for fast, normal and
    slow. Menus (opcode 12 0x0862ACB0, opcode 14 0x0862AD40) use r1 = 0 →
    the choices appear at once.
  - Pressing A or B (bits 0 and 1 of 0x030044AE) while a text is appearing
    makes 0x0862A88C call it with r0 = 0, setting speed 0 and stage 0 → the
    next V-blank draws the whole text from the beginning at once (**skipping
    the text scroll**). This path does not increase the voice and mouth
    counter, so the voice stops too (0x0862A88C plays the voice only when
    the counter changes). The dialogue display
  routine and the font are not used during battles (also confirmed in an
  emulator: a watchpoint saw no calls or reads; the watched address was
  0x0800E5DC = the upper half tile of ク).
- The text speed follows the message speed option (0x030044CC; 0x08001B2C:
  1 for 0, 8 for 2; see "How the paths are chosen" above). While text is shown, a voice for each speaker (sound
  effects 11–15) is played (see [Sound effects](#sound-effects)).
- **Punctuation moves neither the voice nor the mouth**: each time a
  character is shown, the counter 0x03004044 is incremented (0x08001960)
  unless the character is one of the seven characters 「・！。？、（）」 (table
  0x0800D2A4; a 7 × 2 map of upper and lower tile pairs). This counter drives
  the speaker's voice sound effect (table 0x0863E6C0, every 6 frames;
  0x0862A8D6) and the mouth animation (0x0862D420).
  - Only the path that inserts the name (stage 2 of the
    character-by-character path; 0x08001A8C) reads the table from
    0x0800D2A8 (4 bytes off) instead of 0x0800D2A4, so it reads the count as
    0x15 and compares against shifted values. However, this path does not
    compare the name's characters (the first is the name mark [0x17, 0x17]
    and the following ones are values left in a register of the caller). None
    of the 21 shifted pairs matches the name mark, so the counter is always
    incremented once per name character. The table at the correct address
    would give the same result; there is no difference in appearance or
    sound.

### Character order

- The order in the font: イ, symbols, digits and Latin letters, then kana in
  gojuon order (for the same sound, katakana before hiragana; for example ァ
  ぁ ア あ ィ い …), and kanji in **Shift-JIS order (JIS level 1)**. The kanji
  are split into several blocks, each in JIS order (悪–話, 安–腕, 影–練, 圧–返,
  加–碓, 化–郎, 芽–惑, ー–歩). Probably traces of characters added later
  (Speculative).
- Separate codes for similar characters: エ 0074/0075 and 工 004F/0075 (only
  in 商工会; the upper half is the same as T). There are two ー (most are
  032B/032C; only 4 places use 0009/0698). The katakana ヘ 0104/0105 and the
  hiragana へ 0106/0107 are separate pairs. べ / ベ share one pair, 0108/0105.
- The font has 1,775 tiles (0–1774), **0x0800D47C–0x0801B25B**. It is
  followed directly by the save signature string at 0x0801B25C.
- 205 tiles are not used in any dialogue: other forms of ー, 『 and 』, O, W,
  Y, Z, ヂ, ヅ, ヌ, ネ, lowercase a–e and others, and kanji (印, 我, 景, 瞬, 小,
  象, 航, 鉄, 如, 浮, 烈, 豆, 北, 功 and others). There is no other 20 × 6 map
  either, so these are probably unused characters (Speculative).
- A typo in the original game. Confirmed (shape) / Speculative (that it is a
  typo): 「囲外です」 (0x08529488, 0x08529B34). The character has the shape of
  囲 (井 inside 囗; its position in JIS order is also that of 囲), but the
  meaning is 圏外 "out of range". It appears only in the development cell
  phone test and never in normal play.

### Character table

- The 3,072 dialogue maps use **858 distinct pairs**. The 858 pairs were
  rendered with numbers and read, and that table was used to transcribe the
  3,072 maps. Places where the JIS order breaks and places that did not read
  as sentences (for example 「院界」 → 限界, 「機材式」 → 機械式, 「収のコ」 →
  女のコ) were corrected from the sentences where the characters are used.
  Randomly chosen dialogues were rendered and checked against the
  transcription.
- The full transcription is derived from the ROM and is not distributed.
- The table below is in font order: "character upper/lower" (hexadecimal).
  "(space)" is a blank and "(name)" is the main character's name.

```text
イ 0001/0002　！ 0003/0004　（ 0005/0006　） 0007/0008　(space) 0009/0009　、 0009/000A　。 0009/000C　？ 000D/000E
～ 000F/0010　・ 0015/0016　(name) 0017/0017　0 0018/0019　1 001A/001B　2 001C/001D　3 001E/001F　Ⅲ 0020/0021
4 0022/0023　Ⅳ 0024/0025　5 0026/001F　6 0027/0028　7 0029/002A　8 002B/0028　9 002C/002D　A 002E/002F
B 0030/0031　C 0032/0033　D 0034/0035　E 0036/0037　F 0038/0039　G 0032/003A　H 003B/003C　I 003D/003E
J 003F/0040　R 0030/0042　L 0043/0037　M 0044/0045　N 0046/0047　P 004A/004B　S 004D/004E　T 004F/801B
U 0050/0051　V 0052/0053　X 0056/0057　ァ 0009/005C　ぁ 005D/005E　ア 005F/0060　あ 0061/0062　ィ 0063/0064
い 0067/0068　ゥ 0069/006A　ぅ 006B/006C　ウ 006D/006E　う 006F/0070　ェ 0009/0071　ぇ 0072/0073　工 004F/0075
エ 0074/0075　え 0076/0077　ォ 8069/0078　ぉ 0079/007A　オ 007B/007C　お 007D/007E　カ 007F/0080　か 0081/0082
ガ 0083/0080　が 0084/0082　キ 0085/0086　き 0087/0088　ギ 0089/0086　ぎ 008A/0088　ク 008B/008C　く 008D/008E
グ 008F/008C　ぐ 0090/008E　ケ 0091/0092　け 0093/0094　ゲ 0095/0092　げ 0096/0094　コ 0097/0098　こ 0099/009A
ゴ 009B/0098　ご 009C/009A　サ 009D/009E　さ 009F/00A0　ザ 00A1/009E　ざ 00A2/00A0　シ 00A3/00A4　し 00A5/00A6
ジ 00A7/00A4　じ 00A8/00A6　ス 00A9/00AA　す 00AB/00AC　ズ 00AD/00AA　ず 00AE/00AC　セ 00AF/00B0　せ 00B1/00B2
ゼ 00B3/00B4　ぜ 00B5/00B2　ソ 00B6/00B7　そ 00B8/00B9　ゾ 00BA/00B7　ぞ 00BB/00B9　タ 00BC/00BD　た 00BE/00BF
ダ 00C0/00BD　だ 00C1/00BF　チ 00C2/00C3　ち 00C4/00C5　ぢ 00C8/00C5　ッ 0009/00C9　っ 0009/00CA　ツ 00CB/00CC
つ 00CD/00CE　づ 00D0/00CE　テ 00D1/00C3　て 00D2/00D3　デ 00D4/00C3　で 00D5/00D3　ト 00D6/00D7　と 00D8/00D9
ド 00DA/00D7　ど 00DB/00D9　ナ 00DC/00DD　な 00DE/00DF　ニ 00E0/00E1　に 00E2/00E3　ぬ 00E6/00E7　ね 00EA/00EB
ノ 00EC/0070　の 00ED/00EE　ハ 00EF/00F0　ば 0096/00F2　は 00F1/00F2　バ 00F3/00F0　パ 00F4/00F0　ぱ 00F5/00F2
ヒ 00F6/00F7　ひ 00F8/0019　ビ 00F9/00F7　び 00FA/0019　ピ 00FB/00F7　フ 0097/00FD　ふ 00FE/00FF　ブ 0100/00CE
ぶ 0101/00FF　プ 0102/00CE　ぷ 0103/00FF　ヘ 0104/0105　へ 0106/0107　ベ 0108/0105　ペ 0109/0105　ホ 010B/010C
ほ 010D/00F2　ボ 010E/010C　ぼ 010F/00F2　ポ 0110/010C　ぽ 0111/00F2　マ 0112/0113　ま 0114/0115　ミ 0116/0117
み 0118/0119　ム 011A/011B　む 011C/011D　メ 011E/011F　め 00E6/0120　モ 0121/0122　も 0123/0124　ャ 0065/0125
ゃ 0126/0127　ヤ 0128/0129　や 012A/012B　ュ 0009/012C　ゅ 012D/012E　ゆ 0131/0132　ョ 0009/0133　ょ 0134/0135
ヨ 0136/0098　ラ 0137/00CE　ら 0138/0139　リ 013A/013B　り 013C/013D　ル 013E/013F　る 0140/0141　レ 00A5/0142
れ 0143/0144　ロ 0145/0146　ろ 0140/0147　ワ 0148/00CE　わ 0149/014A　を 014B/014C　ン 014D/00A4　ん 014E/014F
悪 0150/0151　握 0152/0153　囲 0154/0155　意 0156/0157　異 0158/0159　維 015A/015B　一 015C/0009　引 015F/0160
右 0161/0162　運 0163/0164　遠 0165/0166　奥 0167/0168　屋 0169/016A　俺 016B/016C　音 016D/016E　何 016F/0170
稼 0171/0172　過 0173/0174　介 0177/0178　会 0179/017A　回 017B/017C　海 017F/0180　界 0181/0182　開 0183/0184
外 0185/0186　角 0187/0188　学 0189/018A　楽 018B/018C　感 018D/018E　慣 018F/0190　間 0183/0191　関 0192/0193
頑 0194/0195　願 0196/0197　気 019A/019B　逆 019C/019D　休 019E/019F　許 01A0/01A1　距 01A2/01A3　強 01A4/01A5
橋 01A6/01A7　驚 01A8/01A9　曲 01AA/01AB　近 01AC/01AD　具 01AE/01AF　屈 01B0/01B1　君 01B2/01B3　群 01B4/01B5
係 01B6/01B7　兄 01B8/01B9　軽 01BC/01BD　撃 01BE/01BF　決 01C0/01C1　県 01C2/01C3　見 01C4/01C5　元 01C6/01B9
原 01C7/01C8　現 01C9/01CA　言 01CB/01CC　古 01CD/01CE　湖 01CF/01D0　誇 01D1/01D2　互 01D3/01D4　後 01D5/01D6
口 01D7/01D8　向 01D9/01DA　好 01DB/01DC　攻 01DD/01DE　校 01DF/01E0　考 01E1/01E2　荒 01E3/01E4　行 01E5/01E6
高 01E7/01E8　合 01E9/01CE　刻 01EA/01EB　込 01EC/01ED　頃 01EE/01EF　今 01F0/8006　困 01F1/01F2　左 0161/01F3
差 01F4/01F5　最 01F6/01F7　残 01F8/01F9　市 01FA/01FB　思 01FC/01FD　視 01FE/01FF　事 0200/0201　字 0202/018A
持 0203/0204　時 0205/0206　自 0207/0208　識 0209/020A　失 020B/020C　車 020D/020E　若 020F/0210　手 0211/018A
趣 0212/0213　問 0183/0217　就 0218/0219　秋 021A/021B　終 021C/021D　週 0220/0221　住 0222/0223　重 0225/0226
宿 0227/0228　出 0229/022A　春 022B/022C　初 022F/0230　緒 0231/0232　勝 0233/0234　消 0237/0238　紹 0239/023A
詳 023B/023C　上 023F/0075　丈 0240/0241　乗 0242/0243　常 0244/0245　情 0246/0247　職 0248/0249　色 024A/024B
信 024C/024D　真 024E/024F　親 0250/0251　進 0252/0253　人 0254/0255　髄 0256/0257　数 0258/0259　性 025A/025B
生 025C/025D　先 025E/01B9　線 025F/0260　選 0261/0262　鮮 0263/0264　前 0265/0266　全 0267/0268　早 0269/026A
相 026B/026C　窓 026D/026E　走 026F/0270　側 0271/0272　足 0273/0270　速 0274/0275　続 0276/0277　待 027A/027B
退 027C/027D　大 027E/0255　択 027F/0280　拓 0281/0282　達 0283/0284　谷 0285/0286　短 0287/0288　知 0289/028A
地 028B/028C　池 028D/028E　遅 028F/0290　竹 0291/0292　中 0293/0294　仲 0295/0296　張 0297/0298　朝 0299/029A
長 029D/029E　直 029F/02A0　追 02A1/02A2　弟 02A5/02A6　店 02A9/02AA　転 02AB/02AC　伝 02AD/02AE　度 02AF/02B0
奴 02B1/02B2　藤 02B3/02B4　踏 02B5/02B6　働 02B7/02B8　同 02B9/01DA　憧 02BA/02BB　道 02BC/02BD　峠 02BE/02BF
突 02C0/02C1　内 02C2/02C3　二 02C4/00E1　日 02C5/02C6　入 02C7/0255　熱 02CA/02CB　年 02CC/02CD　燃 02CE/02CF
馬 02D0/02D1　輩 02D2/02D3　配 02D4/02D5　買 02D6/02D7　抜 02D8/02D9　費 02DA/02DB　付 02DC/02DD　夫 02DE/02DF
父 02E2/02E3　復 02E4/02E5　服 02E6/02E7　分 02E8/02E9　聞 02EA/02EB　辺 02EC/02ED　方 02EE/0080　忘 02EF/02F0
毎 02F3/02F4　味 02F7/02F8　夢 02F9/02FA　無 02FB/02FC　名 02FD/02FE　命 02FF/0300　明 0301/0302　免 0303/01C5
面 0304/0305　夜 0306/0307　訳 0308/0309　揚 030A/030B　揺 030C/030D　様 030E/030F　葉 0310/0311　来 0312/0313
頼 0314/0315　落 0316/0317　離 0318/0319　立 031A/031B　流 031C/031D　両 031E/031F　良 0320/0321　力 0322/0323
礼 0324/0325　々 8134/032A　ー 032B/032C　『 032D/032E　』 032F/0330　文 031A/0359　よ 035D/035E　毅 035F/0360
吸 0361/0362　駆 0363/0364　携 0365/0366　済 0367/0368　式 036B/036C　受 036D/036E　装 036F/0370　帯 0371/0372
着 01F4/0373　通 0374/0375　程 0376/0377　電 0378/0379　動 037A/037B　発 037C/037D　表 037E/037F　幅 0380/0381
里 0382/0383　量 0384/0385　話 0386/0387　ヵ 0388/0389　安 038A/038B　案 038C/038D　以 038E/038F　違 0390/0391
応 0392/0393　下 0394/801B　確 0395/0396　掛 0397/0398　顔 0399/039A　寄 039B/039C　期 039D/039E　帰 039F/03A0
起 03A1/03A2　客 03A3/03A4　京 03A5/03A6　教 03A7/03A8　興 03A9/03AA　筋 03AB/03AC　緊 03AD/03AE　金 0267/03AF
句 03B0/03B1　経 03B2/03B3　結 03B4/03B5　月 03B6/03B7　件 03B8/03B9　健 03BA/03BB　厳 03BC/03BD　孤 03BE/03BF
故 03C0/03C1　交 03C2/020C　慌 03C3/03C4　構 03C5/03C6　黒 03C7/03C8　根 03C9/03CA　際 03CB/03CC　昨 03CD/03CE
山 03CF/03D0　仕 03D1/03D2　使 03D3/03D4　丁 004F/03D6　子 03D5/03D6　死 03D7/03D8　試 03D9/03DA　次 03DB/03DC
実 03DD/02C1　者 03DE/03DF　樹 03E0/03E1　女 03E2/03E3　傷 03E4/03E5　商 03E6/03E7　少 03E8/03E9　城 03EA/03EB
条 03EC/0243　心 03ED/03EE　申 03EF/0294　身 03F0/03F1　須 03F2/03F3　星 03F4/03F5　正 03F6/03F7　声 03F8/03F9
昔 03FA/016E　赤 03FB/03FC　絶 03FD/03FE　宣 03FF/0400　戦 0401/0402　然 0403/0404　総 0405/0406　則 0407/0408
束 0409/040A　多 040B/040C　対 040D/040E　題 040F/0410　誰 0411/0412　男 0413/0414　談 0415/0416　調 0417/0418
頂 0419/041A　敵 041B/041C　的 041D/041E　貼 041F/0420　渡 0421/0422　倒 0423/0424　当 0425/0426　得 0427/027B
独 0428/0429　届 042A/042B　任 042C/042D　能 042E/042F　敗 0430/0431　白 0432/0433　反 0434/0435　晩 0436/0437
彼 0438/0439　疲 043A/043B　必 043C/043D　標 043E/043F　票 0440/0441　不 0442/0443　普 0444/016E　負 0445/0446
平 0447/801B　別 0448/0449　変 044A/044B　勉 044C/044D　本 044E/044F　磨 0450/0451　末 0452/0453　目 0454/0208
戻 0455/0456　約 0457/0458　唯 0459/045A　有 045B/045C　欲 045D/045E　利 045F/0460　理 0461/0462　慮 0463/0464
連 0465/0466　腕 0467/0468　影 0469/046A　覚 046B/046C　響 046D/046E　広 046F/0470　習 0471/016E　頭 0472/0473
難 0474/0475　練 0476/0477　圧 047A/047B　移 047C/047D　限 0485/0486　更 0487/0488　種 0489/048A　修 048B/048C
場 048D/048E　世 048F/0490　体 0493/0494　台 0495/01CE　定 0496/0497　登 0498/0499　並 049C/049D　返 049E/049F
加 04A4/04A5　指 04A6/04A7　妙 04A8/04A9　碓 04AA/04AB　化 04AC/04AD　暇 04AE/04AF　画 04B0/04B1　械 04B2/04B3
獲 04B4/04B5　完 04B6/04B7　機 04B8/04B9　拒 04BA/04BB　啓 04BC/04BD　系 04BE/04BF　減 04C0/04C1　源 04C2/04C3
吾 04C4/0286　効 04C5/04C6　浩 04C7/04C8　沙 04CB/04CC　司 04CD/04CE　所 04CF/04D0　庄 04D1/04D2　冗 04D3/01B9
慎 04D4/04D5　水 04D6/04D7　制 04D8/04D9　成 04DA/04DB　績 04DC/04DD　雪 04E0/0133　専 04E1/04E2　他 04E3/04E4
断 04E5/04E6　超 04E7/04E8　答 04E9/0286　認 04EA/04EB　排 04EC/04ED　氷 04EE/04D7　茂 04EF/04F0　木 044E/04F1
用 04F2/04F3　率 04F4/026A　涼 04F6/04F7　郎 04F8/04F9　芽 04FA/04FB　駕 04FC/04FD　解 04FE/04FF　悔 0500/0501
格 0502/0503　較 0504/0505　換 0506/0507　甘 0508/01CE　簡 0509/050A　危 050B/050C　基 050F/0510　祈 0511/0512
貴 0513/0514　技 0515/0516　義 0517/0518　議 0519/051A　急 051B/051C　求 051D/051E　泣 051F/0520　究 0521/0522
給 0523/0524　去 02DE/0525　拠 0528/0529　挙 052A/052B　競 052C/052D　共 0508/052E　境 052F/0530　恐 0531/0532
況 0533/0534　狭 0535/0536　業 0537/0311　局 0538/0217　極 0539/053A　玉 053B/053C　銀 053D/053E　狗 053F/0540
掘 0541/0542　形 0543/0544　計 0545/0546　激 0547/0548　嫌 0549/054A　懸 054B/054C　天 053B/054E　犬 054D/054E
肩 054F/0550　験 0551/0552　個 0553/0554　呼 0555/0556　枯 0557/0558　午 0559/0086　御 055A/055B　悟 055C/055D
公 055E/055F　降 0562/0563　号 0564/0565　酷 0566/0567　再 0568/0569　祭 056A/056B　在 056C/056D　材 056E/056F
坂 0570/0571　咲 0572/0573　作 0574/0575　雑 0576/0577　三 0578/00E1　参 0579/057A　賛 057B/0514　刺 057C/057D
四 057E/057F　始 0580/0581　姉 0582/0583　止 0584/03F7　私 0585/0586　似 0587/0588　執 0589/058A　疾 058B/058C
質 058D/058E　謝 058F/0590　借 0591/0592　弱 0593/0594　取 0595/0596　収 0597/0598　集 0599/0311　充 059A/059B
柔 059C/059D　準 059E/059F　純 05A0/05A1　哨 05A4/05A5　笑 05AA/05AB　証 05AC/05AD　状 05AE/05AF　食 05B0/05B1
辱 05B2/05B3　寝 05B4/05B5　振 05B6/05B7　新 05B8/05B9　深 05BA/05BB　神 05BC/05BD　尋 05BE/05BF　吹 05C0/0573
垂 05C1/05C2　征 05C5/05C6　清 05C7/05C8　精 05C9/05CA　静 05CB/05CC　積 05D0/05D1　切 05D2/05D3　説 05D4/05D5
千 05D6/801B　素 05D7/05D8　想 05D9/05DA　捜 05DB/05DC　操 05DD/05DE　送 05DF/05E0　騒 05E1/05E2　像 05E3/05E4
増 05E5/05E6　属 05E7/05E8　卒 05E9/026A　存 05EA/05EB　太 027E/05EC　駄 05ED/05EE　代 05F1/05F2　第 05F3/05F4
奪 05F5/05F6　単 05F7/05F8　段 05F9/05FA　恥 05FB/05FC　茶 05FF/0600　昼 0601/0602　注 0603/0604　挑 0605/0606
痛 0607/0608　低 0609/060A　展 060B/060C　点 060D/060E　都 0611/0612　冬 03EC/0613　塔 0614/0615　東 0616/0617
等 0618/0619　統 061A/061B　到 061C/061D　闘 0620/0621　特 0622/0623　軟 0624/0625　念 01F0/0626　悩 0627/0628
納 0629/062A　波 062B/062C　派 062D/062E　売 03F8/062F　半 0630/026A　般 0631/0632　番 0633/0634　悲 0635/0636
比 0637/0638　秘 0639/063A　飛 063B/063C　備 063D/063E　鼻 063F/0640　病 0641/0642　侮 0645/0646　部 0647/0648
風 0649/064A　複 064B/064C　払 064D/064E　物 064F/0650　閉 0183/0651　壁 0652/0653　片 0654/0655　包 0656/0657
報 0658/0659　法 065A/065B　謀 065C/065D　幕 065E/065F　満 0660/0661　未 02DE/0662　密 0663/0664　迷 0665/0666
毛 0667/0668　黙 0669/066A　門 0183/066B　役 066C/066D　油 0670/0671　由 0672/0673　裕 0674/0675　誘 0676/0677
余 0267/0679　容 067A/067B　要 067C/067D　絡 067E/067F　凌 0682/0683　料 0684/0685　領 0686/0687　輪 0688/0689
鱗 068A/068B　例 068C/068D　裂 068E/068F　路 0690/0691　労 0692/0693　論 0694/0695　惑 0696/0697　ー 0009/0698
社 06A3/06A4　剛 06AF/06B0　類 06B4/06B5　久 06BA/06BB　耐 06BC/06BD　％ 06C2/06C3　ヶ 06C6/06C7　偉 06C8/06C9
威 06CA/06CB　緯 06CC/06CD　井 0508/06CE　域 06CF/06D0　育 06D1/06D2　院 06D5/06D6　噂 06D7/06D8　駅 06D9/06DA
越 06DB/06DC　王 06DF/0075　温 06E0/06E1　可 06E2/06E3　夏 06E4/06E5　家 06E6/06E7　果 0413/06E8　花 06E9/06EA
荷 06EB/06EC　歩 06ED/06EE
```

## Script

### Script VM

Status: Confirmed.

- The story runs on a script for a custom stack machine. The VM is
  0x0862D038 (Thumb), the opcode table is 0x0863EEA8 (74 opcodes) and the
  current position is 0x030067D0.
- Script format:
  - Push a value: `02 00 LL LL VV VV VV VV` (8 bytes; LL is a line number, VV
    the value). `03 00 …` pushes the contents of an address.
  - Run an opcode: `01 00 CC CC` (4 bytes; CC is the opcode number; it uses
    the pushed values as arguments).
  - Example: the start of chapter 1 at 0x08460158 is "push 0x03004838 /
    push 1 / opcode 5 (store)". jump(0x08460158) is "push 0x08460158 /
    opcode 2".
- Jump targets, call targets and registered scripts are all pushed as plain
  32-bit addresses. The VM does not check the range of an address.
- The number of arguments of an opcode is the number of times its routine
  pops a value (the number of calls to 0x0862D294). Reading the whole script
  again with these numbers leaves no value over or missing (for every opcode
  in the script).
- The VM runs only while 0x030068B8 is −1 (see
  [Script and screen changes](story.md#script-and-screen-changes)).
- The script is at 0x0845A91C–0x0852CB67, mixed with the dialogue maps.
- The script state (position, the opponent of the day and so on) is saved as
  addresses (written at 0x0862A260, read at 0x0862A3C0).

### Opcode list

Status: Confirmed.

- The meaning of all 74 opcodes (0–73) in the opcode table 0x0863EEA8 is
  known.
- Arguments are listed in pop order (the last value pushed comes first). A
  script disassembly lists them in push order, which is the reverse.
- Five opcodes are never used in the script: 0, 23, 47, 56 and 63. Opcodes
  14, 21, 30 and 31 are used only in the development script.
- "Main story" in the "Used in" column means the script reached in normal
  play.

| Opcode | Arguments | Meaning | Used in |
| --- | --- | --- | --- |
| 0 | – | The table value is 0 (no routine; running it jumps to address 0) | Not used |
| 1 | map | Shows text and the speaker's name tag (passes min(person, 16) << 4 to 0x0800CF30). Plays the speaker's voice while the text appears | Main story |
| 2 | target | jump (0x0862D120 stores it in 0x030067D0) | Main story |
| 3, 4 | face | Shows a face (the face number is in [Three kinds of numbers](data-structures.md#three-kinds-of-numbers)) | Main story |
| 5 | address, value | store | Main story |
| 6 | value, comparison, value, target | if_jump (comparison: 0 ==, 1 !=, 2 <, 3 >, 4 <=, 5 >=) | Main story |
| 7 | person × 16 | Speaker (0x0862B0C8 stores the 0xFF0 part of the value divided by 16, the person number, at 0x030068A4). Person numbers used in normal play are 1–13, 15 and 16 (16 = blank name tag, for system text such as 「『…』を覚えた」 "Learned '…'"). 14 (Bunta) is not used | Main story |
| 8 | sound effect | Plays a sound effect (0x030066D4 = 0x08000654) | 15 places in the main story (all phone calls; see [Sound effects](#sound-effects)) |
| 9 | song | Plays a song (0x030066DC = 0x080004E0 looks up the song table 0x080005A4). 0 stops the BGM | 102 places in the main story and the development script (see [Music](#music)) |
| 10 | screen mode | Stops the script and moves to that screen mode | Main story |
| 11 | background number | Shows a background. If no fade is in progress: a fade-out like opcode 45 → draw the background → a fade-in like opcode 44 (0x0862B1BC, 0x0862B1E0). During a fade it only draws at once. Drawn by 0x030066D8 = 0x0809D5BC (the image from the number table to VRAM 0x0600E800, the palette from table 0x080A11B4 by DMA) | Main story |
| 12 | map, target 0, 1, 2 | Menu (three choices; 0x03004D70 = 0) | Main story |
| 13 | frames | Waits that many frames. Stored at 0x03004D3C; the wait routine 0x0862A9D4 decrements it every frame and moves to the next opcode at 0. No wait for 0 | 248 places in the main story (20–60 before showing a face and so on) |
| 14 | map, target 0, 1, 2, R, L | Menu with pages (0x0862ACB0; 0x03004D70 = 1; see [Menus](#menus-opcodes-12-and-14)) | Development script only |
| 15, 16, 17 | 16: person × 16, x, y, script | Clears the chapter map places / registers a place / moves on when every place has been visited (0x0862DC1C). 16 (0x0862B24C → 0x0862DE30) looks up the place slot in table 0x0863F4FC[person number] (u16 × 14: 0,1,3,5,0,4,0,0,0,6,0,0,0,2) and stores [1, 0, x, y, script] at 0x03004EA0 + slot × 0x14 (the chapter map 0x0862DC74 uses [2] as the sprite x and [3] as y). Example: pushed in the order 0x084607F0, 101, 42, 48, it means person 48 (3), x = 42, y = 101 | Main story |
| 18 | – | **Changes the daytime gas station (background 6) to the evening (background 7) by overlaying a picture.** Confirmed (static analysis; checked by rendering). Routine 0x08555538 waits for the fade to end, copies the 96 colors of background 7's palette 0x080A1E00 to the OBJ palette (0x05000200), shows sprite 0xFEA (layout 0x0841AF16; 23 parts, 240 × 104 pixels = 30 × 13 cells like a background, the same picture as background 7, map 0x0809EAB4) semi-transparent at (120, 52) (exactly over screen rows 0–103), and raises the EVA of BLDALPHA (BLDCNT = 0xF40) from 0 to 16, one step every 8 frames (16 steps = 128 frames); one step every frame while A, B or START is held. At 16 it moves to the next opcode (wait 0x0862B300). 0x0855562C, right after it (draws background 7's palette to BG and its map to 0x0600E800 = the same as opcode 46(7)), is never called (probably left over from when the change was cleaned up inside the routine; Speculative) | 2 places in the main story: the start of a day at the gas station (0x084D2E0C–: opcode 11(6) (day) → 30 frames → opcode 18 → 45 frames → opcode 46(7) (draws background 7 without a fade) → opcode 54 (removes the sprite); once the overlay is fully shown, the background underneath is replaced with the same picture and the sprite is removed) and the end of the gas station scene in chapter 25 (after 「一生忘れない・・・。」 "I'll never forget..."; 0x084CCF34: opcode 18 → 45 frames, then opcode 10(29) (garage time) without opcodes 46(7) and 54) |
| 19 | – | Drives an EVO III (sprite 0x4044 = car 3, direction 17; palette 0x0802D45C = EVO III color 0) from beyond the left edge of the screen (x −64, y 80) along path 0x0863EAB0 and stops it (0x0862BFBC). Sound effect 0x57, then 0x21 60 frames after stopping. The sprite is 0x03004DA8 | 1 place in the main story: Sudo's appearance in chapter 1 (0x084604B4) |
| 20 | – | Drives the placed EVO III away along path 0x0863EB24 (sound effects 0x21, 0x56) | 1 place in the main story: where Sudo leaves in chapter 1 (0x0846068C) |
| 21 | value | Discards one value | Development script only |
| 22 | n | Teaches a driving technique (sets bit n of 0x0300679C; sound effect 19; 0x0862B364) | Main story |
| 23 | n | Sets bit n of 0x0300671C. 0x0300671C is saved (0x0862A260), but nothing reads it | Not used |
| 24 | person × 16 | Adds a person to the phone book (the player gets the cell phone number; 0x03006754; also a candidate for challenge calls; sound effect 16; 0x0862B4A0) | 30 places in the script (see [Phone](story.md#phone)) |
| 25 | person × 16, script | Sets the challenger and the script (battle; 0x0862B550): 0x03004A10 = table 0x0863E928[person number]; sets the bit numbered table 0x0863E88C[person number] in 0x030067A8 (marks that person as "called today"); 0x03006790 = script (runs at the start of the next event) | Main story |
| 26 | – | To the garage time (0x030068B8 = 29, 0x03006790 = 0, 0x03004A10 = −1) | Main story |
| 27, 28 | target / – | call, ret | Main story |
| 29 | range, destination address | Random number (unsigned modulo by 0x0863D884) | Main story |
| 30 | address, value | [address] += value | Development script only |
| 31 | value | Sets the opponent of the day to the value (0x0862B428; 0x03006794) | Only 2 places in the development script |
| 32 | – | Clears the opponent of the day (0x0862B470) | Main story |
| 33 | course | Sets the course (0x0862B6EC; 0x03006758, 0x03006710) | 43 places in the script |
| 34 | person × 16, script | Registers the phone script for a slot (0x0862B71C; 0x03006770[table 0x0863E88C[person number]] = script) | Main story |
| 35 | n | Unlocks a shop category (0x0862B76C; 0x03006750) | Main story |
| 36 | value | Pushes a value on the script stack (0x0862D274; does what 0002 does, as an opcode) | 2 places |
| 37 | address, value | Writes the value to the address. Exactly the same routine as opcode 5 (store) | 2 places |
| 38 | person × 16, script | Registers the challenge script for a slot (0x0862B7E8; 0x03006730[table 0x0863E88C[person number]] = script) | Main story |
| 39 | % | Challenger draw (after clearing 0x03004A10, 0x03006790 and 0x030067A8) | Main story |
| 40 | – | Slides the challenge call screen out | Main story |
| 41 | image A, image B, x, y | Draws an illustration (see [Illustrations](#illustrations-screen-mode-32)) | 5 places in the main story |
| 42 | image B, frames | Redraws with a new image B and blends it in translucently (see [Illustrations](#illustrations-screen-mode-32)) | 2 places in the main story |
| 43 | – | Removes sprite 0x03004DA8 (clears 0x60 bytes) | 2 places in the main story |
| 44 | – | Fade in from black (see [Screen fades](#screen-fades)) | 4 places in the main story |
| 45 | – | Fade out to black | 4 places in the main story |
| 46 | background number | Draws a background without a fade (0x030066D8 = 0x0809D5BC). Used between opcodes 45 and 44 (while the screen is dark) | 6 places in the main story |
| 47 | sprite, x, y, scale (%), path | A general version that passes its arguments as they are to the routine behind opcodes 19 and 48 (0x0862BDCC) (scale = value × 0x28F) | Not used |
| 48 | – | Puts the sprite of opcode 19 back at its stop position (80, 80) (after the background was changed with a fade) | 1 place in the main story: chapter 1 (0x08460678) |
| 49 | – | Brings Nakazato's R32 (sprites 0x305C–0x305E = car 2, direction 23) in from the left (x −45) and stops it. Scale 0.7 → 1.0 and y 63 → 73 change with the x position (0x0862C244). Sound effect 0x37, then 0x21 after 60 frames | 1 place in the main story: Nakazato's appearance in chapter 5 (0x0846F9CC) |
| 50 | value | Points (0x03004A6C) += value, sound effect 18 (0x0862BCDC) | 1 place in the main story (0x084F4964) and the development script |
| 51 | – | Sets the runner's car to 2 (R32) and color to 0 (0x0862C364), builds the same "tire close-up" as the race start animation (set A in [Tire close-ups](graphics.md#tire-close-ups); state 0 of 0x0854204C) and moves it for 120 frames with the motion of start animation 0 (scene list 0x08643E48; 0x08639E58, 0x08639F28). **A close-up of the R32's rear wheel.** Confirmed (rendering): body 0xE02 (around the R32's rear wheel; a five-spoke wheel with a tail light on the right), spinning tire 0xC08 and 0xBE8, shadow 0xE82, tire smoke 0xF90–0xF95 (created every 6 frames by the child 0x080AED34). The tire uses 0x03004A18 = 4 | 1 place in the main story: where Nakazato leaves in chapter 5 (0x0846FF64; over the image of opcode 71). It matches the R32 pulling away (the same set rendered for the AE86 has a black-and-white body and eight spokes, clearly different) |
| 52 | – | Shows the "before the battle" background of the current course (0x03006758) with the same behavior as opcode 11. Table 0x0863EA48: Akina 9, Myogi 11, Akagi 13, Irohazaka 15 | 13 places in the main story, each before a battle (opcode 10(1)) |
| 53 | – | The same for the "after the battle" background. Table 0x0863EA50: 10, 12, 14, 16 | 29 places in the main story, in win and loss scenes |
| 54 | – | Removes the sprite of opcode 18 | 1 place in the main story |
| 55 | – | Rings the phone at once (0x0862B5F0; 0x030068B8 = 0x29 → screen mode 41) | Main story |
| 56 | – | Clears the challenger (0x03006790 = 0, 0x03004A10 = −1; the same as the first half of opcode 39) | Not used |
| 57 | – | Moves Ryosuke's FC3S (car 5, sprites 0x6000–0x60FC) along the keyframe table 0x0863EC3C ([shape, frames, x, y, scale, sound effect] × 15). It turns from (97, 84) at scale 1.0 to (50, 68) at scale 0.35. Sound effects 75, 33 | 1 place in the main story: Ryosuke's appearance in chapter 11 (0x084906B0) |
| 58 | – | Shows two cars: the R32 (0x308C = direction 35) and sprite 0x44FE (the special single front view of the EVO III; see [Cars in the race](graphics.md#cars-in-the-race)). The second car's color is car 9 of the rival's runner struct (0x030046F0) (0x0802DE5C; the tenth entry of the car color table, used nowhere else). They approach side by side along table 0x0863EDAC in about 120 frames (0x0862C77C) | 1 place in the main story: Nakazato and Seiji in chapter 19 (0x084B0FDC). The second car is Seiji's. Confirmed (rendered) |
| 59 | – | Removes the two cars of opcode 58 | 1 place in the main story |
| 60 | – | Fade to white (see [Screen fades](#screen-fades)) | 1 place in the main story: chapter 19 (0x084B0FE0), after Nakazato and Seiji's 「2台並んでる！！／どっちだ！？」 "They're side by side!! Which one!?" |
| 61 | – | Snow (see [Snow and wind-blown snow](#snow-and-wind-blown-snow)) | 1 place in the main story |
| 62 | – | Removes the snow (0x030068B0 = 1) | 1 place in the main story |
| 63 | – | Does nothing (0x0862CB58 returns at once) | Not used |
| 64 | script | Sets the script run when the garage time ends (0x0300675C) | Main story |
| 65 | – | Returns to the main script (0x030068B8 = 2, 0x0300675C = 0) | Main story |
| 66 | – | Wind-blown snow (see [Snow and wind-blown snow](#snow-and-wind-blown-snow)) | Main story |
| 67 | – | Removes the wind-blown snow (the same routine as opcode 62, 0x0862CB68) | Main story |
| 68 | character ID | Sets the character ID of the battle opponent (0x0862B3D4; 0x03006794 = person number × 16, 0x03006760 = character ID, 0x030067B0 = slot) | Main story |
| 69 | – | To GAME OVER (0x0862CDB4: 0x030068B8 = 0, 0x030044EC = 9) | 2 places in the main story (chapter 25, 0x084CD3C4 and 0x084CD3D8) |
| 70 | screen mode | Requests a screen mode (the only value used is 1) | Main story |
| 71 | image A, image B, x, y | Like opcode 41, but takes the tiles from the battle tiles 0x0802FB28 (0x080011D0) and sets y to 0 (the argument is not used). Does not wait | 1 place in the main story: chapter 5 (0x0846FF60; image 0x081CE55E, 40 × 13) |
| 72 | script | Sets the script for "a call that leads nowhere" (0x030067B4; saved). When a person is chosen on the phone and the opponent of the day is already decided (0x030067B0 ≠ −1) or the player has already talked to that person on the phone today (bit in 0x030067A8), this script runs (0x0862A5EC) | 1 place in the main story: the registration of the phone and challenge scripts, 0x084D5FDC (0x084D60D4), sets it to 0x084D7D44 (「ん、まてよ・・・」 "Hm, wait...", 「今からなんの電話しようってんだ？／バカだな俺・・・。」 "What am I calling about now? How stupid of me...") |
| 73 | record address, target × 8 | Random choice without repeats (0x0862CE28; a target of 0 is empty). Chooses one of the targets whose bit is not set in the record and sets that bit. When only one remains, it chooses that one and resets the record to that bit only | The random conversations of the main story (records 0x03004848, 0x0300484C, 0x03004854, 0x03004858) and the development script |

- The argument order of all 74 opcodes has been checked. The routine that
  pops a script argument, 0x0862D294, reads the value pointed to by
  0x030068AC and then adds 4 (the last value pushed comes first). A script
  disassembly lists the arguments in push order, which is the reverse of
  this table.

#### Waiting and the stack

- How opcodes 36 and 37 are used: the battle with the person of the
  appointment (0x0850D4DC) first pushes the return address with opcode
  36(0x0850D610) and then jumps with if_jump to the script for each person.
  The final ret (opcode 28) of each person's script pops the pushed value and
  returns to 0x0850D610 (garage time → clear the opponent of the day → ret to
  the caller). In other words, it replaces a call. When the opponent is none
  of them, opcode 37(0x0300483C) writes the pushed value to 0x0300483C to
  discard it. Nothing else reads or writes 0x0300483C (a dump). The
  development script at 0x0851F36C has the same form.

#### Menus (opcodes 12 and 14)

- Opcode 14 takes one dialogue map and five targets (pop order: map, items
  0, 1, 2, R, L). Opcode 12 takes only three targets (no R and L).
- Input (0x0862ADC0; 0x030044AE): down (0x80) moves the cursor +1, up (0x40)
  −1. It does not move outside 0–2 or onto an item whose target is 0. R
  (0x100) goes to the fourth target, L (0x200) to the fifth, and A (0x01) to
  the target of the item under the cursor (0x0862D120 rewrites the script
  position). Moving the cursor plays sound effect 1, confirming sound effect
  2 (0x08000654).
- In Natsuki's quiz menus (opcode 12), the correct item always targets
  0x084F4904 and the wrong ones 0x084F49A8. 0x084F4904 gives
  「『チューニングポイント』を500ポイント獲得した」 "Got 500 'tuning points'" with
  opcode 50 (0x084F4964).

#### Screen fades

The fade state is 0x030044D8 (+0xC type, +0xD and +0xE frames per step,
+0xF brightness). The per-frame routine is 0x08028AC4.

- Opcode 45: fade out to black (0x030066EC = 0x08028FE4, type 4). Only BG2,
  sprites and the backdrop are darkened (BLDCNT 0xF4); the dialogue window
  (BG0) is not. One step every 2 frames, 16 steps (32 frames). Does nothing
  during a fade. Waits until it ends.
- Opcode 44: fade in from black (0x030066B0 = 0x08028EA4, type 3). Same layers
  and speed as opcode 45.
- Opcode 60: fade to white (0x08028E28(1), type 6). Whitens BG1–3, sprites
  and the backdrop one step per frame (16 frames) and keeps them white
  (type 7). 120 frames after the start it switches to type 8, which restores
  the brightness at once (0x0862C85C).
- During a fade, text (opcode 1), faces (opcodes 3, 4), menus (opcodes 12,
  14) and illustrations (opcode 41) wait for the fade to end before running
  (0x0862D8C0 checks 0x030044E4 = type).
- Types (0x08028AC4): 1 from black (all layers), 2 to black (all layers;
  when done it may set the mark that ends the screen, 0x030027B0), 3 and 4
  are opcodes 44 and 45, 5 from white, 6 to white → 7 stay white, 8 restore
  at once.

#### Backgrounds

- Background images (numbers 1–17): map 0x0809D670 + number × 4 (30 × 13;
  256-color tiles from 0x08556B0C; see
  [256-color tile store](graphics.md#256-color-tile-store)), palette
  0x080A11B4 + number × 4. The development BG test shows 1–17 in turn.
- Rendered and looked at (Confirmed: images): 9 a parking lot with a water
  tower, 10 a road lined with buildings, 11 a torii gate, 12 a mountain
  range, 13 and 14 parking lots, 15 a lit shop, 16 a building with a garage
  (all at night). 6 the gas station (day), 7 the same place (evening). Which
  real places they are has no decisive evidence (Not investigated).

#### Illustrations (screen mode 32)

- Opcode 41: draws an illustration (0x030066A8; normally 0x080012C0 → IWRAM
  0x03000600). Image 0 is the empty image 0x081786B8. x and y are the
  position in the image where the display starts (in pixels). Example: in
  chapter 6, 0x0847A5C8 shows the 30 × 30 image 0x081A8D2E (a parking lot
  with a water tower at night) from y = 136 (the lower 13 rows). After
  drawing, it waits for the fade to end.
- Opcode 71: like opcode 41, but drawn with the battle tiles. Rendering image
  0x081CE55E with the battle tiles gives a halftone band, dark at the top and
  light at the bottom (rendered with the illustration tiles 0x080B1538, a
  starry sky and a road surface). In the code it is drawn with the battle
  tiles. Confirmed (static analysis). Not confirmed in an emulator.
- Opcode 42: redraws with a new image B and raises the translucent overlay
  (BLDCNT 0x0442, EVA of BLDALPHA) from 0 to 16 over the given number of
  frames (0x030066A4 = 0x0802E0CC, per-frame routine 0x0862BC04). In the two
  places in the main story (chapter 6, 0x0847A5DC, and chapter 12,
  0x084957B0, 「速いのが来る・・・！」 "Something fast is coming...!"), images of
  white light on black (0x081AB152, 0x081AAA26) are blended in over 90
  frames. Probably headlights approaching (Speculative).

#### Car sprites in cutscenes

- The sprite number is "0x1000 × (car + 1) + direction × 4 + frame" (see
  [Cars in the race](graphics.md#cars-in-the-race)). Except for opcode 19,
  the palette is read from the car and color of a runner struct
  (0x030066FC = 0x0802CD04; car color table 0x0802CDF4).
- Opcodes 49, 51, 57 and 58 rewrite the car (+0x10) and color (+0x40) of the
  player's runner struct (0x03004650) before reading the palette (58 also
  rewrites the rival's runner struct). **This is harmless.** Confirmed
  (static analysis): after the rewrite, the correct values are always set
  again before anything reads runner +0x10 or +0x40.
  - Readers (all field uses and Thumb references were checked): the car
    palette routines 0x0802CD04 (used through 0x030066FC only by these four
    opcodes, each of which rewrites the values right before),
    0x0802CD7C (called by the battle setup 0x080A52B0, the garage time
    0x08541820, the garage 0x0854E624 and the car selections), 0x0802CE1C
    (the three car selections), 0x0802E1C8 and 0x0802E214 (race animations
    0x08633D26, 0x08633DE0). Also custom (0x0809BE8C; entered from the
    garage), the tachometer before the start (during a battle), and the car
    selections and Free Battle opponent selection (which write the values
    themselves). The only Thumb code that points to the runners directly is
    the routines of these four opcodes (0x0862C1CA, 0x0862C370, 0x0862C5A6,
    0x0862C678).
  - Where the values are set again: the story battle setup (0x080A4CEC:
    from 0x03004A20 and 0x03004A28; the rival at 0x080A3ED8, 0x080A4A6C),
    the start of the garage time (mode 29: 0x08540E04 → 0x085417E0; also
    reloads the palette) and the garage (mode 36: 0x0854E604,
    0x0854E608–; the car sprite 0x0854E698 also uses 0x03004A20).
  - After each of the four opcodes, the game stays in dialogue (modes 2, 32)
    and the next thing is a battle (opcode 10(1), opcode 70(1)) or the
    garage time (opcode 10(29)); none of the readers above comes in between.
    The save writes 0x03004A20 and 0x03004A28, so the runner values are not
    saved.
- The engine sound numbers are written directly in the opcodes (opcodes 19
  and 20, Sudo's EVOIII, use 87 and 86 of the EG-6 set; see
  [Engine sound](data-structures.md#engine-sound)).

#### Snow and wind-blown snow

- Opcode 61: creates one snowflake (two kinds, sprites 0x404 and 0x405;
  0x0862C898), and one more every 180 frames (counted in 0x030067CC, up to
  13). A flake falls from the top of the screen (y = −8) by 0.375–0.87 pixels
  per frame, sways 2–6 pixels left and right, and starts again from the top
  when it reaches y = 112 (0x0862C9CC). Opcode 62 sets 0x030068B0 = 1 and
  removes them all. In the main story the snow starts in the scene after the
  race with Keisuke in chapter 15 (0x084A3E98; 「雪か・・・」 "Snow...") and
  stops with the narration at the start of chapter 16,
  「その日降り出した雪は、一晩で秋名の峠をおおいつくした・・・」 "The snow that began that
  day covered the Akina pass overnight..." (0x084A6710).
- Opcode 66: wind-blown snow (kazahana). Creates eight at once (sprite
  0x404). They move down 1 pixel and right 1 pixel every frame (flowing
  diagonally), sway slightly sideways, and start again from somewhere at the
  top left when they reach y = 128 (0x0862CB84). Opcode 67 removes them. In
  the main story they appear in the gas station scene of chapter 25 (the day
  of the final battle) (0x084CCB1C–0x084CCF30; after Ryosuke's call, the
  conversations with Itsuki, Iketani and the manager and the final narration
  「ここでの出来事は多分、俺・・・一生忘れない・・・。」 "I... will probably never
  forget what happened here..."), shown and removed for each conversation.
- **Shapes of the sprites.** Confirmed (rendering): 0x404 = a 2 × 2 pixel
  grain, 0x405 = a single pixel. Both are one 8 × 8 part (origin (−8, −8))
  with a single color, number 116 (0x404 is (3–4, 6–7) of tile 15781, 0x405
  is (4, 0) of tile 15787). Each snowflake of opcode 61 picks 0x405 (low 4
  bits of a random number below 7 = 7/16) or 0x404 (9/16) when it is
  created (0x0862C898). The wind-blown snow of opcode 66 uses only 0x404
  (0x0862CB30, 0x0862CCBC).
  - Color: no code that sets sprite palette entry 116 on the dialogue screens
    has been found (the chapter map entry 0x0845A858 sets only entries
    0–67, the background opcodes set only the BG palette, and each face uses
    32 colors). Entry 116 probably keeps the color left by a previous
    screen (Not investigated).
- **No battle or garage time comes while the snow of chapter 15 is
  falling.** Confirmed (static analysis). Opcode 61, which starts the snow,
  appears only once, on the winning path of chapter 15 (0x084A3E98; after
  the battle), and opcode 62, which stops it, only once, at the start of
  chapter 16 (0x084A6710). Between them (0x084A3E98–0x084A40D0 →
  0x084A66D0–0x084A6710) there are only dialogue, faces, learning a
  driving technique, a background change (opcode 11(17)) and fades; no
  opcode 10 (screen mode change) and no opcode 70. The development "Snow"
  (0x0851EE40 → 0x0851EF3C) also pairs opcodes 61 and 62.

### Main script locations

Status: Confirmed.

| Script | Address |
| --- | --- |
| New game | 0x0845A91C (the first opcode, at 0x0845A924, jumps to 0x084F9C2C) |
| Opening scene for each car | 0x084F9F84– (0x084FA084 = the AE86 scene if none matches) |
| Chapter 22: after beating Keisuke | Opcode 32 at 0x084BCB84 |
| Chapter 23: when Keisuke is beaten | 0x084BC6D4 |
| Chapter 24 | 0x084C4DF8– (Bunta's small talk 0x084C4CBC, the race with Ryosuke 0x084C4F6C) |
| Chapter 25 | 0x084CC994 |
| Registration of the phone and challenge scripts | 0x084D5FDC (called from 17 places, before the garage time of each chapter) |
| Phone and challenge scripts | 0x084D61DC–0x084D7C70 |
| A call that leads nowhere | 0x084D7D44 (opcode 72) |
| Standard phone reply (placeholder text) | 0x0852AD50 (see [Other strings](#other-strings)) |
| Battle with the person of the appointment | 0x0850D4DC (called from 9 places; ends at 0x0850D610) |
| After the garage time | 0x0852B8D8 (30 places with opcode 64), 0x0852B800 (8 places; compares the opponent of the day with six people and goes to their refusal lines, or to the default lines of 0x0852B8D8 if none matches) |
| The manager's conversations and the gas station menu | 0x084D2EB8, 0x084D2FD8–0x084D32BC, 0x084D2EFC |
| A correct answer to Natsuki's quiz | 0x084F4904 (wrong answers 0x084F49A8) |
| Learning driving techniques (21, 23, 22) | 0x0850ED34, 0x0850EDB8, 0x0848B120 and 0x0850E11C |
| Nakazato's call after the appointment with Keisuke | 0x084A1898 |
| The scene with Seiji | 0x084B0DB4– (chapter 19, before the race with Sudo) |
| Phone conversations (after the ringing) | 0x0847ED1C (chapter 8), 0x084ABBF4 (chapter 18), 0x084BC2B0 (chapter 22), 0x084CC9D4 (chapter 25) |
| Script not reached in normal play (development menu) | 0x0845A928–0x0845ACA4, 0x0851D5B4–0x0851FCFB (see [Script not reached in normal play](story.md#script-not-reached-in-normal-play)) |

### Script junctions

Status: Confirmed (locations and how they are reached).

Places that the story script passes through from several places.

| Junction | Location | How it is used |
| --- | --- | --- |
| Chapter entry | The "push 0x03004838" of each chapter (chapter 1 0x08460158, chapter 2 0x08469658 … chapter 25 0x084CC994; 0x10 before the opcode that stores the chapter number) | Reached with a jump from 1–4 places at the end of the previous chapter (and by opcode 14 of the development menu at 0x0851D5E4–). Only chapter 21 starts with opcode 25 (challenge script 0x084BAD78) |
| Nightly registration | 0x084D5FDC (called from 17 places, before the garage time of each chapter) | The challenge scripts (opcode 38) and phone scripts (opcode 34) of six people, the script for a call that leads nowhere (opcode 72), Shingo's forced challenge and the challenger draw (opcode 39(50)) |
| Battle with the person of the appointment | 0x0850D4DC (called from 9 places) | Compares the opponent of the day 0x03006794 with six people and goes to their scripts. If none matches, jump(0x0850D5FC) (0x0850D5C8) |
| After the garage time | The address set by opcode 64 (0x0852B8D8 in 30 places, 0x0852B800 in 8 places, and 8 other kinds). When the garage time ends, the script runs from here | 0x0852B800 compares the opponent of the day with six people and goes to their refusal lines (or to the default lines of 0x0852B8D8 if none matches) |
| Chapter maps | Sequences of opcodes 15–17 (21 maps) | 2–6 places each (every map has room up to the limit of 7). Opcode 16(script, x, y, person) |

- In addition, the phone and challenge scripts of each person
  (0x084D61DC–0x084D7C70) are decided by the addresses pushed for opcodes 34
  and 38.
- The phone and challenge script tables (0x03006770, 0x03006730) both have 8
  slots (8 words are saved). In the person number → slot table
  (0x0863E88C), Seiji (person number 15) points to slot 0 (the same as
  Takumi) (see [Tables by slot](data-structures.md#tables-by-slot)).
- 0x03004838–0x0300488F (22 words) is saved as part of the script state, and
  all 22 words are used by the script or by code (0x0300483C is the dump of
  the appointment battle, 0x03004840 Bunta's mark). What is saved but never
  read anywhere in the game is 0x030067E0–0x0300689F (48 words; see
  [ram-map.md](ram-map.md)).

## Battle messages

### Data and characters

Status: Confirmed.

- 0x08001E20–0x0800C8D7 holds 297 entries: 24 battle faces (palette + 7 × 8
  map), 231 of 13 × 6 (character lines and system messages), 28 of 13 × 2
  (command names) and 14 of 7 × 8 (course shape diagrams). The first, at
  0x08001E20, is Bunta's battle face. Up to 0x08001E1F just before it is ARM
  code (see [Overview](rom-map.md#overview)).
- Battle messages (13 × 6) and command names (13 × 2) are **built the same
  way as dialogue**: one character = 8 × 16 pixels, a pair of tiles in the
  upper and lower rows of the map. A 13 × 6 map has three lines (rows 0–1,
  2–3, 4–5). The tiles are the battle tiles (0x0802FB28 + (value & 0x7FFF) ×
  32, 4bpp), and bit 15 is a horizontal flip.
- 340 distinct pairs are used. **295 of them have exactly the same pixels as
  characters in the dialogue font** (the same glyphs, held under other
  numbers in the battle tiles). The others are 21 kanji not in dialogue (皇,
  帝, 横, 適, 十, 底, 遊, 炎, 盤, 保, 巻, 北, 鋭, 功, 鈍, 勢, 息, 苦, 舌, 陶, 酔),
  the "▶" at the head of the command names, and the image parts of
  「MAP表示」 (0x0800C838). The 21 kanji were read from how they are used in
  the sentences (for example 「確[ ]しつつ」 → 確保, 「前に出る[ ][ ]感」 →
  陶酔感). There are few tiles for the number of lines because halves with the
  same shape share tiles.
- Only 「MAP表示」 (0x0800C838) is not made of character pairs; it is an image
  of a white label cut into tiles (tiles 0x052A, 0x0C25, 0x1FD1–0x1FEA).
- Transcription: 231 entries of 13 × 6 (including the MAP display) and 28 of
  13 × 2. Randomly chosen messages were rendered and checked against the
  transcription. The full transcription is derived from the ROM and is not
  distributed.
- Display: 0x0863D9AC (map address) → drawing queue 0x03004014 → IWRAM
  0x03000D7C (copied from ROM 0x08001C84) copies one cell at a time to VRAM
  by DMA.
- When rendering, tile colors 0, 1 and 15 are treated as the background.

### Battle character table

The numbers in the battle tiles: "character upper/lower" (hexadecimal).
"(space)" is a blank.

```text
(space) 0150/0150　ゆ 02C7/02D0　る 02C8/02D1　い 02C9/02D2　S 02CA/02D3　字 02CB/02D4　コ 02CC/02D5　ー 02CD/02D6
ナ 02CE/02D7　前 02CF/02D8　走 02D9/02E1　行 02DA/02E2　ラ 02DB/02E3　イ 02DC/02E4　ン 02DD/02E5　は 02DE/02E6
！ 02DF/02E7　？ 02E0/02E8　つ 0517/02E3　1 0516/051C　め 0518/051D　の 0519/051E　橋 051A/051F　・ 051B/0520
3 081B/081C　B 081D/0820　R 081D/0822　2 081F/0823　8 0826/082A　6 0827/082A　F 0834/0835　D 0837/0838
▶ 0841/0848　ド 0842/0849　テ 0843/084A　ク 0844/084B　使 0845/084C　わ 0846/084D　な 0847/084E　ア 084F/0853
セ 0850/0854　ル 0851/0855　オ 0852/0856　フ 02CC/0857　ブ 085A/02E3　グ 085D/084B　軽 0858/085E　く 0859/085F
レ 085B/0860　キ 085C/0861　早 0862/0864　に 0863/0865　突 0866/086A　っ 0150/086B　込 0867/086C　ん 0868/086D
で 0869/086E　手 0870/02D4　相 086F/0876　よ 0871/0877　り 0872/0878　遅 0873/0879　ら 0874/087A　せ 0875/087B
ふ 087C/087E　う 087D/087F　ロ 0880/0884　ス 0881/0885　攻 0882/0886　撃 0883/0887　ト 0888/0849　シ 088A/02E5
ェ 0150/088B　モ 0889/088C　ョ 0150/088D　足 088F/02E1　左 088E/0890　ベ 0891/0895　タ 0892/0896　曲 0893/0897
が 0894/0898　て 089C/086E　を 0899/089F　抜 089A/08A0　け 089B/08A1　ウ 089D/08A2　へ 089E/08A3　入 08A4/08A5
サ 08A6/08A8　リ 08A7/08A9　ゼ 08B7/08B9　カ 08B8/08BA　慣 08BB/08BD　性 08BC/08BE　ッ 0150/08BF　逆 08C0/08C1
か 0968/0898　み 0969/0970　重 096A/0971　視 096B/0972　ミ 096C/0973　ゾ 096D/0974　落 096E/0975　と 096F/0976
し 085B/0977　立 0978/097B　ち 0979/097C　上 097A/097D　ぶ 097F/087E　外 097E/0980　何 0A2D/0A30　者 0A2E/0A31
だ 0A2F/0A32　ァ 0150/0A33　じ 0A39/0977　今 0A34/0A3B　日 0A35/0A3C　、 0150/0A3D　そ 0A36/0A3E　気 0A37/0A3F
分 0A38/0A40　ゃ 0A3A/0A41　ね 0A42/0A43　ど 0ABF/0976　こ 0AC0/0AC1　皇 0AC2/0AC4　帝 0AC3/0AC5　。 0150/0AC6
誰 0AC7/0AC9　知 0AC8/0ACA　等 0ACB/0ACC　ぞ 0ACD/0A3E　さ 0AD0/0AD2　れ 0AD1/0AD3　ぁ 0E23/0E24　見 0E25/0E28
も 0E26/0E29　お 0E27/0E2A　来 0E5C/0E5E　や 0E5D/0E5F　ま 0E60/0E61　ガ 0E62/08BA　ャ 0E63/0E64　ひ 0E65/0E66
た 0E67/0A32　え 0E68/0E69　悪 0E6A/0E6B　負 0E6C/0E6D　ヤ 0E6E/0E71　応 0E6F/0E72　答 0E70/0E73　ぜ 0E75/087B
あ 0E74/0E76　ば 0EC3/02E6　げ 0EC3/08A1　甘 15AF/15B0　す 1AF3/1AF7　ぬ 0518/1AF8　ほ 1AF9/02E6　ご 1B03/0AC1
ざ 1B04/0AD2　ず 1B05/1AF7　づ 1B07/02E3　び 1B08/0E66　ぎ 1B01/1B10　ぇ 1B12/1B19　ぉ 1B13/1B1A　チ 1B21/084A
ケ 1B1F/1B28　ニ 1B24/1B2B　ヘ 1B30/0895　ワ 1B38/02E3　ハ 1B2E/1B39　ホ 1B31/1B3B　マ 1B32/1B3C　ム 1B33/1B3D
ギ 1B41/0861　ゲ 1B42/1B28　ゴ 1B43/02D5　ジ 1B45/02E5　ズ 1B46/0885　ダ 1B47/0896　デ 1B4A/084A　バ 1B4C/1B39
ボ 1B4E/1B3B　パ 1B4F/1B39　ピ 1B50/1B3A　プ 1B51/02E3　ォ 9B55/1B59　ュ 0150/1B5A　頭 1D66/1D67　出 1D68/1D69
速 1D6A/1D6B　熱 1D6C/1D6D　き 1D6F/1B10　効 1D6E/1D70　頼 1E10/1E12　む 1E11/1E13　一 1E15/0150　横 1E14/1E17
線 1E16/1E18　適 1E19/1E1C　正 1E1A/1E1D　度 1E1B/1E1E　十 1E1F/851C　減 1E20/1E21　味 1E22/1E23　向 1E24/1E25
感 1EA0/1EA1　以 1EA2/1EA3　底 1EA4/1EA6　力 1EA5/1EA7　遊 1EBF/1EC0　本 1EC1/1EC3　当 1EC2/1EC4　教 1EC5/1EC6
真 1EC7/1EC9　子 1EC8/1ECA　死 1ECB/1ECC　並 1ECD/1ECF　屋 1ECE/1ED0　楽 1ED1/1ED2　乗 1ED3/1ED4　達 1ED5/1ED7
勝 1ED6/1ED8　追 1ED9/1EDA　少 1EDB/1EDC　遠 1EDD/1EDF　慮 1EDE/1EE0　消 1EE1/1EE2　思 1EE3/1EE4　信 1EE5/1EE6
右 088E/1F2A　加 1F2B/1F2C　後 1F2D/1F2E　ろ 02C8/1F2F　選 1F30/1F32　択 1F31/1F33　5 1F34/081C　連 1F35/1F36
最 1F37/1F39　終 1F38/1F3A　進 1F76/1F77　回 1F78/1F7A　復 1F79/1F7B　待 1F7C/1F7D　修 1F7E/1F7F　異 1F80/1F82
様 1F81/1F83　合 1F84/15B0　道 1F85/1F87　幅 1F86/1F88　大 1F89/08A5　失 1F8A/1F8B　ぱ 1F8D/02E6　側 1F8C/1F8E
台 1F8F/15B0　炎 1F90/1F91　中 1F92/1F94　盤 1F93/1F95　圧 1F96/1F9C　倒 1F97/1F9D　的 1F98/1F9E　差 1F99/1F9F
確 1F9A/1FA0　保 1F9B/1FA1　全 1FA2/1FA5　開 1FA3/1FA6　戦 1FA4/1FA7　移 1FA8/1FA9　巻 1FAA/1FAC　返 1FAB/1FAD
続 1FAE/1FAF　限 1FB0/1FB2　界 1FB1/1FB3　制 1FB4/1FB5　駆 1FB6/1FB7　敗 1FB8/1FBA　北 1FB9/1FBB　近 1FBC/1FBD
方 1FBE/08BA　絶 1FBF/1FC1　妙 1FC0/1FC2　鋭 1FC3/1FC4　決 1FC5/1FC6　エ 1FC7/097D　踏 1FC8/1FC9　4 1FCA/1FCB
7 1FCC/1FCD　9 1FCE/1FCF　0 1FD0/0E66　維 3294/3296　持 3295/3297　去 3298/3299　激 329A/329B　競 329C/329D
成 329E/32A0　功 329F/32A1　鈍 32A2/32A3　始 32A4/32A5　白 32A6/32A7　勢 32A8/32A9　好 32AA/32AB　息 0AC2/3378
苦 3377/3379　俺 337A/337B　高 337C/337D　舌 337E/15B0　言 337F/3380　恐 3381/3383　奴 3382/3384　然 3385/3386
対 3387/3388　陶 3389/338B　酔 338A/338C　切 338D/338E　元 338F/3390
```

### Where the messages appear

Status: Confirmed.

| Situation | Routine or table | Condition → message |
| --- | --- | --- |
| Start | 0x0862DEC0 | RPM band 0 → 「エンストしそうだ」 "About to stall", 1 → 「パワーバンドに乗っていない」 "Not in the power band", 2 and 4 → 「ホイルスピンをおさえ」 "Keeping wheel spin down", 3 → 「ロケットスタート」 "Rocket start", 5 → 「はげしいホイルスピン」 "Heavy wheel spin". Special messages for rival character IDs 2 and 10; none for 3 and 7 |
| MAP display | Record 'e' | 「MAP表示」 "MAP display" (0x0800C838) after 50 frames. SELECT opens the course map screen |
| Before a corner | Course records | 「ブレーキングは!?」 "Braking?!" in the corner records and 「○コーナー前 走行ラインは!?」 "Before the ○ corner: your line?!" in the '7' and '8' records. After 100 frames, '7' and '8' show 「十字ボタン左右で走行ラインを選択!!」 "Choose your line with left and right on the D-pad!!" (0x0800A2B8) |
| After braking | 0x0862E0A8 | 十分減速 "well slowed" / 適正速度 "right speed" / オーバースピード気味 "slightly too fast" / あきらかにオーバースピード "clearly too fast" (see [Hint after braking](race-mechanics.md#hint-after-braking)) |
| Check result | Table 0x0862E15C (result + 3) | 0 「ラインにのった!!」 "On the line!!", 1 「スピードにのらない!!」 "Not carrying the speed!!", 2 and 3 「アンダーステアだ!!」 "Understeer!!", 4 「オーバースピードだ!!」 "Overspeed!!"; gutter −1 「ラインにのれるか!?」 "Can you hold the line?!", −2 「速度が合わない!!」 "Wrong speed!!", −3 「オーバースピードだ!!」 |
| In the corner | Table 0x0862E20C (result + 7) | 2 「ステアリングをこじり」 "Forcing the steering", 3 「ズルズルふくらんで」 "Sliding wide", 4 and −3 「グリップの回復を待つしかない」 "Nothing to do but wait for grip", −1 「異様な速さでコーナーをクリア」 "Clears the corner at an unbelievable speed", −2 「タイヤをミゾに落とせないまま」 "Without getting the tires into the gutter", −4 to −7 「インのラインをふさがれて」 "The inside line is blocked" (0x0800B078; for the gutter run retry; see [Gutter run retry (cmd 0x20)](race-mechanics.md#gutter-run-retry-cmd-0x20)) |
| Exit | Table 0x0862E2CC | 0 「道幅ギリギリに」 "Using every inch of the road" (0x030060F8 ≤ 15) / 「フルスロットルで立ち上がる」 "Full throttle out of the corner", 1 「コーナーリング速度が遅い」 "Cornering speed is low", 2 「フルスロットル」 "Full throttle", 3 「アウト側を大きくまわり」 "Swinging wide on the outside", 4, −3 and −7 「大きくラインをふくらませ失速」 "Runs wide and loses speed" |
| Gap | Table 0x08759E10 | 0x030060F8 = 0x7F − line (+ random 0 or 1) = the room to the edge of the road. 「すきま Nセンチ!!」 "N cm gap!!" (N = value + 1, up to 10). Shown only when the scene at the corner exit is common record '[' or 'Z' (see [The last corner segment](race-mechanics.md#the-last-corner-segment)) |
| Section changes | Records '!' '#' '$'. 0x0862E3B0 (middle), 0x0862E450 (final) | By the gap (one car = 0x20000): 5 or more 「圧倒的な差」 "an overwhelming lead", 3–4 「炎となり」 "on fire", −1 to 2 「もつれたまま」 "still neck and neck", −2 or less 「巻き返しなるか」 "can they fight back?". Shown for 240 frames |
| Goal | – | 「ゴオオール!!」 "Goooal!!" → 「相手を制して…」 "Beating the rival..." (win) / 「追走むなしく…」 "The chase was in vain..." (loss) |

### The rival's lines in battle

Status: Confirmed.

The 14 entries of the table by character ID at 0x08759F78 (see
[Tables by character ID](data-structures.md#tables-by-character-id)).

| Number | Condition |
| --- | --- |
| 0, 1 | Start (chosen by the line position) |
| 2–6 | By the gap (0x0862E5D8–) |
| 7 | Tire below 50% |
| 8 | Brake below 50% |
| 9 | Spirit 61% or more |
| 10 | Spirit below 20% |
| 11–13 | Result (0x0862E66C, 0x0862E4F0) |

- Apart from the table, special lines are shown at the start for character
  IDs 2, 10, 3 and 7 (see
  [Special handling of character IDs 2, 10, 3 and 7](race-mechanics.md#special-handling-of-character-ids-2-10-3-and-7)):

| Line | Content | Shown by |
| --- | --- | --- |
| 0x08003E20 (Nakazato) | 「遊びじゃねぇ・・・本当の走りを教えてやるぜ！！」 "This isn't a game... I'll show you real driving!!" | 0x086236D0 (IDs 2 and 10, when the course is Akina) |
| 0x08005A40 (Sudo) | 「どうということはない・・・ここではオレが皇帝だ。」 "It's nothing... here, I am the emperor." | 0x086236D0 (IDs 2 and 10, when the course is Irohazaka) |
| 0x08003EC0 (Nakazato) | 「誰だか知らねーが、上等じゃねーか・・・！なめてんじゃねーぞ！！」 "I don't know who you are, but bring it on...! Don't mess with me!!" | 0x0862DFC4 (ID 3) |
| 0x080050E0 (Keisuke) | 「何者だァ・・・？今日は、そんな気分じゃねーんだよ・・・！！」 "Who the hell...? I'm not in the mood today...!!" | 0x0862DFC4 (ID 7) |

- In the table for character ID 0 (Iketani in chapter 0), both start entries
  (0 and 1) are the same line, 0x080034C0 「さぁ！どれだけ走れるか見せてもらおうか！」
  "Now! Let's see how well you can drive!". ID 1 has 0
  「うっしゃー！！頭とったぜーっ！！」 "Yes!! I took the lead!!" and 1
  「くうっ・・・！スタートから出遅れかぁ！！」 "Ugh...! A bad start!!". Entries 2–13 are
  the same for IDs 0 and 1.
- **The table for character ID 15 (the Link battle opponent), 0x08642864**, is
  14 commentary lines (0x08007DE0–0x08008600, every 0xA0;
  「スタートで出遅れた！！／巻き返しなるか！？」 "A bad start!! Can they fight back?!",
  「ブロック成功！！」 "Block successful!!", 「ゴールラインまで／後わずか！！」 "Almost at
  the finish line!!" and so on; all faces are 0). Only this table points to
  these 14 entries, so they never appear in single-player games.

### Unused messages

Status: Confirmed.

- The address of each of the 293 entries from 0x08002090 on (for a 7 × 8
  face, the address of its palette 32 bytes before) was searched for among the
  4-byte-aligned values of the whole ROM (the faces at 0x08001E20–0x0800208F
  are outside this search). Only two have no value pointing to them:
  - **0x0800B398 「アウト側いっぱいを／立ち上がる！！」 "Exiting using the full
    outside!!"**: it sits among the five exit messages (table 0x0862E2CC;
    0x0800B1B8, 0x0800B258, 0x0800B4D8, 0x0800B438, 0x0800B2F8; literals
    0x0863F5BC–0x0863F5D0) but is not chosen for any result. Probably an
    alternative to result 3, 「アウト側を大きく／まわり立ち上がる！！」 "Swinging wide on
    the outside and exiting!!" (0x0800B438) (Speculative).
  - **0x08002814 (a face; palette 0x080027F4)**: a third expression (a
    troubled face) of the person in blue clothes, following the faces of Mako
    & Sayuki (character ID 5, table 0x086424E4; 0x080022C0, 0x08002354,
    0x080023E8, 0x080026CC, 0x08002760). The table for ID 5 uses only five.
    The person in blue clothes is the face of 「いいよ真子！！／死ぬ気で／攻めるよ！！」
    "Go, Mako!! Attack like your life depends on it!!" (0x080040A0), so
    probably Sayuki (Speculative).

## Other strings

Status: Confirmed.

- The only meaningful ASCII string is the save signature
  `INITIAL-D Another Stage for GBA` (0x0801B25C). No developer names or
  comments were found.
- **The standard phone reply 0x0852AD50**: placeholder texts that branch on
  the person being called (0x030067A4): 「相手が不明です。」 "Unknown person.",
  「拓海との電話」 "Call with Takumi", 「池谷との電話」 "Call with Iketani",
  「中里との電話」 "Call with Nakazato" … 「慎吾との電話」 "Call with Shingo" (8
  people). Never shown in normal play (see [Phone](story.md#phone)).
- No code that loads the second font (1,774 tiles at 0x0852CB88–0x0853A947;
  8 × 8, 4bpp, kana first, then kanji) was found. Probably unused
  (Speculative).
  - The only 4-byte-aligned values that point into the range are chance
    values inside image data. Even with 2-byte alignment there are only 37,
    all values inside maps or images. Among the constants in the code areas
    (0x08000000–0x08030000, 0x08090000–0x080B1538, 0x0853B000–0x08556B0C,
    0x08620000–0x08642000), the only one pointing into
    0x0852C000–0x0853AFFF is 0x0853A948 at 0x080AF338 (the sprite routine
    before the start, which follows the font). No address is built from ARM
    immediates (`mov`, `add` and so on) either.
  - The name entry screen (screen mode 7) uses the battle tiles (not the
    second font).

## Music

Status: Confirmed.

- The sound driver is Nintendo's standard **MusicPlayer2000** (m4a). The
  driver code is at about 0x0863B000–0x0863D300, and its identifying constant
  0x68736D53 appears in 21 places at 0x0863B394–0x0863D248. The per-frame
  routine (SoundMain) is 0x0863B324. ARM code calls the veneers 0x0863DA28
  (→ 0x0863C78D, start a song = MPlayStart), 0x0863DA34 (→ 0x0863C871, stop
  = m4aMPlayStop), 0x0863DA40 (→ 0x0863C1F1, m4aMPlayFadeOut), 0x0863DA4C
  (→ 0x0863C201, m4aMPlayFadeOutTemporarily) and others (for the names of
  the parts, see [Sound driver part names](#sound-driver-part-names)).
- Song table 0x080005A4: addresses of 12 songs (u32; songs 0 and 2 have no
  address). It is inside the ARM code and followed directly by code.

### Routines that play and stop music

| Routine | Content | Used by |
| --- | --- | --- |
| 0x0800055C (r4 = song) | Plays song table 0x080005A4[song] on the BGM player (0x03007B60). Does nothing if the address is 0 (songs 0, 2). **Does not restart the song if it is the current song (0x030027B4)** | Code (table below) |
| 0x080004E0 (r0 = song) | The same as 0x0800055C (does not restart the same song), but **stops the BGM if r0 = 0** (0x08000528 → 0x0863DA34) | Script opcode 9 (stored at 0x030066DC and called by the script VM through r1) |
| 0x080004D4 | Sets song = course (0x030047B8) + 3 and goes to 0x080004E0 | Only screen mode 4 (probably unused; Speculative) |
| 0x080005D4 | Stops the BGM and sets the current song to −1 | Title (0x080A5318; before playing song 1), Link Error (0x0844F784) |
| 0x08000A18 | Fades out the BGM (0x0863DA40 → m4aMPlayFadeOut 0x0863C1F0 → MPlayFadeOut 0x0863BFB4, argument 2; stops all tracks when done) and sets the current song to 0 | "Start from the beginning" on the mode select (0x08555960, 0x085559D4, 0x08555EF4) |
| 0x08000A80 (r1 = speed) | Fades out the BGM (0x0863DA4C → m4aMPlayFadeOutTemporarily 0x0863C200; speed in r1; pauses when done and keeps the track flags) and sets the current song to 0 | Goal: after the win or loss sprite (0x080A4050 "Win" 0xFD7 / 0x080A40C8 "Lose" 0xFD6) has been shown for 300 frames, with speed 4 (0x080A40C0; created by the goal routine 0x08635124. The fade-out actually happens only on Akina and Irohazaka; see "Music after the goal" in [Win and loss](race-mechanics.md#win-and-loss)). Ending: 0x080A7E14 (speed 7), 0x080A80D8 (speed 6) |
| 0x0863DAAC (→ 0x0863C18C) | Stops all four players (m4aMPlayAllStop) | START during a battle (0x080A5054; before the pause sound), the result screen initialization 0x08540B10 (modes 23, 28, 33; 0x08540B18; before song 9) |

- How the fade-out of 0x08000A80 proceeds. Confirmed (static analysis).
  m4aMPlayFadeOutTemporarily stores fadeOC = fadeOI = speed and fadeOV =
  0x101 (64 × 4 + the "temporary" flag 1) in the BGM player 0x03007B60. The
  volume is lowered by FadeOutBody (0x0863C8B0), which MPlayMain
  (0x0863B9C4) calls every time unless the player is paused. MPlayMain is
  called inside SoundMain (0x0863B324), and the V-blank handler calls
  SoundMain (0x0863DA70 → 0x0863C04C) at 0x08000E18 **every time** (even
  when the main loop has not set the end-of-frame mark 0x030027A8). → The
  sound fade advances once per V-blank, while sprites and the screen fade
  (0x08028AC4) advance once per main frame. FadeOutBody decrements fadeOC;
  at 0 it resets it to fadeOI, lowers fadeOV by 0x10 and sets the track's
  volX (track +0x13) = fadeOV ÷ 4. With speed 4 that is one step every 4
  V-blanks; from 0x101 in steps of 0x10, step 16 (the 64th V-blank) gives
  fadeOV = 1 and volume 0, and step 17 (the 68th) goes to 0 or below, which
  stops the track sounds and pauses the player (adds 0x80000000 to the
  status; the "temporary" flag keeps the track flags). MPlayStart
  (0x0863C78C) clears fadeOI, so playing the next song before that ends the
  fade there.

- **The "stop" of script opcode 9 does not reset the current song to 0**:
  0x08000534– is `ldr r1,=0x030027B4; mov r0,#0; ldr r0,[r1]`; the `str` that
  should reset the current song is an `ldr`. After stopping, the current song
  (0x030027B4) still holds the previous song, so if the script then asks for
  "the same song as before the stop", it is considered the same song and is
  not played, leaving silence.
  - No effect in normal play. Confirmed (static analysis): each of the four
    uses of song 0 goes straight into a battle with opcode 70(1), and the
    battle setup (0x080A51A8; called by modes 1, 24 and 25) always plays the
    course music (0x080A5200), which overwrites the current song.
  - Bug 9 in [known-bugs.md](known-bugs.md). The same kind of mistake (`ldr`
    for `str`) as the "start from the beginning" initialization (bug 8 in the
    same document).

### Where each song is played

| Song | Code | Script opcode 9 | Situation |
| --- | --- | --- | --- |
| 0 | – | 4 places (chapter 6 0x0847A660, chapter 12 0x084957F8, development 0x0851EB40, 0x0851EC20) | Not a song: **stops the BGM**. Both places in the main story come right after 「速いのが来る・・・！」 "Something fast is coming...!", just before going straight into a battle (chapters 6 and 12). An effect of silence before the battle music |
| 1 | 0x080A5420 (mode 0, title), 0x080A800C (mode 40, ending) | – | Title and ending |
| 2 | – | – | The address is 0. Nothing plays it |
| 3–6 | 0x080A5200 (battle setup 0x080A51A8; modes 1, 24, 25) | – | Course music (Akina, Myogi, Akagi, Irohazaka) |
| 7 | 0x08552FF0 (mode 8, mode select), 0x08026F2C (mode 13, Option), 0x080AF920 (mode 39, Free Battle save slot choice; only for 39), 0x0854D4F0 (mode 19, Free Battle car selection), 0x080AAB94 (mode 18, course selection), 0x0844E654 (mode 21, Link), 0x0854DD88 (mode 20, car selection set C), 0x080AD5D8 (mode 26, Link battle course selection) | – | Menus outside the story. Being the same song, it continues across screens without restarting |
| 8 | – | 22 places | Daytime routine (below) |
| 9 | 0x08540B20 (inside the result screen initialization 0x08540B10; result screens of mode 23 story, 28 Free Battle and 33 Link battle) | 27 places | Meeting the rival on the pass at night (below), result screens |
| 10 | 0x080A5698 (mode 9, GAME OVER) | 49 places | After a battle (below) |
| 11 | 0x0854E658 (mode 36, garage) | 1 place (chapter 19, 0x084B1728) | Garage |

- The story car selection (mode 5), name entry (7), chapter map (3), shop
  (31), phone (15), custom (16), driving techniques (17) and others do not
  change the song (the previous song continues).
- After a battle. Confirmed (static analysis). Not confirmed in an emulator.
  On Akina and Irohazaka, the course music fades out 300 frames after the
  "Win" / "Lose" display at the goal, and the game moves to the result
  screen right after the volume reaches 0 (in the same V-blank in which the
  screen becomes fully black). On Myogi and Akagi, the game moves to the
  result screen before the fade-out starts, and the course music stops
  there without a fade (see "Music after the goal" in
  [Win and loss](race-mechanics.md#win-and-loss)). At the start of the
  result screen (23), 0x08540B10 stops all players and plays song 9; back in
  the script, opcode 9(10) plays song 10 (the current song is song 9, so it
  plays).

### How the script uses the songs

Every chapter of the story script uses the songs in the same pattern:
**start of the chapter (daytime routine) = song 8 → meeting the rival on the
pass at night (before the battle) = song 9 → battle (course music 3–6) →
result screen = song 9 → after the battle (win or loss) = song 10**. The garage time uses song 11. The
mood of the songs (bright, dark and so on) has not been checked by ear (Not
investigated).

- **Song 8 (22 places)**: the start of a chapter, right after the chapter
  number (0x03004838) is set (20 places, in chapters 1–5, 7–9, 11–13, 15,
  17–20 and 22–25). Backgrounds such as 2 and 6 (6 = the gas station by
  day). The others are the very start of a new game (0x084F9D20
  「・・・と言うわけで、今日からここで働く・・・」 "...and so, starting today, I work
  here...") and after the GAME OVER that follows losing the final battle in
  chapter 25 (0x084CD3E4; background 4, the manager:
  「おまえとも今週いっぱいでお別れだな。」 "So this is your last week with us.").
- **Song 9 (27 places)**: scenes of meeting the rival on the pass at night.
  Most come right before a battle, with the course's "before the battle"
  background (9, 11, 13, 15) or opcode 52.
  - Main chapter scripts: chapters 1, 4, 5, 6, 7, 8, 9 (2 places), 12, 15, 19,
    20, 22, 23 and 25, and chapter 0 (0x084FB530, Kenji's introduction).
  - Battles with the person of the appointment (0x0850D4DC–; Iketani,
    Nakazato, Sayuki, Sudo, Keisuke, Shingo): 6 places.
  - Without a battle: chapter 18 (0x084ABD80; at Myogi (background 11),
    meeting Nakazato after 「やけに騒がしいな・・・」 "It's awfully noisy..."), chapter
    24 (0x084C4F8C driving Akina alone → 0x084C5010 meeting Keisuke at Akagi;
    the second is the same song and does not restart).
  - Chapter 6 (0x0847A598) and chapter 12 (0x084956DC) continue with the
    「速いのが来る・・・！」 effect → song 0 stops the music → an immediate battle
    (opcode 70(1)).
  - Development script (0x0851EB70, 0x0851ED28): 2 places.
- **Song 10 (49 places)**: after a battle, in both win and loss scenes, with
  the course's "after the battle" background (10, 12, 14, 16) or opcode 53.
  Main chapter scripts, chapter 0, battles with the person of the
  appointment (18 places; 1–5 per person) and the development script
  (0x0851EE24). Exceptions:
  - The start of chapter 6 (0x0847A52C; the monologue after letting Nakazato
    pass in chapter 5, 「（結局・・・）」 "(In the end...)", 「（気分わりー・・・）」
    "(I feel lousy...)"; background 9). Chapter 6 uses song 10 instead of
    song 8 at its start.
  - After winning the final battle in chapter 25 (0x084CD2FC;
    「こうして俺は、『D』の3番目のドライバーとして選ばれた・・・。」 "And so I was chosen
    as the third driver of 'D'..."). Opcode 69 then enters the GAME OVER
    screen, mode 9, and since the player won, the ending follows (mode 40,
    song 1).
- **Song 11 (1 place)**: in chapter 19, after losing to Sudo and getting his
  number, after the monologue (「（いずれ必ず勝ってみせる・・・！）」 "(Someday I'll
  beat him for sure...!)"), just before the garage time (0x084B1728 → opcode
  25 → opcode 10(29)). The garage (mode 36) also uses song 11, so it simply
  continues.
- Chapters with no opcode 9 at the start. Confirmed (static analysis):
  - **Chapter 16 plays song 10.** In normal play, chapter 16 (0x084A66D0) is
    entered only by the last jump (0x084A40D0) of the path where Keisuke is
    beaten in chapter 15 (otherwise only through the part selection of the
    development menu). That path goes opcode 9(10) after the battle
    (0x084A3E64) → snow → dialogue → chapter 16, with no opcode 9 and no
    screen mode change (opcode 10) in between. Chapter 16 has none either,
    so song 10 continues until opcode 9(8) at the start of chapter 17
    (0x084A7040).
  - **Chapter 21 depends on the result of the race with Sudo in chapter
    19.** Chapter 21 (0x084BAD78; only the call from Shingo) is set as
    Shingo's challenge script with opcode 25 after the race with Sudo in
    chapter 19 (only at 0x084B14F4 for a win and 0x084B173C for a loss) and
    runs with the challenge call at the start of the next garage time (mode
    29). Mode 29 and the challenge call screen (0x08540D28–0x08542700) do not
    change the song (no calls to the routines that play or stop music; the
    ringing is sound effect 7 on player 1, and stopping it with 0x08000614
    touches only players 1–3, not the BGM player). After a win against
    Sudo: opcode 9(10) (0x084B1328) → … → opcode 25 → opcode 10(29), so
    chapter 21 plays song 10. After a loss: opcode 9(10) (0x084B1528) → … →
    opcode 9(11) (0x084B1728) → opcode 25 → opcode 10(29), so chapter 21
    plays song 11. Either way, after chapter 21 ends (opcode 26), the garage
    (mode 36) plays song 11 (0x0854E658). The chapter number 21 lasts only
    for that garage time; the winning path goes on to chapter 22 and the
    losing path to chapter 20, and the chapter number is set again.
  - Chapters 10 and 14 have no place where the chapter number is set.

### Song data

| Song | Header | Tracks | Tempo (loop part) | One loop | Intro | Instruments |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 0x08754734 | 10 | 72 (BPM 144) | 1,920 ticks, about 33.3 s | 876 ticks | 10 kinds in 20–54, 127 |
| 7 | 0x08757FE0 | 5 | 65 (BPM 130) | 768 ticks, about 14.8 s | 0 | 21, 40, 50, 127 |
| 8 | 0x0875855C | 8 | 52 (BPM 104) | 768 ticks = 32 beats, about 18.5 s | 444 ticks | 27–31, 127 |
| 9 | 0x087589B4 | 7 | 60 (BPM 120) | 1,344 ticks = 56 beats, about 28.0 s | 33 ticks | 21, 27, 31, 32, 34, 127 |
| 10 | 0x08758EA4 | 5 | 54 → 55 (BPM 108 → 110) | 1,536 ticks = 64 beats, about 35 s | 252 ticks | 27, 32, 36, 37, 127 |
| 11 | 0x087593B0 | 7 | 60 (BPM 120) | 768 ticks = 32 beats, about 16.0 s | 12 ticks | 36, 40, 61, 62, 127 |

- Song header: [number of tracks, 0, priority (10), reverb (0), address of
  the instrument table, track addresses × number of tracks]. Every song uses
  the same instrument table (0x0864835C). The track data comes before the
  header. Example: song 3 (Akina, 0x08754F44) is `06 00 0A 00`, tempo 150, 6
  tracks (210–461 bytes), and every track loops back to the start of the song
  at the end.
- Every track loops back with B2 (GOTO) to the position after the intro. The
  loop length is the same for every track of a song. Songs 1, 8, 10 and 11
  set the tempo to 125 (BPM 250) at the very start and then change it to the
  value above at once.
- The tempo was calculated as BPM = BB value × 2, with 1 beat = 24 ticks (the
  MusicPlayer2000 convention). Instrument 127 is the drum kit. The kinds,
  ranges and probable roles of the instruments used by the songs are in
  [Instruments in the songs](#instruments-in-the-songs).
- The track commands are the standard ones: BB tempo, BC transpose, BD
  instrument, BE volume, BF pan, C0 pitch bend, C4 vibrato, D0–FF notes,
  80–B0 waits, B2 loop (jumps to a 32-bit address), B1 end and so on.
- Songs, instruments and waveforms are all referred to by 32-bit addresses.

## Sound effects

Status: Confirmed.

### Routines that play sound effects

| Routine | Content | Used by |
| --- | --- | --- |
| 0x08000654 (r0 = number) | Plays sound effect table 0x08000758[number] = [song address, player]. **Number 0 stops all of players 1–3** (0x080006BC). Numbers 0x0B–0x0F are not played if the voice SE option is OFF (0x030044CD). Does nothing if the address is 0 | The script VM (stored at 0x030066D4), the Thumb veneer 0x0863D9F4 |
| 0x080006EC (r4 = number) | The same as 0x08000654 (without the stop for 0) | ARM screen code (157 places) |
| 0x08000740 | Plays the song of sound effect 3 (0x08759428) on player 3 | B in the MAP display (Thumb veneer 0x0863D9DC) |
| 0x08000614 | Stops players 1–3 | Phone (0x080986F0), challenge call screen (0x08541F8C) |

- The sound effect table has 88 entries, 45 of them with an address. Each is
  one track and uses one instrument of its own.
- Playing a new sound effect on the same player stops the previous one (the
  MusicPlayer2000 convention).

### Sound effect list

The names were given from where they are played and the sprites shown with
them. They have not been checked by ear.

| Number | Player | Instrument | Played by | Meaning |
| --- | --- | --- | --- | --- |
| 0 | – | – | The routines of animations 8, 11, 13, 17, 32, 33, 91, 114 and 121 (0x08632454 and others), opcode 20 (0x0862C0FC), 0x086255B0 | Stops all sound effects |
| 1 | 1 | 101 | 42 places in ARM (mostly right after checking the D-pad, L, R or SELECT), the menus of opcodes 12 and 14 (0x0862ADC0), the chapter map (0x0862DA04), the battle command cursor (0x0862E8D4, 0x0862E914) | Cursor movement |
| 2 | 1 | 102 | 51 places in ARM (mostly right after checking A or START), confirming in menus and on the chapter map, confirming a battle command (0x0862583E and 5 others) | Confirm |
| 3 | 1 | 103 | 55 places in ARM (mostly right after checking B), SAVE/LOAD when there is no data | Cancel (also used when something cannot be chosen) |
| 4 | 3 | 110 | 0x080AF228, 0x080AF2F0 | Start countdown (sprites 0xFF5 "5" to 0xFF1 "1"; checked by rendering). The sprite 0x080AF16C driven by the animation of record type 0x01 (see [Start sequence](race-mechanics.md#start-sequence)) |
| 7 | 1 | 107 | Challenge call screen (0x08541E48), script opcode 8 (4 places) | Phone ringing |
| 8 | 1 | 108 | Sprite of the phone (screen mode 15) (played at 0x08098638, stopped at 0x080986F0) | A looping sound. Probably the sound while waiting for the other person to answer a call (Speculative) |
| 9 | 1 | 109 | Challenge call screen (0x0854200C), script opcode 8 (11 places) | Picking up or hanging up the phone |
| 10 | 3 | 111 | 0x080AF30C (when the countdown counter reaches 0; 0x03004890 = 1) | End of the countdown. Played when "GO" (sprite 0xFF0; checked by rendering) is shown. Confirmed (static analysis) |
| 11–15 | 2 | 41–45 | When dialogue text appears (0x0862A88C; table 0x0863E6C0[person] by the speaker 0x030068A4; person 16 (narration) plays nothing) | **The speaker's voice (voice SE).** 11: Itsuki; 12: the main character, Iketani, Keisuke, Kenji, Nakazato, Ryosuke, Shingo, Takumi and Bunta; 13: the manager, Kyoichi and Seiji; 14: Mako and Natsuki; 15: Sayuki (the 17th entry of the table is also 15). The waveform pitch is about 260 Hz for 11–13, about 1,310 Hz for 14 and about 880 Hz for 15 (the two women are higher) |
| 16 | 1 | 46 | Opcode 24 (got a cell phone number; 0x0862B4A0), result screen (0x0853FFA4; together with sprite 0xFE5 "Level Up !!"; checked by rendering) | Got something / level up |
| 18 | 1 | 48 | Opcode 50 (add points; 0x0862BCDC), result screen (0x0853FF3C) | Points |
| 19 | 1 | 49 | Opcode 22 (learned a driving technique; 0x0862B364) | Learned |
| 32, 33, 35, 37 | 1 | 1, 2, 4, 6 | Animation motions (+0x18 of the scene motion type header; played by 0x08639E58 and 0x08639F28; 32, 33 and 35 in 4 entries each, 37 in 10) | Sounds of battle animations. 33 is also played by opcodes 19, 20 and 49 (a car stopping or leaving) and opcode 57 (the motion table of the FC scene) |
| 34 | 1 | 3 | Start of animations 7, 10, 20–25, 38–41, 50, 51, 115–117 and 122–124 (0x086329D4 and 12 other routines) | Start of the animations of checks, line selections, corners and so on |
| 36 | 1 | 5 | Start of animations 48 and 49 (0x08634650, 0x086347AC) | Tire close-up (successful gutter run) |
| 38, 40 | 1 | 7, 9 | During animations 49 and 48 (0x08634618; 38 when the animation progress 0x030069DC is 0x72, 40 at 0x56) | Sounds within the same animation |
| 39 | 3 | 8 | Animations 80, 90, 91, 100, 101, 110 and 111 (0x08635B0C and 6 other routines, including the goal routines 0x08635CBC, 0x086361F0 and 0x0863666C) | Sound of the goal animation |
| 48–87 | 1 | 10–19, 64–77 | See [Engine sound](data-structures.md#engine-sound) | Engine sounds (three per car; only the player's car is heard) |

- Numbers without an address: 0, 5, 6, 17, 20–31, 41–47, 51, 52, 56, 57,
  61–67, 71, 72, 76–80, 83, 84.
- There is no number whose player could not be found (each of the 45 entries
  with an address is played somewhere). Confirmed (the search covered ARM
  `b` and `bl`, Thumb `bl` and calls through 0x030066D4, the motion headers
  of animations and the per-car tables).
- **Script opcode 8 is used in only 15 places, all of them phone scenes**:
  sound effect 7 (ringing) in 4 places and sound effect 9 (picking up or
  hanging up) in 11. They are the "ringing → 「はい、もしもし？」 'Hello?'"
  in chapters 8, 18, 22 and 25 and the ends of those calls, and where the call
  is cut off in chapter 15 (after 「遠く・・聞こえ・・ぇ・・・」 "Can't... hear...
  you..."). Sound effects 7 and 9 are played on the same player 1, so playing
  9 stops the ringing. Besides opcode 8, the script also plays fixed sound
  effects inside the routines of some opcodes (opcodes 22, 24, 50 and others;
  table above).
- **Sound effect 7 = the phone ringing** (from how it is used and the
  features of the waveform; not checked by ear): one track that holds
  instrument 107 (the fixed-pitch waveform 0x08723914, looping, 17,665 bytes
  = 1.68 s) with TIE, and the track also loops. The waveform alternates
  between about 2.0 kHz and about 2.65 kHz at about 14 Hz for about 0.76 s,
  followed by about 0.92 s of silence (see [Free space](rom-map.md#free-space)).
- ARM 0x080253B0 is a place (on the Back Up screen) that plays sound effect 2
  with `mov r4,#2` after `mov r4,#7` (a state number); it is not sound effect
  7.

## Playback settings and instruments

Status: Confirmed.

- Player table 0x08648B08 (4 entries): 0 BGM (0x03007B60, 0x03005220, 10
  tracks), 1 (0x03007BA0, 0x03005540, 8 tracks), 2 (0x03007BE0,
  0x030057C0, 10 tracks), 3 (0x03007C30, 0x03005AE0, 1 track).
- Sound quality setting 0x0093D700 (0x0863C03C): 8-bit output, playback at
  10,512 Hz, master volume 13, 7 simultaneous waveforms (shared with sound
  effects). Plus the four channels square ×2, wave memory ×1 and noise ×1
  (the same sound hardware as the Game Boy).
- Instrument table 0x0864835C (128 entries × 12 bytes): square 57 (type 0x01;
  53 of them empty), fixed-pitch waveforms 40 (0x08), waveforms 23 (0x00),
  wave memory 4 (0x03), square (channel 2) 2 (0x02), noise 1 (0x04), drum kit
  1 (0x80; points to another instrument table 0x086487AC, indexed by key ×
  12; the keys 36 and up used by the songs are 0x0864895C–0x08648B07). For
  what each number holds, see
  [Instrument number assignment](#instrument-number-assignment).
- Waveforms: 73. The 60 pointed to by the instrument table
  (0x08648DFC–0x0872EB5B) and the 13 pointed to by the drum kit
  (0x0872EB5C–0x087538AB) are packed with no gaps. 8-bit, pitch value
  10512 × 1024. A 16-byte header (loop flag, pitch, loop start, length) is
  followed by the waveform. The only header types are 0x00000000 and
  0x40000000 (loop).
- Song and sound effect data (tracks and headers) is at
  0x087538AC–0x08759CF3.
- **0x08648B38–0x08648DF7 is m4a's song table (gSongTable), and the game
  does not use it.** Confirmed (static analysis).
  - Layout: [song header address, player number (u16), another u16] × 88 (8
    bytes each), the same as m4a's Song (header, ms, me); me always equals
    ms (0 or 1). The 33 empty entries point to 0x08648DF8 (8 zero bytes = an
    empty song with 0 tracks).
  - Only the five m4a functions that play by song number read it:
    0x0863C058 (m4aSongNumStart), 0x0863C084 (m4aSongNumStartOrChange),
    0x0863C0D0 (m4aSongNumStartOrContinue), 0x0863C124 (m4aSongNumStop) and
    0x0863C158 (m4aSongNumContinue). Each indexes it by number × 8 and the
    player table 0x08648B08 (gMPlayTable) by ms × 12. **Nothing calls these
    five or holds their addresses** (no Thumb `bl`, none of the ARM veneers
    0x0863DA1C–0x0863DAC0, no address value in the ROM) → the table is read
    neither in normal play nor on the development screens. The game takes
    the song header addresses and players from its own tables (in ARM code:
    0x080005A4 = 12 songs, 0x08000758 = 88 sound effects) and calls the
    veneer 0x0863DA28 → MPlayStart 0x0863C78C directly.
  - Relation of the contents: the 55 non-empty entries are exactly the 10
    songs of the song table 0x080005A4 plus the 45 entries of the sound
    effect table 0x08000758 (the same addresses; no other songs and none
    missing). Numbering and players differ. Songs keep their numbers (1,
    3–11) with ms = 0 (the BGM player 0x03007B60; 0 and 2 are empty). For
    sound effects, the number in this table = the sound effect number + 20
    (1–19 → 21–39), + 8 (32–40 → 40–48), + 2 (48–75 → 50–77) or the same
    (81, 82, 85–87), and ms is always 1 (player 1). The game's own sound
    effect table uses player 2 for the voice SE (11–15) and player 3 for 4,
    10 and 39.
  - → Probably the table was output together with the song data by the
    sound data tool (MusicPlayer2000), and the game kept a separate table on
    the ARM side with different numbering and players (Speculative: how it
    came about).

### Sound driver part names

Status: Confirmed (static analysis).

- The names below were confirmed by comparing the order of functions, the
  shape of the code, the offsets in structs, the constants and the contents
  of the tables with the public m4a decompilation (pret/pokeemerald:
  src/m4a.c, include/gba/m4a_internal.h, src/m4a_tables.c). The names are
  those of pokeemerald (functions beginning with m4a are the public SDK
  names; the others include names given by the decompilation).
- Order of functions (the same as m4a.c): 0x0863BF30 MidiKeyToFreq (pitch
  table 0x08648114, frequency table 0x086481C8; capped at key 178) →
  0x0863BF94 an empty function (only `bx lr`; UnusedDummyFunc) →
  0x0863BF98 MPlayContinue → 0x0863BFB4 MPlayFadeOut → 0x0863BFD4
  m4aSoundInit → 0x0863C04C m4aSoundMain → 0x0863C058–0x0863C158 the five
  song number functions → 0x0863C18C m4aMPlayAllStop → 0x0863C1B8
  m4aMPlayContinue → 0x0863C1C4 m4aMPlayAllContinue → 0x0863C1F0
  m4aMPlayFadeOut → 0x0863C200 m4aMPlayFadeOutTemporarily → 0x0863C220
  m4aMPlayFadeIn (fadeOV = 2, unpauses; never called) → 0x0863C248
  m4aMPlayImmInit → 0x0863C290 MPlayExtender → 0x0863C3AC ClearChain →
  0x0863C3C0 Clear64byte → 0x0863C3D4 SoundInit → 0x0863C4CC SampleFreqSet
  → 0x0863C570 m4aSoundMode … 0x0863C714 MPlayOpen → 0x0863C78C MPlayStart
  → 0x0863C870 m4aMPlayStop → 0x0863C8B0 FadeOutBody → 0x0863C978
  TrkVolPitSet. SoundMain is 0x0863B324, MPlayMain 0x0863B9C4 and
  m4aSoundVSync 0x0863B978.
- MPlayFadeOut (0x0863BFB4): if ident (+0x34) is 0x68736D53, it sets fadeOC
  (+0x26) = fadeOI (+0x24) = speed and fadeOV (+0x28) = 0x100 (64 << 2).
  When done, it clears the flags of all tracks and sets the status to
  0x80000000 (paused) = stops. The path of 0x08000A18 (0x0863DA40 →
  0x0863C1F0 → 0x0863BFB4) is this one. The path of 0x08000A80 (0x0863DA4C
  → 0x0863C200) is m4aMPlayFadeOutTemporarily (fadeOV = 0x101).
- m4aSoundInit (0x0863BFD4): copies SoundMain (0x0863B3A8 → 0x03005B30) →
  SoundInit(0x03006A20) → MPlayExtender(0x03007A60) →
  m4aSoundMode(0x0093D700) → for the four entries of the player table
  0x08648B08: MPlayOpen, +0x0B (unk_B) = table +0x0A, +0x18 (memAccArea) =
  0x03007C20.
- SoundInit (0x0863C3D4): sets DMA1 and DMA2 to FIFO A and B (sources at
  work area +0x350 and +0x980 = the PCM buffers: after 12 channels × 0x40,
  1584 bytes each), stores the work area address at 0x03007FF0, clears
  0xFB0 bytes, sets maxChans 8, masterVolume 15 and others, copies the jump
  table (0x0863B7B4), calls SampleFreqSet(0x40000) and sets ident.
- MPlayExtender (0x0863C290; the four CGB channels gCgbChans 0x03007A60):
  writes SOUNDCNT_X = 0x8F, SOUNDCNT_L = 0, NR12/22/42 = 8, NR14/24/44 =
  0x80, NR30 = 0, NR50 = 0x77, stores the channels at work area +0x1C
  (cgbChans), clears 0x40 × 4 bytes and sets +1 (type) = 1–4 and +0x1C
  (panMask) = 0x11, 0x22, 0x44, 0x88. It replaces nine jump table entries:
  [8] ply_memacc 0x0863D24D, [17] ply_lfos 0x0863BF09, [19] ply_mod
  0x0863BF1D, [28] ply_xcmd 0x0863D3A5, [29] ply_endtie 0x0863BEA1, [30]
  SampleFreqSet 0x0863C4CD, [31] TrackStop 0x0863BC2D, [32] FadeOutBody
  0x0863C8B1, [33] TrkVolPitSet 0x0863C979. The order of the source jump
  table 0x08648084 (36 entries; gMPlayJumpTableTemplate) is also the same
  (ply_fine of [0] also appears at 5–8, 21, 22, 24–26 and 28).
- memAccArea (gMPlayMemAccArea 0x03007C20, size 0x10): used only by
  ply_memacc (0x0863D24C; jump table [8]), which reads and writes the
  address at +0x18 plus an argument.
- xcmd table (gXcmdTable 0x0864832C): ply_xcmd (0x0863D3A4; jump table
  [28]) calls the entry numbered by the next byte. 12 entries: [0] = [3] =
  0x0863D3C5 (ply_xxx: calls jump table [0] = ply_fine), [10] (0x0863D49D)
  stores the next byte in track +0x26 (tone.length) and [11] (0x0863D4B1)
  in +0x27 (tone.pan_sweep) = ply_xleng, ply_xswee.
- Tables (0x08648114–0x0864835B, packed in this order): gScaleTable 180,
  gFreqTable 12, gPcmSamplesPerVBlankTable 12 (96–704), gCgbScaleTable 132,
  gCgbFreqTable 12 (−2004 to −1062), gNoiseTable 60, gCgb3Vol 16,
  gClockTable 49 (+ 3 zero bytes), gXcmdTable 12. The same order and values
  as m4a_tables.c.
- Structs: MusicPlayerInfo (0x40; +0x18 memAccArea, +0x24–+0x28 fadeOI,
  fadeOC, fadeOV, +0x2C tracks, +0x34 ident), track (0x50; +0x13 volX,
  +0x24 tone, +0x40 cmdPtr), CgbChannel (0x40), SoundInfo (0xFB0 = 0x350 +
  1584 × 2; +0x1C cgbChans, +0x20 MPlayMainHead, +0x34 jump table), Song
  (8), MusicPlayer (12). Constants FADE_IN = 2, TEMPORARY_FADE = 1,
  FADE_VOL_SHIFT = 2, pause 0x80000000.
- RAM names: 0x03005B30 copy of SoundMainRAM, 0x03006A20 gSoundInfo,
  0x030079D0 gMPlayJumpTable, 0x03007A60 gCgbChans, 0x03007B60, 0x03007BA0,
  0x03007BE0, 0x03007C30 music players (MusicPlayerInfo), 0x03007C20
  gMPlayMemAccArea, 0x03007FF0 SOUND_INFO_PTR (see [ram-map.md](ram-map.md)).
  ROM: 0x08648084 gMPlayJumpTableTemplate, 0x08648B08 gMPlayTable,
  0x08648B38 gSongTable.
- Differences from pokeemerald (apparently an older version; they do not
  affect the names): MPlayContinue, MPlayFadeOut and others have no ident
  lock (adding 1 to ident and restoring it at the end); the xcmd table has
  12 entries (pokeemerald has 14, with ply_xwait and ply_xcmd_0D); there is
  no gDeltaEncodingTable (16 bytes) between the source jump table and
  gScaleTable; the copy of SoundMain is 0x400 bytes (0x800 in pokeemerald);
  there is no music player for Pokémon cries. The value given to
  m4aSoundMode is a per-game setting.

### Instrument number assignment

Status: Confirmed.

- The instrument table (128 entries) is grouped by number into **sound
  effects, songs and empty**. It does not follow the General MIDI order (the
  standard instruments 0–127; for example, the Akina song uses 20–26 and song
  8 uses 27–31 in a row).

| Number | Content |
| --- | --- |
| 0, 13, 14, 17, 18, 47, 53, 56–60, 78–100, 104–106, 112–126 | Empty (a fixed form: square 50%, ADSR 0/0/15/0; used by no song or sound effect) |
| 1–9 | Waveforms of sound effects 32–40 (battle animations) |
| 10–12, 15, 16, 19, 64–77 | Engine sounds (see [Engine sound](data-structures.md#engine-sound)) |
| 20–34, 36–40, 50–52, 54, 55, 61, 62 | Song instruments (see [Instruments in the songs](#instruments-in-the-songs)) |
| 35 | Wave memory triangle wave. Not used |
| 41–45 | Voice SE (sound effects 11–15) |
| 46, 48, 49 | Sound effects 16, 18, 19 (level up, points, driving technique) |
| 63 | The same waveform as 36 with a different release (127). Not used |
| 101–103, 107–111 | Sound effects 1–3 and 7–10 (cursor, confirm, cancel, phone, countdown) |
| 127 | Drum kit (0x086487AC; the songs use keys 36–48) |

- There is a rule between sound effect numbers and instrument numbers: sound
  effect n (1–10) → instrument 100 + n (110 and 111 for 4 and 10), sound
  effects 32–40 → instruments 1–9, sound effects 11–19 → instrument 30 + n.
  Each sound effect uses one instrument of its own.

### Instruments in the songs

Status: Confirmed (data) / Speculative (roles).

- **The instrument names have not been decided** (Not investigated). Static
  analysis alone cannot decide them (the waveforms have to be heard). By the
  author's decision, this section covers what the data can confirm (kind,
  waveform, songs and range) and the roles guessed from it.

| Instrument | Kind | Waveform features | Songs | Range (center) | Probable role |
| --- | --- | --- | --- | --- | --- |
| 20 | Wave memory (a square with half at maximum) | – | 1, 3, 4, 5 | B3–G7 (F#5) | High melody |
| 21 | Square 1 (25%) | – | 3, 7, 9 | C2–D#5 (D#3) | Low accompaniment, bass |
| 22 | Square 2 (50%) | – | 1, 3, 4, 5, 6 | C2–A#6 (B4) | Melody, accompaniment |
| 23 | Waveform (one-shot, 0.98 s, quick decay) | 10,512 Hz | 1, 3, 4 | F#3–C6 (G4) | Decaying sound (piano or guitar type) |
| 24, 26 | Waveform (the same waveform 0x08694058, looping, 0.75 s; 24 has release 216) | 10,512 Hz, C5 | 3 | F3–D5 | Sustained sound |
| 25 | Wave memory (a smooth hump) | – | 3 | D6–G7 (D7) | High soft sound |
| 27 | Wave memory (a square with a quarter at maximum) | – | 8, 9, 10 | F#2–A3 (A#2) | Bass |
| 28 | Waveform (one-shot, 0.97 s) | 6,250 Hz | 8 | G4–A4 | – |
| 29 | Waveform (looping, 0.42 s, release 165) | 6,250 Hz, C4 | 8 | G4–D5 | Sustained sound |
| 30 | Waveform (one-shot, 0.57 s) | 10,512 Hz, C4 | 8 | C3–F4 (G#3) | – |
| 31 | Waveform (one-shot, 1.02 s) | 10,512 Hz | 8, 9 | C4–C#4 (only 6 notes) | Accent sound (hit or cymbal type) |
| 32 | Waveform (looping, 1.88 s, slow attack, release 216) | 5,256 Hz, C5 | 9, 10 | F4–F5 (C5) | Pad or strings type |
| 33 | Waveform (looping, 3.10 s) | 2,950 Hz, C4 | 1 | F5–G6 | Sustained sound |
| 34 | Square 2 (25%) | – | 9 | G3–F5 (F4) | Melody |
| 36 | Waveform (one-shot, 1.53 s, decaying) | 7,875 Hz, C5 | 1, 5, 6, 10, 11 | G1–F5 (G4) | Decaying sound |
| 37 | Square 1 (25%, decay 3, sustain 0, release 5) | – | 10 | F3–C5 | Short plucked sound |
| 38 | Waveform (looping, 0.64 s) | 7,016 Hz, C4 | 6 | A#3–A#5 (A4) | Sustained sound |
| 39 | Square 1 (25%, decay 2, sustain 0) | – | 6 | C5–A#6 (G5) | Short high sound (arpeggio) |
| 40 | Noise (decay 3, sustain 0) | – | 1, 5, 6, 7, 11 | – | Noise drum (hi-hat and the like) |
| 50 | Waveform (looping, 0.45 s, release 127) | 11,799 Hz, C4 | 7 | C2–F4 (A#3) | Bass |
| 51 | Fixed-pitch waveform (one-shot, 1.71 s) | 10,512 Hz | 1 | Only 8 notes | Accent sound |
| 52, 55 | Waveform (the same waveform 0x086B6D28, looping, 1.59 s; 52 has release 165) | 5,900 Hz, C3 | 1, 4, 5 / 5 | F3–G5 | Sustained sound (chords) |
| 54 | Square 1 (50%, the same form as the empty entries) | – | 1, 4, 5 | C2–B3 (G#2) | Bass |
| 61 | Waveform (one-shot, 0.58 s) | **44,100 Hz**, C5 | 11 | B3–C5 (F4) | Short strong sound (brass type) |
| 62 | Waveform (looping, 2.23 s, release 127) | 7,016 Hz, C4 | 11 | D5–A#5 | Sustained sound |

- "C4" and "C5" in the waveform features are the base pitch of the waveform
  (the period found by autocorrelation). All are around 260 Hz or around
  525 Hz, recorded at almost exactly C4 or C5.
- Only 61 is 44,100 Hz, finer than the other waveforms (2,500–12,501 Hz).
- To name the instruments, exporting the waveforms as WAV files and listening
  to them is the reliable way (a static job that needs no emulator).

### Drum kit (instrument 127)

Status: Confirmed (data) / Speculative (names).

| Key | Length | Uses | Guess |
| --- | --- | --- | --- |
| 36 | 0.39 s | 86 | Bass drum |
| 37 | 1.35 s | 33 | – |
| 38 | 0.39 s | 91 | Snare |
| 39 | 1.28 s | 3 | – |
| 40 | 2.33 s | 12 | – |
| 41 | 4.00 s (slow decay) | 7 | Cymbal |
| 42 | 0.17 s | 232 | Hi-hat (closed) |
| 43 | 1.09 s | 36 | Tom |
| 44 | 0.12 s | 406 | Hi-hat |
| 45 | 0.09 s | 16 | – |
| 46 | 0.16 s | 32 | Hi-hat (open) or similar |
| 47 | 1.34 s | 1 | – |
| 48 | 1.62 s | 33 | Tom or cymbal |

- All are fixed-pitch waveforms (10,512 Hz). 36, 38, 42 and 44 match the
  General MIDI drum layout, so probably only the drums follow a layout close
  to GM (Speculative). 41 (a tom in GM) is a long 4-second sound and does not
  match.
