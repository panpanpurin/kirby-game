# Combat: health, inhale/spit/swallow, star

.eqv PLAYER_MAX_HEALTH	6
.eqv INVULN_TIME	60
.eqv KNOCKBACK_TIME	10
.eqv KNOCKBACK_SPEED	384		# 1.5 px/frame
.eqv KNOCKBACK_HOP	768		# small upward bounce
.eqv INHALE_RANGE	40
.eqv INHALE_PULL	3
.eqv STAR_SPEED		5		# px/frame

.eqv HEALTH_X		10
.eqv HEALTH_Y		10
.eqv HEALTH_CELL	12		# distance between cells
.eqv HEALTH_CELL_SIZE	8
.eqv COLOR_HEALTH_FULL	239		# Kirby pink
.eqv COLOR_HEALTH_EMPTY	82		# dark gray

.data
player_health:		.word PLAYER_MAX_HEALTH
player_invuln:		.word 0
player_knockback:	.word 0		# frames left of knockback
player_knockback_vx:	.word 0
player_inhaling:	.word 0
player_mouth_full:	.word 0

star_active:	.word 0
star_x:		.word 0			# pixels, not fixed point
star_y:		.word 0
star_vx:	.word 0			# px/frame
star_timer:	.word 0
.text

# ResetCombat
ResetCombat:
	li	t0, PLAYER_MAX_HEALTH
	la	t1, player_health
	sw	t0, 0(t1)
	la	t1, player_invuln
	sw	zero, 0(t1)
	la	t1, player_knockback
	sw	zero, 0(t1)
	la	t1, player_inhaling
	sw	zero, 0(t1)
	la	t1, player_mouth_full
	sw	zero, 0(t1)
	la	t1, star_active
	sw	zero, 0(t1)
	ret

# UpdateAttack: k inhales (hold), spits if the mouth is full, exhales if floating
UpdateAttack:
	addi	sp, sp, -4
	sw	ra, 0(sp)

	la	t0, player_invuln	# count down the timers
	lw	t1, 0(t0)
	beqz	t1, UpdateAttackKnockTimer
	addi	t1, t1, -1
	sw	t1, 0(t0)
UpdateAttackKnockTimer:
	la	t0, player_knockback
	lw	t1, 0(t0)
	beqz	t1, UpdateAttackButtons
	addi	t1, t1, -1
	sw	t1, 0(t0)

UpdateAttackButtons:
	la	t0, player_inhaling
	sw	zero, 0(t0)
	la	t0, player_knockback
	lw	t0, 0(t0)
	bnez	t0, UpdateAttackEnd
	la	t0, input_pressed
	lw	t1, 0(t0)		# t1 = pressed
	la	t0, input_held
	lw	t2, 0(t0)		# t2 = held

	la	t0, player_mouth_full
	lw	t3, 0(t0)
	beqz	t3, UpdateAttackEmpty
	andi	t3, t1, INPUT_ATTACK	# mouth full: spit...
	beqz	t3, UpdateAttackSwallow
	sw	zero, 0(t0)
	la	a0, sfx_spit
	call	PlaySfx
	call	SpawnStar
	j	UpdateAttackEnd
UpdateAttackSwallow:			# ...or swallow
	andi	t3, t1, INPUT_DOWN
	beqz	t3, UpdateAttackEnd
	sw	zero, 0(t0)
	la	a0, sfx_swallow
	call	PlaySfx
	j	UpdateAttackEnd

UpdateAttackEmpty:
	la	t0, player_floating
	lw	t3, 0(t0)
	beqz	t3, UpdateAttackInhale
	andi	t3, t1, INPUT_ATTACK	# floating: k exhales
	beqz	t3, UpdateAttackEnd
	sw	zero, 0(t0)
	j	UpdateAttackEnd

UpdateAttackInhale:
	andi	t3, t2, INPUT_ATTACK
	beqz	t3, UpdateAttackEnd
	li	t3, 1
	la	t0, player_inhaling
	sw	t3, 0(t0)
	andi	t3, t1, INPUT_ATTACK	# just pressed: inhale sound
	beqz	t3, UpdateAttackEnd
	la	a0, sfx_inhale
	call	PlaySfx

