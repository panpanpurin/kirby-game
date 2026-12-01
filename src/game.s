# Game states, levels, lives and score

.eqv START_LIVES	3
.eqv SCORE_SWALLOW	100
.eqv SCORE_STAR_KILL	200
.eqv SCORE_LEVEL_CLEAR	1000
.eqv LEVEL_CLEAR_TIME	75
.eqv LEVEL_RECORD_SIZE	32

.data
game_state:	.word STATE_TITLE
state_timer:	.word 0
lives:		.word START_LIVES
score:		.word 0
high_score:	.word 0
new_high_score:	.word 0
current_level:	.word 0
level_start_x:	.word 40
level_start_y:	.word 100
.text

# TitleUpdate
TitleUpdate:
	la	t0, input_pressed
	lw	t0, 0(t0)
	andi	t0, t0, INPUT_JUMP
	bnez	t0, StartNewGame	# tail call
	ret

# StartNewGame
StartNewGame:
	addi	sp, sp, -4
	sw	ra, 0(sp)
	la	a0, sfx_start
	call	PlaySfx
	la	t0, score
	sw	zero, 0(t0)
	la	t0, new_high_score
	sw	zero, 0(t0)
	li	t1, START_LIVES
	la	t0, lives
	sw	t1, 0(t0)
	li	a0, 0
	call	LoadLevel
	call	RestartLevel
	li	a0, STATE_PLAYING
	call	SetState
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# SetState: a0 = state (also updates the high score when the game ends)
SetState:
	la	t0, game_state
	sw	a0, 0(t0)
	la	t0, state_timer
	sw	zero, 0(t0)
	li	t0, STATE_GAME_OVER
	beq	a0, t0, SetStateGameEnd
	li	t0, STATE_VICTORY
	bne	a0, t0, SetStateEnd
SetStateGameEnd:
	la	t0, score
	lw	t1, 0(t0)
	la	t0, high_score
	lw	t2, 0(t0)
	ble	t1, t2, SetStateEnd
	sw	t1, 0(t0)		# new record
	li	t1, 1
	la	t0, new_high_score
	sw	t1, 0(t0)
SetStateEnd:
	ret

# LoadLevel: a0 = level index (call RestartLevel after)
LoadLevel:
	la	t0, current_level
	sw	a0, 0(t0)
	la	t1, levels
	li	t2, LEVEL_RECORD_SIZE
	mul	t2, t2, a0
	add	t1, t1, t2		# t1 = this level's record
	lw	t3, 0(t1)
	la	t0, level_map
	sw	t3, 0(t0)
	lw	t3, 4(t1)
	la	t0, level_collision
	sw	t3, 0(t0)
	lw	t3, 8(t1)
	la	t0, level_spawns
	sw	t3, 0(t0)
	lw	t3, 12(t1)
	la	t0, level_start_x
	sw	t3, 0(t0)
	lw	t3, 16(t1)
	la	t0, level_start_y
	sw	t3, 0(t0)
	lw	t3, 20(t1)
	la	t0, level_music
	sw	t3, 0(t0)
	lw	t3, 24(t1)
	la	t0, level_boss_x
	sw	t3, 0(t0)
	lw	t3, 28(t1)
	la	t0, level_boss_y
	sw	t3, 0(t0)
	ret

# PlayerDied: lose a life, restart the level or game over
PlayerDied:
	addi	sp, sp, -4
	sw	ra, 0(sp)
	la	a0, sfx_lose_life
	call	PlaySfx
	la	t0, lives
	lw	t1, 0(t0)
	addi	t1, t1, -1
	sw	t1, 0(t0)
	blez	t1, PlayerDiedGameOver
	call	RestartLevel
	j	PlayerDiedEnd
PlayerDiedGameOver:
	li	a0, STATE_GAME_OVER
	call	SetState
PlayerDiedEnd:
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# AddScore: a0 = points
AddScore:
	la	t0, score
	lw	t1, 0(t0)
	add	t1, t1, a0
	sw	t1, 0(t0)
	ret

