# Enemies
# table of MAX_ENEMIES records, filled from the level spawn list
# positions are 24.8 fixed point, sprites face right

.eqv MAX_ENEMIES	12
.eqv ENEMY_RECORD_SIZE	32
# record offsets
.eqv ENEMY_TYPE		0
.eqv ENEMY_STATE	4
.eqv ENEMY_X		8
.eqv ENEMY_Y		12
.eqv ENEMY_VX		16
.eqv ENEMY_VY		20
.eqv ENEMY_TIMER	24
.eqv ENEMY_HOME_Y	28		# flyers only

# types (sprite frames type*2, type*2+1)
.eqv ENEMY_WALKER	0
.eqv ENEMY_JUMPER	1
.eqv ENEMY_FLYER	2
.eqv ENEMY_FIREBALL	3		# shot by the boss

# states
.eqv ENEMY_DEAD		0		# empty slot
.eqv ENEMY_ALIVE	1
.eqv ENEMY_INHALED	2
.eqv ENEMY_POOF		3

.eqv ENEMY_FRAME_POOF	8		# frame in enemies_sheet
.eqv POOF_TIME		8

# hitbox
.eqv ENEMY_HIT_LEFT	2
.eqv ENEMY_HIT_RIGHT	13
.eqv ENEMY_HIT_TOP	2
.eqv ENEMY_HIT_BOTTOM	15

# tuning
.eqv WALKER_SPEED	192		# 0.75 px/frame
.eqv JUMPER_DELAY	40
.eqv JUMPER_JUMP_SPEED	1280		# ~25 px high hops
.eqv JUMPER_SPEED	256
.eqv FLYER_SPEED	256		# 1 px/frame
.eqv FLYER_TURN_TIME	120		# frames between turns
.eqv FLYER_HALF_TURN	60
.eqv ACTIVE_MARGIN	48

.data
enemies:	.space 384		# 12 * 32
flyer_wave:	.word 0, 4, 7, 9, 10, 9, 7, 4, 0, -4, -7, -9, -10, -9, -7, -4
.text

# ResetEnemies: spawns the level enemies (.word count, then type, x, y)
ResetEnemies:
	la	t0, enemies
	li	t1, MAX_ENEMIES
ResetEnemiesClear:
	sw	zero, ENEMY_STATE(t0)
	addi	t0, t0, ENEMY_RECORD_SIZE
	addi	t1, t1, -1
	bnez	t1, ResetEnemiesClear

	la	t2, level_spawns
	lw	t2, 0(t2)		# t2 = spawn list
	lw	t3, 0(t2)		# t3 = how many
	li	t1, MAX_ENEMIES
	ble	t3, t1, ResetEnemiesCountOk
	mv	t3, t1
ResetEnemiesCountOk:
	addi	t2, t2, 4
	la	t0, enemies
ResetEnemiesSpawn:
	beqz	t3, ResetEnemiesEnd
	lw	t4, 0(t2)		# type
	sw	t4, ENEMY_TYPE(t0)
	li	t5, ENEMY_ALIVE
	sw	t5, ENEMY_STATE(t0)
	lw	t5, 4(t2)		# x
	slli	t5, t5, 8
	sw	t5, ENEMY_X(t0)
	lw	t5, 8(t2)		# y
	sw	t5, ENEMY_HOME_Y(t0)
	slli	t5, t5, 8
	sw	t5, ENEMY_Y(t0)
	sw	zero, ENEMY_VY(t0)
	sw	zero, ENEMY_TIMER(t0)

	# walkers and flyers start going left
	li	t5, 0
	li	t6, ENEMY_JUMPER
	beq	t4, t6, ResetEnemiesStoreVx
	li	t5, WALKER_SPEED
	li	t6, ENEMY_FLYER
	bne	t4, t6, ResetEnemiesLeft
	li	t5, FLYER_HALF_TURN
	sw	t5, ENEMY_TIMER(t0)
	li	t5, FLYER_SPEED
ResetEnemiesLeft:
	sub	t5, zero, t5
ResetEnemiesStoreVx:
	sw	t5, ENEMY_VX(t0)

	addi	t0, t0, ENEMY_RECORD_SIZE
	addi	t2, t2, 12
	addi	t3, t3, -1
	j	ResetEnemiesSpawn
ResetEnemiesEnd:
	ret

# UpdateEnemies
UpdateEnemies:
	addi	sp, sp, -12
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	sw	s4, 8(sp)
	la	s3, enemies
	li	s4, MAX_ENEMIES

UpdateEnemiesLoop:
	lw	t0, ENEMY_STATE(s3)
	li	t1, ENEMY_POOF
	bne	t0, t1, UpdateEnemiesAlive
	lw	t2, ENEMY_TIMER(s3)	# poof
	addi	t2, t2, -1
	sw	t2, ENEMY_TIMER(s3)
	bnez	t2, UpdateEnemiesNext
	sw	zero, ENEMY_STATE(s3)
	j	UpdateEnemiesNext

