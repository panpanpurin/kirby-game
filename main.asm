# Kirby - RISC-V (RV32IM)
# run: run.bat

.eqv SCREEN_WIDTH	320
.eqv MAP_SCREEN_Y	30		# map starts at this row
.eqv SPRITE_SIZE	16
.eqv TRANSPARENT_COLOR	163		# not drawn
.eqv COLOR_BLACK	0
.eqv FRAME_MS		33		# ~30 frames per second
.eqv CAMERA_OFFSET	152		# (320 - 16) / 2

# game states
.eqv STATE_TITLE	0
.eqv STATE_PLAYING	1
.eqv STATE_PAUSED	2
.eqv STATE_LEVEL_CLEAR	3
.eqv STATE_GAME_OVER	4
.eqv STATE_VICTORY	5

.eqv LEVEL_COUNT	2

.include "lib/MACROSv24.s"

.data
# levels: map, collision, enemies, start x, start y, music, boss x, boss y (0 = no boss)
levels:
	.word level1_map, level1_collision, level1_enemies, 40, 100, music_level1, 0, 0
	.word level2_map, level2_collision, level2_enemies, 40, 100, music_level2, 920, 80

# current level
level_map:		.word level1_map
level_collision:	.word level1_collision
level_spawns:		.word level1_enemies
level_music:		.word music_level1

camera_x:	.word 0
frame_count:	.word 0

	.include "data/level1_map.s"
	.include "data/kirby_sheet.s"
	.include "data/enemies_sheet.s"
	.include "data/star.s"
	.include "data/boss_sheet.s"
	.include "data/level1_enemies.s"
	.include "data/level2_enemies.s"
	.include "data/level1_collision.s"
	.include "data/level2_map.s"
	.include "data/level2_collision.s"
	.align 2

.text

# s0 = frame on screen, s1 = frame being drawn, s2 = frame start time
Setup:
	call	WarmUpAudio
	li	a0, 0
	call	LoadLevel
	call	RestartLevel
	li	s0, 0
	li	t0, VGAFRAMESELECT
	sw	s0, 0(t0)

GameLoop:
	li	a7, 30
	ecall				# a0 = current time in ms
	mv	s2, a0
	la	t0, frame_count
	lw	t1, 0(t0)
	addi	t1, t1, 1
	sw	t1, 0(t0)

	call	ReadInput
	xori	s1, s0, 1		# draw on the other frame

	la	t0, game_state
	lw	t0, 0(t0)
	li	t1, STATE_TITLE
	beq	t0, t1, LoopTitle
	li	t1, STATE_PLAYING
	beq	t0, t1, LoopPlaying
	li	t1, STATE_PAUSED
	beq	t0, t1, LoopPaused
	li	t1, STATE_LEVEL_CLEAR
	beq	t0, t1, LoopLevelClear
	li	t1, STATE_GAME_OVER
	beq	t0, t1, LoopGameOver
	j	LoopVictory

LoopTitle:
	call	TitleUpdate
	mv	a0, s1
	call	DrawTitleScreen
	j	ShowFrame

LoopPlaying:
	call	PlayingUpdate
	call	DrawSceneAndHud
	j	ShowFrame

LoopPaused:
	call	PausedUpdate
	call	DrawSceneAndHud
	mv	a0, s1
	call	DrawPauseOverlay
	j	ShowFrame

LoopLevelClear:
	call	LevelClearUpdate
	call	DrawSceneAndHud
	mv	a0, s1
	call	DrawLevelClearOverlay
	j	ShowFrame

LoopGameOver:
	call	WaitForSpaceUpdate
	call	DrawSceneAndHud
	mv	a0, s1
	call	DrawGameOverOverlay
	j	ShowFrame

LoopVictory:
	call	WaitForSpaceUpdate
	call	DrawSceneAndHud
	mv	a0, s1
	call	DrawVictoryOverlay

ShowFrame:
	mv	a0, s2
	call	UpdateAudio
	li	t0, VGAFRAMESELECT
	sw	s1, 0(t0)		# show the finished frame
	mv	s0, s1

	# wait for the rest of the frame (30 fps)
WaitFrame:
	li	a7, 30
	ecall
	sub	t0, a0, s2
	li	t1, FRAME_MS
	blt	t0, t1, WaitFrame
	j	GameLoop

DrawSceneAndHud:
	addi	sp, sp, -4
	sw	ra, 0(sp)
	mv	a0, s1
	call	DrawScene
	mv	a0, s1
	call	DrawHud
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# RestartLevel: respawn Kirby and the enemies
RestartLevel:
	addi	sp, sp, -4
	sw	ra, 0(sp)
	call	ResetPlayer
	call	ResetCombat
	call	ResetEnemies
	call	ResetBoss
	call	UpdateCamera
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# UpdateCamera: camera_x = clamp(x - 152, 0, width - 320)
UpdateCamera:
	la	t0, player_x
	lw	t1, 0(t0)
	srai	t1, t1, 8
	li	t2, CAMERA_OFFSET
	sub	t1, t1, t2
	bgez	t1, UpdateCameraRight
	li	t1, 0
UpdateCameraRight:
	la	t2, level_map
	lw	t2, 0(t2)
	lw	t2, 0(t2)		# level width
	li	t3, SCREEN_WIDTH
	sub	t2, t2, t3		# last valid camera position
	ble	t1, t2, UpdateCameraStore
	mv	t1, t2
UpdateCameraStore:
	la	t0, camera_x
	sw	t1, 0(t0)
	ret

.include "src/input.s"
.include "src/tiles.s"
.include "src/player.s"
.include "src/animation.s"
.include "src/enemies.s"
.include "src/game.s"
.include "src/hud.s"
.include "src/combat.s"
.include "src/boss.s"
.include "src/render.s"
.include "src/audio.s"
.include "lib/SYSTEMv24.s"