UpdateAttackEnd:
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# SpawnStar
SpawnStar:
	la	t0, player_x
	lw	t1, 0(t0)
	srai	t1, t1, 8
	la	t0, player_y
	lw	t2, 0(t0)
	srai	t2, t2, 8
	li	t4, STAR_SPEED
	li	t5, 12
	la	t0, player_facing
	lw	t3, 0(t0)
	beqz	t3, SpawnStarStore
	sub	t4, zero, t4
	sub	t5, zero, t5
SpawnStarStore:
	add	t1, t1, t5
	la	t0, star_x
	sw	t1, 0(t0)
	la	t0, star_y
	sw	t2, 0(t0)
	la	t0, star_vx
	sw	t4, 0(t0)
	la	t0, star_timer
	sw	zero, 0(t0)
	li	t1, 1
	la	t0, star_active
	sw	t1, 0(t0)
	ret

# UpdateEnemyContacts: inhale, swallow, touch damage
UpdateEnemyContacts:
	addi	sp, sp, -12
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	sw	s4, 8(sp)
	la	s3, enemies
	li	s4, MAX_ENEMIES

UpdateContactsLoop:
	lw	t0, ENEMY_STATE(s3)
	li	t1, ENEMY_INHALED
	beq	t0, t1, UpdateContactsPull
	li	t1, ENEMY_ALIVE
	bne	t0, t1, UpdateContactsNext

	la	t0, player_inhaling
	lw	t0, 0(t0)
	beqz	t0, UpdateContactsTouch
	call	GetInhaleZone		# a0..a3
	mv	t6, a0
	mv	a0, s3
	call	GetEnemyBox		# a4..a7
	mv	a0, t6
	call	BoxesOverlap
	beqz	a0, UpdateContactsTouch
	li	t0, ENEMY_INHALED
	sw	t0, ENEMY_STATE(s3)
	j	UpdateContactsNext

UpdateContactsTouch:
	la	t0, player_invuln
	lw	t0, 0(t0)
	bnez	t0, UpdateContactsNext
	call	GetPlayerBox		# a0..a3
	mv	t6, a0
	mv	a0, s3
	call	GetEnemyBox
	mv	a0, t6
	call	BoxesOverlap
	beqz	a0, UpdateContactsNext
	mv	a0, s3
	call	HurtPlayer
	j	UpdateContactsEnd	# level restarted

UpdateContactsPull:
	# pull toward Kirby
	la	t0, player_x
	lw	t1, 0(t0)
	srai	t1, t1, 8		# t1 = Kirby x
	lw	t2, ENEMY_X(s3)
	srai	t2, t2, 8		# t2 = enemy x
	mv	a0, t2
	mv	a1, t1
	call	StepToward
	slli	t3, a0, 8
	sw	t3, ENEMY_X(s3)
	mv	t4, a0			# t4 = new enemy x

	la	t0, player_y
	lw	t1, 0(t0)
	srai	t1, t1, 8
	lw	a0, ENEMY_Y(s3)
	srai	a0, a0, 8
	mv	t5, t1			# t5 = Kirby y
	mv	a1, t1
	call	StepToward
	slli	t3, a0, 8
	sw	t3, ENEMY_Y(s3)

	la	t0, player_x		# reached Kirby? swallow it
	lw	t1, 0(t0)
	srai	t1, t1, 8
	bne	t4, t1, UpdateContactsNext
	bne	a0, t5, UpdateContactsNext
	sw	zero, ENEMY_STATE(s3)
	li	t0, 1
	la	t1, player_mouth_full
	sw	t0, 0(t1)
	la	a0, sfx_catch
	call	PlaySfx
	li	a0, SCORE_SWALLOW
	call	AddScore

UpdateContactsNext:
	addi	s3, s3, ENEMY_RECORD_SIZE
	addi	s4, s4, -1
	bnez	s4, UpdateContactsLoop
UpdateContactsEnd:
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	lw	s4, 8(sp)
	addi	sp, sp, 12
	ret

# StepToward: a0 = value, a1 = target -> a0 moved up to INHALE_PULL (uses t0)
StepToward:
	sub	t0, a1, a0		# distance
	li	a2, INHALE_PULL
	bgt	t0, a2, StepTowardUp
	sub	a2, zero, a2
	blt	t0, a2, StepTowardDown
	mv	a0, a1			# close enough: arrive
	ret
