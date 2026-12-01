# HUD, text and menu screens

.eqv TEXT_WHITE		0x00FF		# printString colors: 0xBBFF
.eqv TEXT_YELLOW	0x003F
.eqv HUD_TEXT_Y		10
.eqv HUD_BOTTOM_Y	198		# first row below the map
.eqv HUD_BOTTOM_TEXT_Y	214
.eqv COLOR_LOGO		239		# Kirby pink
.eqv COLOR_LOGO2		63		# yellow
.eqv PRESS_SPACE_Y		140

.data
str_logo1:	.string "KIRBY"
str_logo2:	.string "ASSEMBLY"
str_high_score:	.string "HIGH SCORE"
str_new_high:	.string "NEW HIGH SCORE!"
str_credits:	.string "OAC - UNB"
str_controls1:	.string "A/D WALK   W JUMP/FLOAT"
str_controls2:	.string "K INHALE/SPIT  S SWALLOW"
str_controls3:	.string "P PAUSE"
str_start:	.string "PRESS SPACE TO START"
str_lives:	.string "LIVES"
str_score:	.string "SCORE"
str_level:	.string "LEVEL"
str_paused:	.string "PAUSED"
str_resume:	.string "P TO RESUME"
str_game_over:	.string "GAME OVER"
str_press_space: .string "PRESS SPACE"
str_level_clear: .string "LEVEL CLEAR!"
str_bonus:	.string "+1000"
str_you_win:	.string "YOU WIN!"
str_final_score: .string "FINAL SCORE"
	.align 2
.text

# DrawScene: a0 = frame
DrawScene:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	mv	s3, a0

	la	t0, level_map
	lw	a0, 0(t0)
	la	t0, camera_x
	lw	a1, 0(t0)
	li	a2, MAP_SCREEN_Y
	mv	a3, s3
	call	DrawMap

	mv	a0, s3
	call	DrawEnemies
	mv	a0, s3
	call	DrawBoss
	mv	a0, s3
	call	DrawStar

	# blink while invincible
	la	t0, player_invuln
	lw	t0, 0(t0)
	andi	t0, t0, 2
	bnez	t0, DrawSceneEnd
	la	t0, player_x
	lw	a1, 0(t0)
	srai	a1, a1, 8
	la	t0, camera_x
	lw	t0, 0(t0)
	sub	a1, a1, t0
	la	t0, player_y
	lw	a2, 0(t0)
	srai	a2, a2, 8
	addi	a2, a2, MAP_SCREEN_Y
	la	a0, kirby_sheet
	mv	a3, s3
	la	t0, player_anim_frame
	lw	a4, 0(t0)		# which animation frame
	la	t0, player_facing
	lw	a5, 0(t0)
	call	DrawSpriteFrame
DrawSceneEnd:
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	addi	sp, sp, 8
	ret

# DrawHud: a0 = frame
DrawHud:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	mv	s3, a0
	call	ClearStrips

	mv	a0, s3
	call	DrawHealth

	la	a0, str_lives
	li	a1, 100
	li	a2, HUD_TEXT_Y
	call	DrawTextWhite
	la	t0, lives
	lw	a0, 0(t0)
	li	a1, 148
	li	a2, HUD_TEXT_Y
	call	DrawNumberWhite

	la	a0, str_score
	li	a1, 196
	li	a2, HUD_TEXT_Y
	call	DrawTextWhite
	la	t0, score
	lw	a0, 0(t0)
	li	a1, 244
	li	a2, HUD_TEXT_Y
	call	DrawNumberWhite

	la	a0, str_level
	li	a1, 8
	li	a2, HUD_BOTTOM_TEXT_Y
	call	DrawTextWhite
	la	t0, current_level
	lw	a0, 0(t0)
	addi	a0, a0, 1
	li	a1, 56
	li	a2, HUD_BOTTOM_TEXT_Y
	call	DrawNumberWhite
	call	DrawBossBar

	lw	ra, 0(sp)
	lw	s3, 4(sp)
	addi	sp, sp, 8
	ret

