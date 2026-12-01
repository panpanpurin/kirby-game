# Boss: 32x32, hops toward Kirby and shoots fireballs.
# Kirby inhales the fireballs and spits them back as stars.
# The door doesn't work while the boss is alive.

.eqv BOSS_MAX_HP	6
.eqv BOSS_HIT_LEFT	3
.eqv BOSS_HIT_RIGHT	28
.eqv BOSS_HIT_TOP	4
.eqv BOSS_HIT_BOTTOM	31

# states
.eqv BOSS_NONE		0		# no boss, or defeated
.eqv BOSS_WAITING	1		# not on screen yet
.eqv BOSS_IDLE		2
.eqv BOSS_HOP		3
.eqv BOSS_DYING		4

.eqv BOSS_FRAME_IDLE	0
.eqv BOSS_FRAME_JUMP	1
.eqv BOSS_FRAME_HURT	2

.eqv BOSS_WAKE_X	280		# screen x where the fight starts
.eqv BOSS_IDLE_TIME	50
.eqv BOSS_IDLE_FAST	28		# at half health or less
.eqv BOSS_JUMP_SPEED	1536
.eqv BOSS_HOP_SPEED	384
.eqv BOSS_HURT_TIME	30
.eqv BOSS_DYING_TIME	60
.eqv FIREBALL_SPEED	640		# 2.5 px/frame
.eqv FIREBALL_FAST	896
.eqv SCORE_BOSS		5000

.eqv BOSS_BAR_X		200
.eqv COLOR_BOSS_FULL	7		# red
.eqv COLOR_BOSS_EMPTY	82

.data
# same layout as an enemy record (HurtPlayer reads ENEMY_X)
boss:		.word 0, 0, 0, 0, 0, 0, 0, 0
boss_hp:	.word 0
boss_hurt:	.word 0
boss_moves:	.word 0
boss_facing:	.word 0			# 1 = left
boss_music_on:	.word 0
level_boss_x:	.word 0			# 0 = no boss in this level
level_boss_y:	.word 0
str_boss:	.string "BOSS"
	.align 2
.text

# ResetBoss
ResetBoss:
	addi	sp, sp, -4
	sw	ra, 0(sp)
	la	t0, boss
	sw	zero, ENEMY_STATE(t0)
	la	t1, level_boss_x
	lw	t1, 0(t1)
	beqz	t1, ResetBossMusic
	li	t2, BOSS_WAITING
	sw	t2, ENEMY_STATE(t0)
	slli	t1, t1, 8
	sw	t1, ENEMY_X(t0)
	la	t1, level_boss_y
	lw	t1, 0(t1)
	slli	t1, t1, 8
	sw	t1, ENEMY_Y(t0)
	sw	zero, ENEMY_VX(t0)
	sw	zero, ENEMY_VY(t0)
	sw	zero, ENEMY_TIMER(t0)
	li	t1, BOSS_MAX_HP
	la	t2, boss_hp
	sw	t1, 0(t2)
	la	t2, boss_hurt
	sw	zero, 0(t2)
	la	t2, boss_moves
	sw	zero, 0(t2)
ResetBossMusic:
	la	t0, boss_music_on	# died during the fight: back to the level music
	lw	t1, 0(t0)
	beqz	t1, ResetBossEnd
	sw	zero, 0(t0)
	la	t0, level_music
	lw	a0, 0(t0)
	call	StartMusic
ResetBossEnd:
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# BossBlocksDoor -> a0 = 1 while the boss is alive
BossBlocksDoor:
	la	t0, boss
	lw	a0, ENEMY_STATE(t0)
	sltu	a0, zero, a0
	ret

# UpdateBoss
UpdateBoss:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	la	s3, boss
	lw	t0, ENEMY_STATE(s3)
	beqz	t0, UpdateBossEnd
	li	t1, BOSS_DYING
	bne	t0, t1, UpdateBossWaiting
	lw	t2, ENEMY_TIMER(s3)
	addi	t2, t2, -1
	sw	t2, ENEMY_TIMER(s3)
	bnez	t2, UpdateBossEnd
	sw	zero, ENEMY_STATE(s3)	# gone, the door works now
	j	UpdateBossEnd

