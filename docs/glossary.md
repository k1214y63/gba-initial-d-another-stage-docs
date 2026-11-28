# Glossary

Japanese–English glossary for *Initial D: Another Stage* (GBA).

The game was released only in Japan, so it has no official English terms.
The English terms below are the ones used in these documents.

- **Source** shows where the English term comes from:
  - *Fan* – a term used by English-speaking fans of the series (see Sources).
  - *Proposed* – chosen for these documents.
  - *Name* – a proper noun in its common English spelling, given name first.
  - *In-game* – English text that the game itself shows.
- Romanization is Hepburn without macrons (long vowels are not marked),
  for example *Ryosuke*, *Myogi*, *burekingu*.
- In the documents, in-game text is quoted in Japanese followed by an English
  translation, for example 「ブレーキングは!?」 "Braking?!". The
  translations are for reference only.

> Terms may change to match the English fan translation once it is released.

## Race mechanics

| Japanese | English | Source | Notes |
| --- | --- | --- | --- |
| 走者構造体 | runner struct | Proposed | One per car (`0xA0` bytes) |
| バトル構造体 | battle struct (BS) | Proposed | One per car (`0x88` bytes) |
| 性能値 | stat | Proposed | Raw car values such as power or tire |
| 総合値 | rating | Proposed | S1, S2, S3 below |
| 加速の総合値（S1） | acceleration rating (S1) | Proposed | |
| ブレーキングの総合値（S2） | braking rating (S2) | Proposed | |
| コーナリングの総合値（S3） | cornering rating (S3) | Proposed | |
| スタート（回転数合わせ） | start (rev matching) | Proposed | |
| スタートの型 | start type | Proposed | How the rival sets its RPM at the start |
| 直線区間 | straight section | Proposed | |
| 区間の最高速度 | section top speed | Proposed | BS `+0x44` |
| ブレーキング区間 | braking section | Proposed | |
| 制動量 | braking amount | Proposed | Speed lost in a braking section |
| コーナーの判定 | corner check | Proposed | |
| 判定の幅 | check window | Proposed | |
| 限界速度 | corner speed limit | Proposed | |
| コーナーの区切り | corner segment | Proposed | A corner is driven in four segments |
| 加速を始める位置 | acceleration start | Proposed | Point in a corner where the car starts accelerating |
| 走行ライン・ライン | line | Proposed | Lateral position on the road (−127 to 127) |
| ライン選び | line selection | Proposed | Records '7' and '8' |
| メニューの制限時間 | menu time limit | Proposed | 3000 = 1 second |
| 車間 | gap | Proposed | Measured in car lengths (`0x20000` = one car) |
| ブロック | block | Proposed | A car behind on the same line cannot pass |
| ラバーバンド | rubber banding | Proposed | The gap is capped at 5 cars |
| スピリット | spirit | Proposed | In-game gauge |
| コマンド | command | Proposed | Driving action chosen at a corner (0–31 in the cost table) |
| ドラテク（ドライビングテクニック） | driving technique | Proposed | Commands that must be learned first |
| テクニック | technique | Proposed | Commands 11, 12 and 15, offered when 「つかわない」 "don't use" is chosen |
| コスト | cost | Proposed | Tire, brake and spirit consumed by a command |
| コスト表・区間の表 | cost table, segment table | Proposed | `0x0863F6EC`, `0x0863F9EC` |
| ヒント | hint | Proposed | Message shown after braking |
| ミゾ | gutter | Fan | A drainage gutter on the inside of some corners |
| タイヤ | tire | Proposed | |
| ブレーキ（耐久） | brake (durability) | Proposed | |
| チューニングポイント | tuning points | Proposed | |
| プレイヤーレベル | player level | Proposed | Max 120 |
| 経験値の端数 | experience remainder | Proposed | `0x03004630`; always 0 in normal play |
| 勝敗 | result (win or loss) | Proposed | `0x03004648` |
| 思考の表 | AI table | Proposed | Per-character rival behavior |
| 相手の思考 | rival AI | Proposed | |