# text helpers: a0 = string/number, a1 = x, a2 = y, s3 = frame
DrawTextWhite:
	li	a3, TEXT_WHITE
	j	DrawTextColor
DrawTextYellow:
	li	a3, TEXT_YELLOW
DrawTextColor:
	mv	a4, s3
	li	a7, 104
	ecall
	ret

DrawNumberWhite:
	li	a3, TEXT_WHITE
	mv	a4, s3
	li	a7, 101
	ecall
	ret

# ClearStrips: a0 = frame. clears the bars above and below the map
ClearStrips:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s4, 4(sp)
	mv	s4, a0
	li	a0, 0
	li	a1, 0
	li	a2, SCREEN_WIDTH
	li	a3, MAP_SCREEN_Y
	li	a4, COLOR_BLACK
	mv	a5, s4
	call	DrawRect
	li	a0, 0
	li	a1, HUD_BOTTOM_Y
	li	a2, SCREEN_WIDTH
	li	a3, 42			# 240 - 198
	li	a4, COLOR_BLACK
	mv	a5, s4
	call	DrawRect
	lw	ra, 0(sp)
	lw	s4, 4(sp)
	addi	sp, sp, 8
	ret

# DrawPanel: a0 = x, a1 = y, a2 = w, a3 = h, a4 = frame
DrawPanel:
	addi	sp, sp, -24
	sw	ra, 0(sp)
	sw	a0, 4(sp)
	sw	a1, 8(sp)
	sw	a2, 12(sp)
	sw	a3, 16(sp)
	sw	a4, 20(sp)
	mv	a5, a4
	li	a4, 255			# white border
	call	DrawRect
	lw	a0, 4(sp)
	addi	a0, a0, 2
	lw	a1, 8(sp)
	addi	a1, a1, 2
	lw	a2, 12(sp)
	addi	a2, a2, -4
	lw	a3, 16(sp)
	addi	a3, a3, -4
	lw	a5, 20(sp)
	li	a4, COLOR_BLACK
	call	DrawRect
	lw	ra, 0(sp)
	addi	sp, sp, 24
	ret

# DrawTitleScreen: a0 = frame
DrawTitleScreen:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	mv	s3, a0

	# scrolling background
	la	a0, level1_map
	lw	t1, 0(a0)		# map width
	li	t2, SCREEN_WIDTH
	sub	t1, t1, t2		# number of scroll positions
	la	t0, frame_count
	lw	t0, 0(t0)
	srli	t0, t0, 1
	remu	a1, t0, t1
	li	a2, MAP_SCREEN_Y
	mv	a3, s3
	call	DrawMap
	mv	a0, s3
	call	ClearStrips

	# logo
	la	a0, str_logo1
	li	a1, 80
	li	a2, 36
	li	a3, COLOR_LOGO
	li	a4, 4
	mv	a5, s3
	call	DrawBigTextShadow
	la	a0, str_logo2
	li	a1, 96
	li	a2, 74
	li	a3, COLOR_LOGO2
	li	a4, 2
	mv	a5, s3
	call	DrawBigTextShadow

	# walking Kirbys
	la	t0, frame_count
	lw	t0, 0(t0)
	li	t1, WALK_FRAME_TIME
	div	t0, t0, t1
	andi	t0, t0, 3
	addi	a4, t0, KIRBY_FRAME_WALK
	la	a0, kirby_sheet
	li	a1, 52
	li	a2, 48
	mv	a3, s3
	li	a5, 0
	call	DrawSpriteFrame
	la	t0, frame_count
	lw	t0, 0(t0)
	li	t1, WALK_FRAME_TIME
	div	t0, t0, t1
	andi	t0, t0, 3
	addi	a4, t0, KIRBY_FRAME_WALK
	la	a0, kirby_sheet
	li	a1, 252
	li	a2, 48
	mv	a3, s3
	li	a5, 1			# mirrored: faces left
	call	DrawSpriteFrame

	# panel
	li	a0, 40
	li	a1, 96
	li	a2, 240
	li	a3, 96
	mv	a4, s3
	call	DrawPanel
	la	a0, str_credits
	li	a1, 124			# centered: 9 characters
	li	a2, 104
	call	DrawTextWhite
	la	a0, str_controls1
	li	a1, 68
	li	a2, 118
	call	DrawTextWhite
	la	a0, str_controls2
	li	a1, 64
	li	a2, 130
	call	DrawTextWhite
	la	a0, str_controls3
	li	a1, 132
	li	a2, 142
	call	DrawTextWhite
	la	a0, str_high_score
	li	a1, 96
	li	a2, 158
	call	DrawTextYellow
	la	t0, high_score
	lw	a0, 0(t0)
	li	a1, 184
	li	a2, 158
	call	DrawNumberWhite

	la	t0, frame_count		# blinking "press space"
	lw	t0, 0(t0)
	andi	t0, t0, 16
	bnez	t0, DrawTitleScreenEnd
	la	a0, str_start
	li	a1, 80
	li	a2, 174
	call	DrawTextWhite