UpdateBossWaiting:
	li	t1, BOSS_WAITING
	bne	t0, t1, UpdateBossAwake
	lw	t2, ENEMY_X(s3)
	srai	t2, t2, 8
	la	t3, camera_x
	lw	t3, 0(t3)
	sub	t2, t2, t3
	li	t3, BOSS_WAKE_X
	bgt	t2, t3, UpdateBossEnd
	li	t1, BOSS_IDLE
	sw	t1, ENEMY_STATE(s3)
	li	t1, BOSS_IDLE_TIME
	sw	t1, ENEMY_TIMER(s3)
	li	t1, 1
	la	t2, boss_music_on
	sw	t1, 0(t2)
	la	a0, music_boss
	call	StartMusic
	j	UpdateBossEnd

UpdateBossAwake:
	la	t0, boss_hurt
	lw	t1, 0(t0)
	beqz	t1, UpdateBossFace
	addi	t1, t1, -1
	sw	t1, 0(t0)
UpdateBossFace:
	la	t0, player_x		# compare centers
	lw	t1, 0(t0)
	lw	t2, ENEMY_X(s3)
	addi	t2, t2, 2048		# + 8 px
	slt	t3, t1, t2
	la	t0, boss_facing
	sw	t3, 0(t0)

	lw	t0, ENEMY_STATE(s3)
	li	t1, BOSS_HOP
	beq	t0, t1, UpdateBossHop

	# idle: wait, then shoot or hop
	mv	a0, s3
	call	BossFall
	lw	t0, ENEMY_TIMER(s3)
	addi	t0, t0, -1
	sw	t0, ENEMY_TIMER(s3)
	bgtz	t0, UpdateBossTouch
	call	BossIdleTime
	sw	a0, ENEMY_TIMER(s3)
	la	t0, boss_moves
	lw	t1, 0(t0)
	addi	t1, t1, 1
	sw	t1, 0(t0)
	andi	t1, t1, 1
	beqz	t1, UpdateBossStartHop
	call	BossShoot
	j	UpdateBossTouch
UpdateBossStartHop:
	li	t0, BOSS_HOP
	sw	t0, ENEMY_STATE(s3)
	li	t0, BOSS_JUMP_SPEED
	sub	t0, zero, t0
	sw	t0, ENEMY_VY(s3)
	li	t0, BOSS_HOP_SPEED
	la	t1, boss_facing
	lw	t1, 0(t1)
	beqz	t1, UpdateBossHopVx
	sub	t0, zero, t0
UpdateBossHopVx:
	sw	t0, ENEMY_VX(s3)
	j	UpdateBossTouch

UpdateBossHop:
	mv	a0, s3
	call	BossMoveX
	mv	a0, s3
	call	BossFall
	beqz	a0, UpdateBossTouch	# still in the air
	sw	zero, ENEMY_VX(s3)
	li	t0, BOSS_IDLE
	sw	t0, ENEMY_STATE(s3)
	call	BossIdleTime
	sw	a0, ENEMY_TIMER(s3)

UpdateBossTouch:
	la	t0, player_invuln
	lw	t0, 0(t0)
	bnez	t0, UpdateBossEnd
	call	GetPlayerBox
	call	GetBossBox
	call	BoxesOverlap
	beqz	a0, UpdateBossEnd
	mv	a0, s3
	call	HurtPlayer
UpdateBossEnd:
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	addi	sp, sp, 8
	ret

# BossIdleTime -> a0 = frames to wait (shorter at low health)
BossIdleTime:
	li	a0, BOSS_IDLE_TIME
	la	t0, boss_hp
	lw	t0, 0(t0)
	li	t1, 3
	bgt	t0, t1, BossIdleTimeEnd
	li	a0, BOSS_IDLE_FAST
BossIdleTimeEnd:
	ret

# BossShoot: fireball from the mouth toward Kirby
BossShoot:
	addi	sp, sp, -4
	sw	ra, 0(sp)
	la	t0, boss
	lw	a0, ENEMY_X(t0)
	srai	a0, a0, 8
	lw	a1, ENEMY_Y(t0)
	srai	a1, a1, 8
	addi	a1, a1, 12
	li	a2, FIREBALL_SPEED
	la	t1, boss_hp
	lw	t1, 0(t1)
	li	t2, 3
	bgt	t1, t2, BossShootDir
	li	a2, FIREBALL_FAST
BossShootDir:
	addi	a0, a0, 18
	la	t1, boss_facing
	lw	t1, 0(t1)
	beqz	t1, BossShootSpawn
	addi	a0, a0, -22
	sub	a2, zero, a2