## Course records

| Japanese | English | Source | Notes |
| --- | --- | --- | --- |
| コースの記録 | course record | Proposed | One 16-byte entry of the course data |
| 記録の種類 | record type | Proposed | The first byte of a record, for example ')' or 'C' |
| 判定の記録 | check record | Proposed | Records 'C'–'F' |
| 共通の記録（の並び） | common record (list) | Proposed | Records called from the middle of a course |
| コースの形の図 | course shape diagram | Proposed | The 7 × 8 image in the small window on the left |
| MAP表示 | MAP display | Proposed | Record 'e'; SELECT opens the course map |
| コースの地図の画面 | course map screen | Proposed | |
| 区間の切り替え | section change | Proposed | Records '!', '#' and '$' |

## Commands

The Japanese names come from the name maps (`0x08008F98` + command ×
`0x38`) pointed to by the cost table; most were also matched with the
in-game menus. The names of 21, 22 and 23 were also checked in the narration
shown when they are learned. See
[Command numbers and names](race-mechanics.md#command-numbers-and-names).

| ID | Japanese | Romanization | English | Source | Notes |
| --- | --- | --- | --- | --- | --- |
| 0 | ドラテクは使わない | dorateku wa tsukawanai | don't use a driving technique | Proposed | |
| 1 | アクセルオフ | akuseru ofu | throttle off | Proposed | |
| 2 | 軽くブレーキング | karuku burekingu | light braking | Proposed | |
| 3 | 早めにブレーキング | hayame ni burekingu | early braking | Proposed | |
| 4 | 突っ込んでブレーキング | tsukkonde burekingu | late braking | Proposed | |
| 5 | 相手より遅らせる | aite yori okuraseru | brake later than the rival | Proposed | |
| 6 | ふつうにブレーキング | futsu ni burekingu | normal braking (tight corner) | Proposed | |
| 7 | ふつうにブレーキング | futsu ni burekingu | normal braking (gentle corner) | Proposed | |
| 8, 30 | ラインクロス攻撃 | rain kurosu kogeki | line-cross attack | Proposed | 30 is the version for gentle corners |
| 9 | フェイントモーション | feinto moshon | feint motion | Proposed | |
| 10 | 左足ブレーキ | hidari-ashi bureki | left-foot braking | Proposed | |
| 11 | インベタで曲がる | inbeta de magaru | hug the inside | Proposed | |
| 12 | インを抜けてアウトへ | in o nukete auto e | in to out | Proposed | |
| 13 | インのラインをしめる | in no rain o shimeru | close the inside line | Proposed | Rival only |
| 14 | 外からかぶせる | soto kara kabuseru | cover from the outside | Proposed | Unused |
| 15 | インに入るのを遅らせる | in ni hairu no o okuraseru | late turn-in | Proposed | |
| 16 | サイドブレーキドリフト | saido bureki dorifuto | handbrake drift | Proposed | |
| 17 | シフトロックドリフト | shifuto rokku dorifuto | shift-lock drift | Proposed | Unused (name only) |
| 18 | ブレーキングドリフト | burekingu dorifuto | braking drift | Proposed | |
| 19 | ゼロカウンタードリフト | zero kaunta dorifuto | zero-countersteer drift | Proposed | |
| 20 | 慣性ドリフト | kansei dorifuto | inertia drift | Proposed | |
| 21 | タックイン | takku in | tuck-in | Proposed | FF version of 19 |
| 22 | 逆ドリフト | gyaku dorifuto | reverse drift | Proposed | |
| 23 | Fドリ | efu dori | F-drift | Proposed | FF version of 18 |
| 24 | つかわない | tsukawanai | don't use | Proposed | In the gutter menu |
| 25 | 突っ込み重視ミゾ落とし | tsukkomi jushi mizo-otoshi | gutter run (entry focus) | Fan + Proposed | |
| 26 | 立ち上り重視ミゾ落とし | tachiagari jushi mizo-otoshi | gutter run (exit focus) | Fan + Proposed | |

IDs 27–29 and 31 have no name and are applied after the corner check (27
overspeed large, 28 overspeed small, 29 overspeed medium, 31 gutter run
failure). ID 32 (`0x20`) is used only inside the gutter run retry and is
cleared at once. See [After the corner check](race-mechanics.md#after-the-corner-check).

## Corner check results

These are the internal result codes. The messages shown in the game are
different; see [Where the messages appear](text-and-script.md#where-the-messages-appear).

| Code | English | Japanese (used in these documents) |
| --- | --- | --- |
| 0 | success | 成功 |
| 1 | too slow | 遅すぎ |
| 2 | overspeed (small) | オーバースピード小 |
| 3 | overspeed (medium) | オーバースピード中 |
| 4 | overspeed (large) | オーバースピード大 |
| −1 | gutter run success | ミゾ成功 |
| −2 | gutter run failure | ミゾ失敗 |
| −3 | gutter run, overspeed (large) | ミゾ・オーバースピード大 |
| −4 | blocked gutter run (handled as a failure; never occurs) | ミゾのやり直し・失敗 |
| −5 | blocked gutter run, overspeed (small) | ミゾのやり直し・オーバースピード小 |
| −6 | blocked gutter run, overspeed (medium) | ミゾのやり直し・オーバースピード中 |
| −7 | blocked gutter run, overspeed (large) | ミゾのやり直し・オーバースピード大 |

−4 to −7 are the results of the gutter run retry (cmd `0x20`), done when a
gutter run succeeded but the rival blocked the inside. See
[Gutter run retry (cmd 0x20)](race-mechanics.md#gutter-run-retry-cmd-0x20).

## Hints after braking

| Value | Japanese (in-game) | English | Source |
| --- | --- | --- | --- |
| 0 | 適正速度 | right speed | Proposed |
| 1 | 十分減速 | well slowed | Proposed |
| 2 | オーバースピード気味 | slightly too fast | Proposed |
| 3 | あきらかにオーバースピード | clearly too fast | Proposed |

## Story and screens

| Japanese | English | Source | Notes |
| --- | --- | --- | --- |
| 画面モード | screen mode | Proposed | `0x030027AC`; 44 screens |
| モードセレクト | mode select | Proposed | The title menu (Story, Free Battle, Link, Option) |
| ストーリー（Story） | Story | In-game | Mode select item |
| フリーバトル（Free Battle） | Free Battle | In-game | Mode select item |
| 通信対戦 | Link battle | Proposed | Two-player battle over the link cable |
| はじめから | start from the beginning | Proposed | Starting a new story |
| 章 | chapter | Proposed | 0–25 (`0x03004838`) |
| 章の地図 | chapter map | Proposed | Places to visit in a chapter |
| ガレージの時間 | garage time | Proposed | The part of a story day spent in the garage |
| 挑戦の電話 | challenge call | Proposed | A call from a rival at the start of the garage time |
| 携帯電話・電話帳 | cell phone, phone book | Proposed | |
| 約束 | appointment | Proposed | A battle arranged by phone or challenge |
| 世間話 | small talk | Proposed | A choice in the conversation with the manager |
| 台本 | script | Proposed | The story script |
| 命令（台本の） | opcode | Proposed | 74 script opcodes; "command" is used only for the race |
| 開発用のメニュー | development menu | Proposed | Not reachable in the retail game |
| オートセーブ | auto save | Proposed | Option item |
| キャラID | character ID | Proposed | 0–14 (15 for the Link battle opponent) |
| 人物番号 | person number | Proposed | 1–15 (× 16 in the script) |
| 枠 | slot | Proposed | Free Battle opponents and their tables (0–8) |
| スロット・データ | save slot | Proposed | Save data 1–3 |
| ノーマル車 | normal car | Proposed | A stock car in Free Battle |
| データの車 | saved car | Proposed | A car from a save slot in Free Battle |
| キャラクター車 | character car | Proposed | Cars in the table at `0x080A4B68` |
| 主人公 | main character | Proposed | The player's character |

## Graphics and sound

| Japanese | English | Source | Notes |
| --- | --- | --- | --- |
| 表示物 | sprite | Proposed | |
| 名前札 | name tag | Proposed | The speaker's name in dialogue |
| 会話の顔 | dialogue face | Proposed | |
| 場面 | scene | Proposed | Background number of a race animation |
| 演出 | animation | Proposed | Background and sprite motion shown for a record |
| 一枚絵 | illustration | Proposed | Large 4bpp images for race scenes and the script |
| タイヤのアップ | tire close-up | Proposed | A race animation built from body, tire and shadow sprites |
| 試合用のタイル | battle tiles | Proposed | 4bpp tiles at `0x0802FB28` |
| 256色のタイル置き場 | 256-color tile store | Proposed | `0x08556B0C`–`0x08622C4B` |
| 試合中のメッセージ | battle message | Proposed | |
| 試合中の台詞 | lines in battle | Proposed | |
| 曲 | song | Proposed | |
| 効果音 | sound effect | Proposed | |
| ボイスSE | voice SE | Proposed | Option item; the speaker's voice in dialogue |
| 再生枠 | music player | Proposed | m4a MusicPlayer |
| 音色 | instrument | Proposed | |
| 風花 | wind-blown snow | Proposed | *kazahana* |

## Courses

| Japanese | English | Source |
| --- | --- | --- |
| 秋名 | Akina | Name |
| 妙義 | Myogi | Name |
| 赤城 | Akagi | Name |
| いろは坂 | Irohazaka | Name |

## Characters

| Japanese | English | Source |
| --- | --- | --- |
| 藤原拓海 | Takumi Fujiwara | Name |
| 藤原文太 | Bunta Fujiwara | Name |
| 高橋啓介 | Keisuke Takahashi | Name |
| 高橋涼介 | Ryosuke Takahashi | Name |
| 中里毅 | Takeshi Nakazato | Name |
| 庄司慎吾 | Shingo Shoji | Name |
| 池谷浩一郎 | Koichiro Iketani | Name |
| 武内樹 | Itsuki Takeuchi | Name |
| 健二 | Kenji | Name |
| 須藤京一 | Kyoichi Sudo | Name |
| 岩城清次 | Seiji Iwaki | Name |
| 佐藤真子 | Mako Sato | Name |
| 沙雪 | Sayuki | Name |
| 茂木なつき | Natsuki Mogi | Name |
| 店長（立花祐一） | the gas station manager (Yuichi Tachibana) | Name |

## Cars

| In the documents | Car |
| --- | --- |
| AE86 | Toyota Sprinter Trueno (AE86) |
| S13 | Nissan Silvia (S13) |
| BNR32 | Nissan Skyline GT-R (BNR32) |
| EVOIII | Mitsubishi Lancer Evolution III |
| FD3S | Mazda RX-7 (FD3S) |
| FC3S | Mazda RX-7 (FC3S) |
| SILEIGHTY | Sileighty (a Nissan 180SX with an S13 Silvia front end) |
| EG-6 | Honda Civic SiR-II (EG6) |

## Status labels

| Japanese | English |
| --- | --- |
| 確定 | Confirmed |
| 推測 | Speculative |
| 未調査 | Not investigated |
| 実機でも確認 | also confirmed in an emulator |
| 実機では未確認 | not confirmed in an emulator |

## Sources

- *gutter run*: used in the English Wikipedia article
  [Initial D](https://en.wikipedia.org/wiki/Initial_D).