DrawTitleScreenEnd:
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	addi	sp, sp, 8
	ret

# DrawBigTextShadow: same args as DrawBigText, adds a black shadow
DrawBigTextShadow:
	addi	sp, sp, -28
	sw	ra, 0(sp)
	sw	a0, 4(sp)
	sw	a1, 8(sp)
	sw	a2, 12(sp)
	sw	a3, 16(sp)
	sw	a4, 20(sp)
	sw	a5, 24(sp)
	srai	t0, a4, 1
	bnez	t0, DrawBigTextShadowOffset
	li	t0, 1
DrawBigTextShadowOffset:
	lw	a1, 8(sp)
	add	a1, a1, t0
	add	a2, a2, t0
	li	a3, COLOR_BLACK
	call	DrawBigText
	lw	a0, 4(sp)
	lw	a1, 8(sp)
	lw	a2, 12(sp)
	lw	a3, 16(sp)
	lw	a4, 20(sp)
	lw	a5, 24(sp)
	call	DrawBigText
	lw	ra, 0(sp)
	addi	sp, sp, 28
	ret

# DrawBigText: a0 = string, a1 = x, a2 = y, a3 = color, a4 = scale, a5 = frame
# uses the library font (FontTable): 8 bytes per char, bit 7 = leftmost pixel
DrawBigText:
	addi	sp, sp, -24
	sw	s3, 0(sp)
	sw	s4, 4(sp)
	sw	s5, 8(sp)
	sw	s6, 12(sp)
	sw	s7, 16(sp)
	sw	s8, 20(sp)
	mv	s3, a0			# s3 = next character
	mv	s4, a1			# s4 = x
	mv	s5, a2			# s5 = y
	mv	s6, a3			# s6 = color
	mv	s7, a4			# s7 = scale
	li	s8, VGAADDRESSINI0	# s8 = screen frame address
	beqz	a5, DrawBigTextChar
	li	s8, VGAADDRESSINI1

DrawBigTextChar:
	lbu	t0, 0(s3)
	beqz	t0, DrawBigTextEnd
	li	t1, 32
	blt	t0, t1, DrawBigTextSpace
	li	t1, 126
	ble	t0, t1, DrawBigTextGlyph
DrawBigTextSpace:
	li	t0, 32
DrawBigTextGlyph:
	addi	t0, t0, -32
	slli	t0, t0, 3
	la	t1, FontTable
	add	a6, t1, t0		# a6 = glyph
	li	a7, 0			# a7 = row

DrawBigTextRow:
	add	t0, a6, a7
	lbu	t2, 0(t0)		# t2 = row bits
	li	t3, 0			# t3 = column
DrawBigTextColumn:
	li	t0, 7
	sub	t0, t0, t3
	srl	t0, t2, t0
	andi	t0, t0, 1
	beqz	t0, DrawBigTextNextColumn
	mul	t4, t3, s7
	add	t4, t4, s4		# t4 = block x
	mul	t5, a7, s7
	add	t5, t5, s5		# t5 = block y
	li	t0, SCREEN_WIDTH
	mul	t5, t5, t0
	add	t5, t5, t4
	add	t5, t5, s8
	mv	t6, s7