# PlayingUpdate
PlayingUpdate:
	addi	sp, sp, -4
	sw	ra, 0(sp)

	la	t0, input_pressed	# pause?
	lw	t0, 0(t0)
	andi	t0, t0, INPUT_PAUSE
	beqz	t0, PlayingUpdateRun
	li	a0, STATE_PAUSED
	call	SetState
	j	PlayingUpdateEnd

PlayingUpdateRun:
	call	UpdateAttack
	call	CheckDoor
	la	t0, game_state
	lw	t0, 0(t0)
	li	t1, STATE_PLAYING
	bne	t0, t1, PlayingUpdateEnd
	call	UpdatePlayer
	call	UpdateEnemies
	call	UpdateBoss
	call	UpdateEnemyContacts
	call	UpdateStar
	call	UpdatePlayerAnimation
	call	UpdateCamera
PlayingUpdateEnd:
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# CheckDoor: w on a door tile clears the level
CheckDoor:
	addi	sp, sp, -4
	sw	ra, 0(sp)
	la	t0, input_pressed
	lw	t0, 0(t0)
	andi	t0, t0, INPUT_JUMP
	beqz	t0, CheckDoorEnd
	la	t0, player_on_ground
	lw	t0, 0(t0)
	beqz	t0, CheckDoorEnd
	call	BossBlocksDoor		# locked until the boss is beaten
	bnez	a0, CheckDoorEnd

	la	t0, player_x		# tile under Kirby's center
	lw	a0, 0(t0)
	srai	a0, a0, 8
	addi	a0, a0, 8
	la	t0, player_y
	lw	a1, 0(t0)
	srai	a1, a1, 8
	addi	a1, a1, 8
	call	GetTile
	li	t0, TILE_DOOR
	bne	a0, t0, CheckDoorEnd

	la	t0, input_pressed	# use up the press: no jump
	lw	t1, 0(t0)
	andi	t1, t1, -5		# clear INPUT_JUMP (bit 2)
	sw	t1, 0(t0)
	li	a0, SCORE_LEVEL_CLEAR
	call	AddScore
	li	a0, STATE_LEVEL_CLEAR
	call	SetState
CheckDoorEnd:
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# PausedUpdate
PausedUpdate:
	la	t0, input_pressed
	lw	t0, 0(t0)
	andi	t0, t0, INPUT_PAUSE
	beqz	t0, PausedUpdateEnd
	li	a0, STATE_PLAYING
	j	SetState		# tail call
PausedUpdateEnd:
	ret

# LevelClearUpdate: wait, then next level or victory
LevelClearUpdate:
	addi	sp, sp, -4
	sw	ra, 0(sp)
	la	t0, state_timer
	lw	t1, 0(t0)
	addi	t1, t1, 1
	sw	t1, 0(t0)
	li	t2, LEVEL_CLEAR_TIME
	blt	t1, t2, LevelClearUpdateEnd

	la	t0, current_level
	lw	a0, 0(t0)
	addi	a0, a0, 1
	li	t1, LEVEL_COUNT
	bge	a0, t1, LevelClearUpdateWin
	call	LoadLevel
	call	RestartLevel
	li	a0, STATE_PLAYING
	call	SetState
	j	LevelClearUpdateEnd
LevelClearUpdateWin:
	li	a0, STATE_VICTORY
	call	SetState
LevelClearUpdateEnd:
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# WaitForSpaceUpdate: game over / victory screens
WaitForSpaceUpdate:
	la	t0, state_timer
	lw	t1, 0(t0)
	addi	t1, t1, 1
	sw	t1, 0(t0)
	la	t0, input_pressed
	lw	t0, 0(t0)
	andi	t0, t0, INPUT_JUMP
	beqz	t0, WaitForSpaceEnd
	li	a0, STATE_TITLE
	j	SetState		# tail call
WaitForSpaceEnd:
	ret
