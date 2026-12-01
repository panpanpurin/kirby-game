# OAC-Kirby-Assembly

Kirby's Adventure style game written in RISC-V assembly, made as a project for the Computer Organization and Architecture (OAC) course at UnB.

![Gameplay](docs/gameplay.gif)

![Boss fight](docs/boss.gif)

![Title](docs/screenshots/title.png) ![Gameplay](docs/screenshots/gameplay.png) ![Victory](docs/screenshots/victory.png)

## How to run

Run `run.bat`, or:

```
tools\fpgrars-x86_64-pc-windows-gnu.exe main.asm
```

## Controls

| Key | Action |
|---|---|
| a / d | walk |
| w or space | jump, press again in the air to float. Enter a door. Start on the title screen |
| k | hold to inhale enemies, press again to spit a star |
| s | swallow / stop floating |
| p or Esc | pause |

Kirby has 6 health and 3 lives. Swallowing an enemy gives 100 points, killing one with a star 200, and reaching the door 1000. There are 2 levels. At the end of level 2 there is a boss: inhale its fireballs and spit them back as stars (6 hits). The door only opens after it's beaten.

## Folders

```
main.asm   main loop, constants, levels table
src/       game code
data/      maps, sprites and enemy lists (.s)
lib/       course library (MACROSv24.s, SYSTEMv24.s)
assets/    .bmp images and their .mif/.bin
tools/     FPGRARS and image converters
docs/      screenshots and gifs
```

| File | |
|---|---|
| src/game.s | game states, levels, lives, score |
| src/hud.s | HUD, title screen and overlays |
| src/input.s | keyboard |
| src/player.s | Kirby movement and physics |
| src/tiles.s | collision map |
| src/animation.s | Kirby animation |
| src/enemies.s | enemies and the boss fireballs |
| src/boss.s | boss |
| src/combat.s | health, inhale/spit, star |
| src/audio.s | music and sound effects |
| src/render.s | map, sprite and rectangle drawing |

## Images

Images are in `assets/`. After editing one, convert it with:

```
tools\convert_images.bat kirby_sheet
```

This writes `data/kirby_sheet.s` and the .mif/.bin files. Without a name it converts everything. The image width has to be a multiple of 4.

- `level1_collision.bmp`: 1 pixel = one 8x8 tile. Black is empty, white is solid, red is the door.
- `kirby_sheet.bmp`: 13 frames of 16x16 stacked vertically (idle, blink, walk x4, jump, fall, float x2, inhale, full, hurt). Draw facing right. Color RGB(109, 145, 170) is transparent.
- `enemies_sheet.bmp`: walker x2, jumper x2, flyer x2, fireball x2, poof.
- `boss_sheet.bmp`: 32x32 frames: idle, jump, hurt.

Enemy positions are in `data/level1_enemies.s` and `data/level2_enemies.s`.

## Adding a level

1. Draw the background (168 px tall) and the collision map, put them in `assets/` and convert them.
2. Make an enemy list in `data/`.
3. Include the files in `main.asm`, add a line to `levels` and increase `LEVEL_COUNT`. The last two numbers of the line are the boss position (0, 0 = no boss).

## Sound

Tracks are in `src/audio.s` as `pitch, duration` pairs (60 = middle C, 0 = rest). To play a sound effect: `la a0, sfx_name` then `call PlaySfx`.

## Notes

- s0, s1 and s2 are used by the main loop, don't use them elsewhere.
- FPGRARS needs a `.eqv` to be defined before it is used, and doesn't accept negative constants in `addi`.
- The first `ecall 31` takes about 1 s in FPGRARS, so `WarmUpAudio` runs it at startup.

## Credits

- Kirby and Kirby's Adventure are trademarks of Nintendo and HAL Laboratory. The level 1 background (Vegetable Valley) and the Kirby sprite are based on Kirby's Adventure (HAL Laboratory / Nintendo, 1993).
- MACROSv24.s / SYSTEMv24.s: Prof. Marcus Vinicius Lamar (UnB). The text font in the library is the ZX Spectrum font.
- [FPGRARS](https://github.com/LeoRiether/FPGRARS): Leonardo Riether.
- bmp2oac2 / bmp2isc: image converters used in the OAC course.

This is a non-commercial fan game made for a university course. It is not affiliated with or endorsed by Nintendo or HAL Laboratory.