BossShootSpawn:
	call	SpawnFireball
	la	a0, sfx_shoot
	call	PlaySfx
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# BossMoveX: a0 = boss. x += vx, stops at walls
BossMoveX:
	addi	sp, sp, -12
	sw	ra, 0(sp)
	sw	s5, 4(sp)
	mv	s5, a0
	lw	t0, ENEMY_VX(s5)
	beqz	t0, BossMoveXEnd
	lw	t1, ENEMY_X(s5)
	add	t1, t1, t0
	sw	t1, 8(sp)		# new x
	srai	t2, t1, 8
	addi	a0, t2, BOSS_HIT_RIGHT
	bgtz	t0, BossMoveXProbe
	addi	a0, t2, BOSS_HIT_LEFT
BossMoveXProbe:
	lw	a1, ENEMY_Y(s5)
	srai	a1, a1, 8
	addi	a2, a1, BOSS_HIT_BOTTOM
	addi	a1, a1, BOSS_HIT_TOP
	call	CheckColumn
	beqz	a0, BossMoveXFree
	sw	zero, ENEMY_VX(s5)
	j	BossMoveXEnd
BossMoveXFree:
	lw	t1, 8(sp)
	sw	t1, ENEMY_X(s5)
BossMoveXEnd:
	lw	ra, 0(sp)
	lw	s5, 4(sp)
	addi	sp, sp, 12
	ret

# BossFall: a0 = boss -> a0 = 1 if on the ground
BossFall:
	addi	sp, sp, -12
	sw	ra, 0(sp)
	sw	s5, 4(sp)
	sw	s6, 8(sp)
	mv	s5, a0

	lw	t0, ENEMY_VY(s5)
	addi	t0, t0, GRAVITY
	li	t1, MAX_FALL_SPEED
	ble	t0, t1, BossFallMove
	mv	t0, t1
BossFallMove:
	sw	t0, ENEMY_VY(s5)
	lw	t1, ENEMY_Y(s5)
	add	t1, t1, t0
	sw	t1, ENEMY_Y(s5)
	blez	t0, BossFallGround

	srai	t2, t1, 8
	addi	a0, t2, BOSS_HIT_BOTTOM
	mv	s6, a0
	lw	a1, ENEMY_X(s5)
	srai	a1, a1, 8
	addi	a2, a1, BOSS_HIT_RIGHT
	addi	a1, a1, BOSS_HIT_LEFT
	call	CheckRow
	beqz	a0, BossFallGround
	srai	t1, s6, TILE_SHIFT	# landed
	slli	t1, t1, TILE_SHIFT
	addi	t1, t1, -32
	slli	t1, t1, 8
	sw	t1, ENEMY_Y(s5)
	sw	zero, ENEMY_VY(s5)

BossFallGround:
	lw	t0, ENEMY_VY(s5)
	bltz	t0, BossFallInAir
	lw	a0, ENEMY_Y(s5)
	srai	a0, a0, 8
	addi	a0, a0, 32
	lw	a1, ENEMY_X(s5)
	srai	a1, a1, 8
	addi	a2, a1, BOSS_HIT_RIGHT
	addi	a1, a1, BOSS_HIT_LEFT
	call	CheckRow
	j	BossFallEnd
BossFallInAir:
	li	a0, 0
BossFallEnd:
	lw	ra, 0(sp)
	lw	s5, 4(sp)
	lw	s6, 8(sp)
	addi	sp, sp, 12
	ret

# GetBossBox -> a4..a7 (uses t0)
GetBossBox:
	la	t0, boss
	lw	a4, ENEMY_X(t0)
	srai	a4, a4, 8
	addi	a6, a4, BOSS_HIT_RIGHT
	addi	a4, a4, BOSS_HIT_LEFT
	lw	a5, ENEMY_Y(t0)
	srai	a5, a5, 8
	addi	a7, a5, BOSS_HIT_BOTTOM
	addi	a5, a5, BOSS_HIT_TOP
	ret

# BossStarHit: a0..a3 = star box -> a0 = 1 if the star hit the boss
BossStarHit:
	addi	sp, sp, -4
	sw	ra, 0(sp)
	la	t0, boss
	lw	t1, ENEMY_STATE(t0)
	li	t2, BOSS_IDLE
	beq	t1, t2, BossStarCheck
	li	t2, BOSS_HOP
	bne	t1, t2, BossStarMiss