StepTowardUp:
	addi	a0, a0, INHALE_PULL
	ret
StepTowardDown:
	add	a0, a0, a2
	ret

# HurtPlayer: a0 = enemy
HurtPlayer:
	addi	sp, sp, -4
	sw	ra, 0(sp)

	lw	t1, ENEMY_X(a0)
	la	t0, player_x
	lw	t2, 0(t0)
	li	t3, KNOCKBACK_SPEED	# pushed away from the enemy
	bge	t2, t1, HurtPlayerPush
	sub	t3, zero, t3
HurtPlayerPush:
	la	t0, player_knockback_vx
	sw	t3, 0(t0)
	li	t3, KNOCKBACK_TIME
	la	t0, player_knockback
	sw	t3, 0(t0)
	li	t3, INVULN_TIME
	la	t0, player_invuln
	sw	t3, 0(t0)
	li	t3, KNOCKBACK_HOP
	sub	t3, zero, t3
	la	t0, player_vy
	sw	t3, 0(t0)
	la	t0, player_floating
	sw	zero, 0(t0)
	la	t0, player_inhaling
	sw	zero, 0(t0)

	la	a0, sfx_hurt
	call	PlaySfx
	la	t0, player_health
	lw	t1, 0(t0)
	addi	t1, t1, -1
	sw	t1, 0(t0)
	bgtz	t1, HurtPlayerEnd
	call	PlayerDied		# out of health
HurtPlayerEnd:
	lw	ra, 0(sp)
	addi	sp, sp, 4
	ret

# UpdateStar
UpdateStar:
	addi	sp, sp, -12
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	sw	s4, 8(sp)

	la	t0, star_active
	lw	t0, 0(t0)
	beqz	t0, UpdateStarEnd

	la	t0, star_timer
	lw	t1, 0(t0)
	addi	t1, t1, 1
	sw	t1, 0(t0)
	la	t0, star_x
	lw	t1, 0(t0)
	la	t2, star_vx
	lw	t2, 0(t2)
	add	t1, t1, t2
	sw	t1, 0(t0)

	la	t0, camera_x		# left the screen?
	lw	t0, 0(t0)
	sub	t3, t1, t0
	addi	t4, t3, 16
	blez	t4, UpdateStarStop
	li	t4, SCREEN_WIDTH
	bge	t3, t4, UpdateStarStop

	addi	a0, t1, 13		# hit a wall? (leading edge)
	bgtz	t2, UpdateStarWall
	addi	a0, t1, 2
UpdateStarWall:
	la	t0, star_y
	lw	a1, 0(t0)
	addi	a2, a1, 11
	addi	a1, a1, 4
	call	CheckColumn
	bnez	a0, UpdateStarStop

	la	s3, enemies		# hit an enemy?
	li	s4, MAX_ENEMIES
UpdateStarEnemies:
	lw	t0, ENEMY_STATE(s3)
	li	t1, ENEMY_ALIVE
	beq	t0, t1, UpdateStarCheck
	li	t1, ENEMY_INHALED
	bne	t0, t1, UpdateStarNextEnemy
UpdateStarCheck:
	mv	a0, s3
	call	GetEnemyBox
	la	t0, star_x
	lw	a0, 0(t0)
	addi	a2, a0, 13
	addi	a0, a0, 2
	la	t0, star_y
	lw	a1, 0(t0)
	addi	a3, a1, 13
	addi	a1, a1, 2
	call	BoxesOverlap
	beqz	a0, UpdateStarNextEnemy
	li	t0, ENEMY_POOF		# defeated
	sw	t0, ENEMY_STATE(s3)
	li	t0, POOF_TIME
	sw	t0, ENEMY_TIMER(s3)
	la	a0, sfx_enemy_defeat
	call	PlaySfx
	li	a0, SCORE_STAR_KILL
	call	AddScore
	j	UpdateStarStop