UpdateEnemiesAlive:
	li	t1, ENEMY_ALIVE
	bne	t0, t1, UpdateEnemiesNext

	# only update enemies near the screen
	lw	t0, ENEMY_X(s3)
	srai	t0, t0, 8
	la	t1, camera_x
	lw	t1, 0(t1)
	sub	t0, t0, t1		# screen x
	li	t2, ACTIVE_MARGIN
	add	t0, t0, t2		# screen x + margin
	bltz	t0, UpdateEnemiesFar
	li	t3, SCREEN_WIDTH
	add	t3, t3, t2
	add	t3, t3, t2
	bgt	t0, t3, UpdateEnemiesFar

	mv	a0, s3
	lw	t0, ENEMY_TYPE(s3)
	li	t1, ENEMY_JUMPER
	beq	t0, t1, UpdateEnemiesJumper
	li	t1, ENEMY_FLYER
	beq	t0, t1, UpdateEnemiesFlyer
	li	t1, ENEMY_FIREBALL
	beq	t0, t1, UpdateEnemiesFireball
	call	UpdateWalker
	j	UpdateEnemiesNext
UpdateEnemiesJumper:
	call	UpdateJumper
	j	UpdateEnemiesNext
UpdateEnemiesFlyer:
	call	UpdateFlyer
	j	UpdateEnemiesNext
UpdateEnemiesFireball:
	call	UpdateFireball
	j	UpdateEnemiesNext

UpdateEnemiesFar:			# fireballs off screen are gone
	lw	t0, ENEMY_TYPE(s3)
	li	t1, ENEMY_FIREBALL
	bne	t0, t1, UpdateEnemiesNext
	sw	zero, ENEMY_STATE(s3)

UpdateEnemiesNext:
	addi	s3, s3, ENEMY_RECORD_SIZE
	addi	s4, s4, -1
	bnez	s4, UpdateEnemiesLoop

	lw	ra, 0(sp)
	lw	s3, 4(sp)
	lw	s4, 8(sp)
	addi	sp, sp, 12
	ret

# UpdateWalker: a0 = enemy. turns at walls and ledges
UpdateWalker:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s5, 4(sp)
	mv	s5, a0

	# ground ahead?
	lw	t0, ENEMY_VX(s5)
	lw	t1, ENEMY_X(s5)
	add	t1, t1, t0
	srai	t1, t1, 8
	addi	a0, t1, ENEMY_HIT_RIGHT
	bgtz	t0, UpdateWalkerLedge
	addi	a0, t1, ENEMY_HIT_LEFT
UpdateWalkerLedge:
	lw	a1, ENEMY_Y(s5)
	srai	a1, a1, 8
	addi	a1, a1, 16		# just below the feet
	call	IsSolid
	beqz	a0, UpdateWalkerTurn

	mv	a0, s5
	call	EnemyMoveX
	beqz	a0, UpdateWalkerFall
UpdateWalkerTurn:
	lw	t0, ENEMY_VX(s5)
	sub	t0, zero, t0
	sw	t0, ENEMY_VX(s5)
UpdateWalkerFall:
	mv	a0, s5
	call	EnemyFall

	lw	ra, 0(sp)
	lw	s5, 4(sp)
	addi	sp, sp, 8
	ret

# UpdateJumper: a0 = enemy. waits, then hops toward Kirby
UpdateJumper:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s5, 4(sp)
	mv	s5, a0

	call	EnemyMoveX		# a0 is still the enemy
	beqz	a0, UpdateJumperFall
	sw	zero, ENEMY_VX(s5)
UpdateJumperFall:
	mv	a0, s5
	call	EnemyFall
	beqz	a0, UpdateJumperEnd	# still in the air

	sw	zero, ENEMY_VX(s5)
	lw	t0, ENEMY_TIMER(s5)
	addi	t0, t0, 1
	sw	t0, ENEMY_TIMER(s5)
	li	t1, JUMPER_DELAY
	blt	t0, t1, UpdateJumperEnd

	sw	zero, ENEMY_TIMER(s5)	# ...then hop toward Kirby
	li	t0, JUMPER_JUMP_SPEED
	sub	t0, zero, t0
	sw	t0, ENEMY_VY(s5)
	la	t1, player_x
	lw	t1, 0(t1)
	lw	t2, ENEMY_X(s5)
	li	t0, JUMPER_SPEED
	bge	t1, t2, UpdateJumperHop
	sub	t0, zero, t0
UpdateJumperHop:
	sw	t0, ENEMY_VX(s5)

UpdateJumperEnd:
	lw	ra, 0(sp)
	lw	s5, 4(sp)
	addi	sp, sp, 8
	ret