DrawBigTextBlockRow:
	mv	t0, s7
	mv	t1, t5
DrawBigTextBlockPixel:
	sb	s6, 0(t1)
	addi	t1, t1, 1
	addi	t0, t0, -1
	bnez	t0, DrawBigTextBlockPixel
	addi	t5, t5, SCREEN_WIDTH
	addi	t6, t6, -1
	bnez	t6, DrawBigTextBlockRow
DrawBigTextNextColumn:
	addi	t3, t3, 1
	li	t0, 8
	blt	t3, t0, DrawBigTextColumn
	addi	a7, a7, 1
	blt	a7, t0, DrawBigTextRow

	slli	t0, s7, 3
	add	s4, s4, t0
	addi	s3, s3, 1
	j	DrawBigTextChar

DrawBigTextEnd:
	lw	s3, 0(sp)
	lw	s4, 4(sp)
	lw	s5, 8(sp)
	lw	s6, 12(sp)
	lw	s7, 16(sp)
	lw	s8, 20(sp)
	addi	sp, sp, 24
	ret

# overlays: a0 = frame
DrawPauseOverlay:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	mv	s3, a0
	li	a0, 100
	li	a1, 90
	li	a2, 120
	li	a3, 44
	mv	a4, s3
	call	DrawPanel
	la	a0, str_paused
	li	a1, 136
	li	a2, 100
	call	DrawTextYellow
	la	a0, str_resume
	li	a1, 116
	li	a2, 116
	call	DrawTextWhite
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	addi	sp, sp, 8
	ret

DrawLevelClearOverlay:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	mv	s3, a0
	li	a0, 88
	li	a1, 94
	li	a2, 144
	li	a3, 44
	mv	a4, s3
	call	DrawPanel
	la	a0, str_level_clear
	li	a1, 112
	li	a2, 104
	call	DrawTextYellow
	la	a0, str_bonus
	li	a1, 140
	li	a2, 118
	call	DrawTextWhite
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	addi	sp, sp, 8
	ret

DrawGameOverOverlay:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	mv	s3, a0
	li	a0, 72
	li	a1, 78
	li	a2, 176
	li	a3, 80
	mv	a4, s3
	call	DrawPanel
	la	a0, str_game_over
	li	a1, 124
	li	a2, 88
	call	DrawTextYellow
	la	a0, str_score
	li	a1, 108
	li	a2, 104
	call	DrawTextWhite
	la	t0, score
	lw	a0, 0(t0)
	li	a1, 156
	li	a2, 104
	call	DrawNumberWhite
	j	DrawNewHighScore

DrawVictoryOverlay:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	mv	s3, a0
	li	a0, 72
	li	a1, 70
	li	a2, 176
	li	a3, 88
	mv	a4, s3
	call	DrawPanel
	la	a0, str_you_win
	li	a1, 128
	li	a2, 80
	call	DrawTextYellow
	la	a0, str_final_score
	li	a1, 116
	li	a2, 96
	call	DrawTextWhite
	la	t0, score
	lw	a0, 0(t0)
	li	a1, 140
	li	a2, 108
	call	DrawNumberWhite
	# falls through

DrawNewHighScore:
	la	t0, new_high_score
	lw	t0, 0(t0)
	beqz	t0, DrawPressSpace
	la	a0, str_new_high
	li	a1, 100
	li	a2, 122
	call	DrawTextYellow
DrawPressSpace:
	la	t0, frame_count
	lw	t0, 0(t0)
	andi	t0, t0, 16
	bnez	t0, DrawPressSpaceEnd
	la	a0, str_press_space
	li	a1, 116
	li	a2, PRESS_SPACE_Y
	call	DrawTextWhite
DrawPressSpaceEnd:
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	addi	sp, sp, 8
	ret