BossStarCheck:
	call	GetBossBox
	call	BoxesOverlap
	beqz	a0, BossStarEnd
	la	t0, boss_hurt
	lw	t1, 0(t0)
	bnez	t1, BossStarBlocked	# still flashing
	li	t1, BOSS_HURT_TIME
	sw	t1, 0(t0)
	la	t0, boss_hp
	lw	t1, 0(t0)
	addi	t1, t1, -1
	sw	t1, 0(t0)
	bgtz	t1, BossStarHurt

	la	t0, boss		# defeated
	li	t1, BOSS_DYING
	sw	t1, ENEMY_STATE(t0)
	li	t1, BOSS_DYING_TIME
	sw	t1, ENEMY_TIMER(t0)
	sw	zero, ENEMY_VX(t0)
	call	ClearFireballs
	li	a0, SCORE_BOSS
	call	AddScore
	la	t0, boss_music_on
	sw	zero, 0(t0)
	la	a0, music_boss_clear
	call	StartMusic
	j	BossStarBlocked
BossStarHurt:
	la	a0, sfx_boss_hit
	call	PlaySfx
BossStarBlocked:
	li	a0, 1
	j	BossStarEnd
BossStarMiss:
	li	a0, 0
BossStarEnd:
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# DrawBoss: a0 = frame
DrawBoss:
	la	t0, boss
	lw	t1, ENEMY_STATE(t0)
	beqz	t1, DrawBossEnd
	la	t2, boss_hurt
	lw	t2, 0(t2)
	li	t3, BOSS_DYING
	bne	t1, t3, DrawBossBlink
	li	t2, 1
DrawBossBlink:
	beqz	t2, DrawBossPos		# blink while hurt or dying
	la	t4, frame_count
	lw	t4, 0(t4)
	andi	t4, t4, 2
	bnez	t4, DrawBossEnd
DrawBossPos:
	mv	a3, a0
	lw	a1, ENEMY_X(t0)
	srai	a1, a1, 8
	la	t4, camera_x
	lw	t4, 0(t4)
	sub	a1, a1, t4
	addi	t4, a1, 32
	blez	t4, DrawBossEnd
	li	t4, SCREEN_WIDTH
	bge	a1, t4, DrawBossEnd
	lw	a2, ENEMY_Y(t0)
	srai	a2, a2, 8
	addi	a2, a2, MAP_SCREEN_Y
	li	a4, BOSS_FRAME_HURT
	bnez	t2, DrawBossFacing
	li	a4, BOSS_FRAME_JUMP
	li	t3, BOSS_HOP
	beq	t1, t3, DrawBossFacing
	li	a4, BOSS_FRAME_IDLE
DrawBossFacing:
	la	t4, boss_facing
	lw	a5, 0(t4)
	la	a0, boss_sheet
	j	DrawSpriteFrame		# tail call
DrawBossEnd:
	ret

# DrawBossBar: health bar in the bottom strip (s3 = frame, from DrawHud)
DrawBossBar:
	la	t0, boss
	lw	t1, ENEMY_STATE(t0)
	li	t2, BOSS_IDLE
	blt	t1, t2, DrawBossBarSkip
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s4, 4(sp)
	la	a0, str_boss
	li	a1, BOSS_BAR_X
	li	a2, HUD_BOTTOM_TEXT_Y
	call	DrawTextWhite
	li	s4, 0
DrawBossBarLoop:
	li	a4, COLOR_BOSS_FULL
	la	t0, boss_hp
	lw	t0, 0(t0)
	blt	s4, t0, DrawBossBarCell
	li	a4, COLOR_BOSS_EMPTY
DrawBossBarCell:
	li	t0, HEALTH_CELL
	mul	a0, s4, t0
	addi	a0, a0, BOSS_BAR_X
	addi	a0, a0, 40
	li	a1, HUD_BOTTOM_TEXT_Y
	li	a2, HEALTH_CELL_SIZE
	li	a3, HEALTH_CELL_SIZE
	mv	a5, s3
	call	DrawRect
	addi	s4, s4, 1
	li	t0, BOSS_MAX_HP
	blt	s4, t0, DrawBossBarLoop
	lw	ra, 0(sp)
	lw	s4, 4(sp)
	addi	sp, sp, 8
DrawBossBarSkip:
	ret