# UpdateFlyer: a0 = enemy. flies back and forth in a wave
UpdateFlyer:
	lw	t0, ENEMY_TIMER(a0)
	addi	t0, t0, 1
	sw	t0, ENEMY_TIMER(a0)

	lw	t1, ENEMY_VX(a0)
	lw	t2, ENEMY_X(a0)
	add	t2, t2, t1
	sw	t2, ENEMY_X(a0)
	li	t3, FLYER_TURN_TIME
	rem	t4, t0, t3
	bnez	t4, UpdateFlyerWave
	sub	t1, zero, t1
	sw	t1, ENEMY_VX(a0)

UpdateFlyerWave:
	srli	t4, t0, 2
	andi	t4, t4, 15
	slli	t4, t4, 2
	la	t5, flyer_wave
	add	t5, t5, t4
	lw	t4, 0(t5)		# offset in pixels
	lw	t5, ENEMY_HOME_Y(a0)
	add	t5, t5, t4
	slli	t5, t5, 8
	sw	t5, ENEMY_Y(a0)
	ret

# UpdateFireball: a0 = enemy. flies straight, gone when it hits a wall
UpdateFireball:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s5, 4(sp)
	mv	s5, a0
	call	EnemyMoveX
	beqz	a0, UpdateFireballEnd
	sw	zero, ENEMY_STATE(s5)
UpdateFireballEnd:
	lw	ra, 0(sp)
	lw	s5, 4(sp)
	addi	sp, sp, 8
	ret

# SpawnFireball: a0 = x, a1 = y (pixels), a2 = vx. needs a free slot
SpawnFireball:
	la	t0, enemies
	li	t1, MAX_ENEMIES
SpawnFireballFind:
	lw	t2, ENEMY_STATE(t0)
	beqz	t2, SpawnFireballStore
	addi	t0, t0, ENEMY_RECORD_SIZE
	addi	t1, t1, -1
	bnez	t1, SpawnFireballFind
	ret
SpawnFireballStore:
	li	t2, ENEMY_FIREBALL
	sw	t2, ENEMY_TYPE(t0)
	li	t2, ENEMY_ALIVE
	sw	t2, ENEMY_STATE(t0)
	slli	a0, a0, 8
	sw	a0, ENEMY_X(t0)
	slli	a1, a1, 8
	sw	a1, ENEMY_Y(t0)
	sw	a2, ENEMY_VX(t0)
	sw	zero, ENEMY_VY(t0)
	sw	zero, ENEMY_TIMER(t0)
	ret

# ClearFireballs
ClearFireballs:
	la	t0, enemies
	li	t1, MAX_ENEMIES
ClearFireballsLoop:
	lw	t2, ENEMY_TYPE(t0)
	li	t3, ENEMY_FIREBALL
	bne	t2, t3, ClearFireballsNext
	sw	zero, ENEMY_STATE(t0)
ClearFireballsNext:
	addi	t0, t0, ENEMY_RECORD_SIZE
	addi	t1, t1, -1
	bnez	t1, ClearFireballsLoop
	ret

# EnemyMoveX: a0 = enemy -> a0 = 1 if blocked by a wall
EnemyMoveX:
	addi	sp, sp, -12
	sw	ra, 0(sp)
	sw	s5, 4(sp)
	mv	s5, a0

	lw	t0, ENEMY_VX(s5)
	beqz	t0, EnemyMoveXFree
	lw	t1, ENEMY_X(s5)
	add	t1, t1, t0
	sw	t1, 8(sp)		# new x
	srai	t2, t1, 8
	addi	a0, t2, ENEMY_HIT_RIGHT	# leading edge
	bgtz	t0, EnemyMoveXProbe
	addi	a0, t2, ENEMY_HIT_LEFT
EnemyMoveXProbe:
	lw	a1, ENEMY_Y(s5)
	srai	a1, a1, 8
	addi	a2, a1, ENEMY_HIT_BOTTOM
	addi	a1, a1, ENEMY_HIT_TOP
	call	CheckColumn
	bnez	a0, EnemyMoveXEnd	# blocked: a0 = 1
	lw	t1, 8(sp)
	sw	t1, ENEMY_X(s5)
EnemyMoveXFree:
	li	a0, 0
EnemyMoveXEnd:
	lw	ra, 0(sp)
	lw	s5, 4(sp)
	addi	sp, sp, 12
	ret

# EnemyFall: a0 = enemy -> a0 = 1 if on the ground
EnemyFall:
	addi	sp, sp, -12
	sw	ra, 0(sp)
	sw	s5, 4(sp)
	sw	s6, 8(sp)
	mv	s5, a0

	lw	t0, ENEMY_VY(s5)
	addi	t0, t0, GRAVITY
	li	t1, MAX_FALL_SPEED
	ble	t0, t1, EnemyFallMove
	mv	t0, t1