UpdateStarNextEnemy:
	addi	s3, s3, ENEMY_RECORD_SIZE
	addi	s4, s4, -1
	bnez	s4, UpdateStarEnemies

	la	t0, star_x		# hit the boss?
	lw	a0, 0(t0)
	addi	a2, a0, 13
	addi	a0, a0, 2
	la	t0, star_y
	lw	a1, 0(t0)
	addi	a3, a1, 13
	addi	a1, a1, 2
	call	BossStarHit
	bnez	a0, UpdateStarStop
	j	UpdateStarEnd

UpdateStarStop:
	la	t0, star_active
	sw	zero, 0(t0)
UpdateStarEnd:
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	lw	s4, 8(sp)
	addi	sp, sp, 12
	ret

# DrawStar: a0 = frame
DrawStar:
	la	t0, star_active
	lw	t0, 0(t0)
	beqz	t0, DrawStarEnd
	mv	a3, a0
	la	t0, star_x
	lw	a1, 0(t0)
	la	t0, camera_x
	lw	t0, 0(t0)
	sub	a1, a1, t0
	la	t0, star_y
	lw	a2, 0(t0)
	addi	a2, a2, MAP_SCREEN_Y
	la	t0, star_timer
	lw	a5, 0(t0)
	srli	a5, a5, 1
	andi	a5, a5, 1
	li	a4, 0
	la	a0, star
	j	DrawSpriteFrame		# tail call
DrawStarEnd:
	ret

# DrawHealth: a0 = frame
DrawHealth:
	addi	sp, sp, -16
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	sw	s4, 8(sp)
	sw	s5, 12(sp)
	mv	s5, a0
	li	s3, 0			# s3 = cell index
DrawHealthLoop:
	li	a4, COLOR_HEALTH_FULL
	la	t0, player_health
	lw	t0, 0(t0)
	blt	s3, t0, DrawHealthCell
	li	a4, COLOR_HEALTH_EMPTY
DrawHealthCell:
	li	t0, HEALTH_CELL
	mul	a0, s3, t0
	addi	a0, a0, HEALTH_X
	li	a1, HEALTH_Y
	li	a2, HEALTH_CELL_SIZE
	li	a3, HEALTH_CELL_SIZE
	mv	a5, s5
	call	DrawRect
	addi	s3, s3, 1
	li	t0, PLAYER_MAX_HEALTH
	blt	s3, t0, DrawHealthLoop

	lw	ra, 0(sp)
	lw	s3, 4(sp)
	lw	s4, 8(sp)
	lw	s5, 12(sp)
	addi	sp, sp, 16
	ret

# GetPlayerBox -> a0..a3
# GetInhaleZone -> a0..a3
# BoxesOverlap: a0..a3 = box 1, a4..a7 = box 2 -> a0 = 1 if they overlap
GetPlayerBox:
	la	t0, player_x
	lw	t0, 0(t0)
	srai	t0, t0, 8
	addi	a0, t0, HITBOX_LEFT
	addi	a2, t0, HITBOX_RIGHT
	la	t0, player_y
	lw	t0, 0(t0)
	srai	t0, t0, 8
	addi	a1, t0, HITBOX_TOP
	addi	a3, t0, HITBOX_BOTTOM
	ret

GetInhaleZone:
	la	t0, player_x
	lw	t0, 0(t0)
	srai	t0, t0, 8
	addi	t0, t0, 8		# Kirby's center
	la	t1, player_facing
	lw	t1, 0(t1)
	bnez	t1, GetInhaleZoneLeft
	mv	a0, t0
	addi	a2, t0, INHALE_RANGE
	j	GetInhaleZoneY
GetInhaleZoneLeft:
	li	a0, INHALE_RANGE
	sub	a0, t0, a0
	mv	a2, t0
GetInhaleZoneY:
	la	t0, player_y
	lw	t0, 0(t0)
	srai	t0, t0, 8
	addi	a1, t0, -8
	addi	a3, t0, 23
	ret

BoxesOverlap:
	bgt	a0, a6, BoxesOverlapNo	# box 1 is right of box 2
	bgt	a4, a2, BoxesOverlapNo	# box 1 is left of box 2
	bgt	a1, a7, BoxesOverlapNo	# box 1 is below box 2
	bgt	a5, a3, BoxesOverlapNo	# box 1 is above box 2
	li	a0, 1
	ret
BoxesOverlapNo:
	li	a0, 0
	ret