EnemyFallMove:
	sw	t0, ENEMY_VY(s5)
	lw	t1, ENEMY_Y(s5)
	add	t1, t1, t0
	sw	t1, ENEMY_Y(s5)
	blez	t0, EnemyFallGroundCheck

	srai	t2, t1, 8
	addi	a0, t2, ENEMY_HIT_BOTTOM	# feet row
	mv	s6, a0
	lw	a1, ENEMY_X(s5)
	srai	a1, a1, 8
	addi	a2, a1, ENEMY_HIT_RIGHT
	addi	a1, a1, ENEMY_HIT_LEFT
	call	CheckRow
	beqz	a0, EnemyFallGroundCheck
	srai	t1, s6, TILE_SHIFT	# landed
	slli	t1, t1, TILE_SHIFT
	addi	t1, t1, -16
	slli	t1, t1, 8
	sw	t1, ENEMY_Y(s5)
	sw	zero, ENEMY_VY(s5)

EnemyFallGroundCheck:
	lw	t0, ENEMY_VY(s5)	# rising = not on the ground
	bltz	t0, EnemyFallInAir
	lw	a0, ENEMY_Y(s5)
	srai	a0, a0, 8
	addi	a0, a0, 16		# row just below the feet
	lw	a1, ENEMY_X(s5)
	srai	a1, a1, 8
	addi	a2, a1, ENEMY_HIT_RIGHT
	addi	a1, a1, ENEMY_HIT_LEFT
	call	CheckRow
	j	EnemyFallEnd
EnemyFallInAir:
	li	a0, 0
EnemyFallEnd:
	lw	ra, 0(sp)
	lw	s5, 4(sp)
	lw	s6, 8(sp)
	addi	sp, sp, 12
	ret

# GetEnemyBox: a0 = enemy -> a4..a7 = left, top, right, bottom (uses t0)
GetEnemyBox:
	lw	t0, ENEMY_X(a0)
	srai	t0, t0, 8
	addi	a4, t0, ENEMY_HIT_LEFT
	addi	a6, t0, ENEMY_HIT_RIGHT
	lw	t0, ENEMY_Y(a0)
	srai	t0, t0, 8
	addi	a5, t0, ENEMY_HIT_TOP
	addi	a7, t0, ENEMY_HIT_BOTTOM
	ret

# DrawEnemies: a0 = frame
DrawEnemies:
	addi	sp, sp, -16
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	sw	s4, 8(sp)
	sw	s5, 12(sp)
	mv	s5, a0
	la	s3, enemies
	li	s4, MAX_ENEMIES

DrawEnemiesLoop:
	lw	t0, ENEMY_STATE(s3)
	beqz	t0, DrawEnemiesNext

	lw	a1, ENEMY_X(s3)
	srai	a1, a1, 8
	la	t1, camera_x
	lw	t1, 0(t1)
	sub	a1, a1, t1
	addi	t1, a1, 16
	blez	t1, DrawEnemiesNext
	li	t1, SCREEN_WIDTH
	bge	a1, t1, DrawEnemiesNext
	lw	a2, ENEMY_Y(s3)
	srai	a2, a2, 8
	addi	a2, a2, MAP_SCREEN_Y

	li	a5, 0			# not mirrored
	li	t1, ENEMY_POOF
	bne	t0, t1, DrawEnemiesBody
	li	a4, ENEMY_FRAME_POOF
	j	DrawEnemiesDraw

DrawEnemiesBody:
	lw	t1, ENEMY_TYPE(s3)
	slli	a4, t1, 1		# first frame of this type
	li	t2, ENEMY_JUMPER
	bne	t1, t2, DrawEnemiesAnimate
	lw	t2, ENEMY_VX(s3)
	beqz	t2, DrawEnemiesFacing
	addi	a4, a4, 1
	j	DrawEnemiesFacing
DrawEnemiesAnimate:
	la	t2, frame_count
	lw	t2, 0(t2)
	srli	t2, t2, 3
	andi	t2, t2, 1
	add	a4, a4, t2
DrawEnemiesFacing:
	lw	t2, ENEMY_VX(s3)	# mirror when going left
	bgez	t2, DrawEnemiesDraw
	li	a5, 1

DrawEnemiesDraw:
	la	a0, enemies_sheet
	mv	a3, s5
	call	DrawSpriteFrame

DrawEnemiesNext:
	addi	s3, s3, ENEMY_RECORD_SIZE
	addi	s4, s4, -1
	bnez	s4, DrawEnemiesLoop

	lw	ra, 0(sp)
	lw	s3, 4(sp)
	lw	s4, 8(sp)
	lw	s5, 12(sp)
	addi	sp, sp, 16
	ret
