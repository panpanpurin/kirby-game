# Kirby movement
# positions and speeds are 24.8 fixed point (pixel = value >> 8)

# hitbox inside the 16x16 sprite
.eqv HITBOX_LEFT	2
.eqv HITBOX_RIGHT	13
.eqv HITBOX_TOP		1
.eqv HITBOX_BOTTOM	15

# speeds in 1/256 px per frame
.eqv WALK_SPEED		512		# 2 px/frame
.eqv FLOAT_SPEED	384		# 1.5 px/frame
.eqv GRAVITY		128		# 0.5 px/frame^2
.eqv MAX_FALL_SPEED	1280		# 5 px/frame
.eqv JUMP_SPEED		1536		# 6 px/frame
.eqv FLOAT_GRAVITY	32		# slow fall while puffed up
.eqv FLOAT_MAX_FALL	256		# 1 px/frame
.eqv FLOAT_FLAP_SPEED	640		# upward push per flap

.data
player_x:	.word 0		# fixed point, level space
player_y:	.word 0
player_vx:	.word 0
player_vy:	.word 0
player_on_ground: .word 0
player_floating: .word 0
player_facing:	.word 0		# 0 = right, 1 = left
.text

# ResetPlayer
ResetPlayer:
	la	t0, level_start_x
	lw	t0, 0(t0)
	slli	t0, t0, 8
	la	t1, player_x
	sw	t0, 0(t1)
	la	t0, level_start_y
	lw	t0, 0(t0)
	slli	t0, t0, 8
	la	t1, player_y
	sw	t0, 0(t1)
	la	t1, player_vx
	sw	zero, 0(t1)
	la	t1, player_vy
	sw	zero, 0(t1)
	la	t1, player_on_ground
	sw	zero, 0(t1)
	la	t1, player_floating
	sw	zero, 0(t1)
	ret

# UpdatePlayer
UpdatePlayer:
	addi	sp, sp, -20
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	sw	s4, 8(sp)
	sw	s5, 12(sp)
	sw	s6, 16(sp)

	la	t0, input_held
	lw	s5, 0(t0)		# s5 = buttons held
	la	t0, input_pressed
	lw	s6, 0(t0)		# s6 = pressed

	# no control while knocked back or inhaling
	la	t0, player_knockback
	lw	t0, 0(t0)
	bnez	t0, UpdatePlayerNoControl
	la	t0, player_inhaling
	lw	t0, 0(t0)
	beqz	t0, UpdatePlayerControl
UpdatePlayerNoControl:
	li	s5, 0
	li	s6, 0
UpdatePlayerControl:

	# walking
	li	s3, WALK_SPEED		# s3 = speed for this frame
	la	t0, player_floating
	lw	t0, 0(t0)
	beqz	t0, UpdatePlayerDirection
	li	s3, FLOAT_SPEED
UpdatePlayerDirection:
	li	s4, 0			# s4 = vx
	andi	t0, s5, INPUT_LEFT
	beqz	t0, UpdatePlayerCheckRight
	sub	s4, s4, s3
	li	t1, 1
	la	t0, player_facing
	sw	t1, 0(t0)
UpdatePlayerCheckRight:
	andi	t0, s5, INPUT_RIGHT
	beqz	t0, UpdatePlayerStoreVx
	add	s4, s4, s3
	la	t0, player_facing
	sw	zero, 0(t0)
UpdatePlayerStoreVx:
	la	t0, player_knockback	# knockback
	lw	t0, 0(t0)
	beqz	t0, UpdatePlayerStoreVxNow
	la	t0, player_knockback_vx
	lw	s4, 0(t0)
UpdatePlayerStoreVxNow:
	la	t0, player_vx
	sw	s4, 0(t0)

	# jump / float / exhale
	la	t0, player_vy
	lw	s3, 0(t0)		# s3 = vy

	andi	t0, s6, INPUT_JUMP
	beqz	t0, UpdatePlayerJumpRelease
	la	t0, player_on_ground
	lw	t0, 0(t0)
	beqz	t0, UpdatePlayerFlap
	li	t0, JUMP_SPEED		# on the ground: jump
	sub	s3, zero, t0
	la	a0, sfx_jump
	call	PlaySfx
	j	UpdatePlayerJumpDone
UpdatePlayerFlap:
	la	t0, player_mouth_full	# can't float with mouth full
	lw	t0, 0(t0)
	bnez	t0, UpdatePlayerJumpDone
	li	t0, 1
	la	t1, player_floating
	sw	t0, 0(t1)
	li	t0, FLOAT_FLAP_SPEED
	sub	s3, zero, t0
	la	a0, sfx_flap
	call	PlaySfx
	j	UpdatePlayerJumpDone

UpdatePlayerJumpRelease:
	# short jump when released early
	la	t0, input_released
	lw	t0, 0(t0)
	andi	t0, t0, INPUT_JUMP
	beqz	t0, UpdatePlayerJumpDone
	la	t0, player_floating
	lw	t0, 0(t0)
	bnez	t0, UpdatePlayerJumpDone
	bgez	s3, UpdatePlayerJumpDone
	srai	s3, s3, 1
UpdatePlayerJumpDone:

	# s exhales
	andi	t0, s6, INPUT_DOWN
	beqz	t0, UpdatePlayerGravity
	la	t0, player_floating
	sw	zero, 0(t0)

	# gravity
UpdatePlayerGravity:
	li	t1, GRAVITY
	li	t2, MAX_FALL_SPEED
	la	t0, player_floating
	lw	t0, 0(t0)
	beqz	t0, UpdatePlayerApplyGravity
	li	t1, FLOAT_GRAVITY
	li	t2, FLOAT_MAX_FALL
UpdatePlayerApplyGravity:
	add	s3, s3, t1
	ble	s3, t2, UpdatePlayerStoreVy
	mv	s3, t2
UpdatePlayerStoreVy:
	la	t0, player_vy
	sw	s3, 0(t0)

	call	MovePlayerX
	call	MovePlayerY

	# on the ground?
	la	t0, player_y
	lw	a0, 0(t0)
	srai	a0, a0, 8
	addi	a0, a0, HITBOX_BOTTOM
	addi	a0, a0, 1
	la	t0, player_x
	lw	a1, 0(t0)
	srai	a1, a1, 8
	addi	a2, a1, HITBOX_RIGHT
	addi	a1, a1, HITBOX_LEFT
	call	CheckRow
	la	t0, player_on_ground
	sw	a0, 0(t0)
	beqz	a0, UpdatePlayerFellOut
	la	t0, player_floating	# landing ends the float
	sw	zero, 0(t0)

	# fell into a pit
UpdatePlayerFellOut:
	la	t0, player_y
	lw	t0, 0(t0)
	srai	t0, t0, 8
	la	t1, level_map
	lw	t1, 0(t1)
	lw	t1, 4(t1)		# level height
	ble	t0, t1, UpdatePlayerEnd
	call	PlayerDied

UpdatePlayerEnd:
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	lw	s4, 8(sp)
	lw	s5, 12(sp)
	lw	s6, 16(sp)
	addi	sp, sp, 20
	ret

# MovePlayerX: x += vx, stop at walls
MovePlayerX:
	addi	sp, sp, -12
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	sw	s4, 8(sp)

	la	t0, player_vx
	lw	s4, 0(t0)		# s4 = vx
	beqz	s4, MovePlayerXEnd
	la	t0, player_x
	lw	t1, 0(t0)
	add	t1, t1, s4
	sw	t1, 0(t0)
	srai	s3, t1, 8		# s3 = new x in pixels

	addi	a0, s3, HITBOX_RIGHT
	bgtz	s4, MovePlayerXProbe
	addi	a0, s3, HITBOX_LEFT
MovePlayerXProbe:
	la	t0, player_y
	lw	a1, 0(t0)
	srai	a1, a1, 8
	addi	a2, a1, HITBOX_BOTTOM
	addi	a1, a1, HITBOX_TOP
	mv	s3, a0			# s3 = probed column
	call	CheckColumn
	beqz	a0, MovePlayerXClamp

	# snap next to the wall
	srai	t1, s3, TILE_SHIFT
	slli	t1, t1, TILE_SHIFT	# left edge of the hit tile
	bgtz	s4, MovePlayerXSnapRight
	addi	t1, t1, TILE_SIZE
	li	t2, HITBOX_LEFT
	sub	t1, t1, t2
	j	MovePlayerXSnap
MovePlayerXSnapRight:
	li	t2, HITBOX_RIGHT
	sub	t1, t1, t2
	addi	t1, t1, -1
MovePlayerXSnap:
	slli	t1, t1, 8
	la	t0, player_x
	sw	t1, 0(t0)
	la	t0, player_vx
	sw	zero, 0(t0)

	# stay inside the level
MovePlayerXClamp:
	la	t0, player_x
	lw	t1, 0(t0)
	bgez	t1, MovePlayerXClampRight
	sw	zero, 0(t0)
	j	MovePlayerXEnd
MovePlayerXClampRight:
	la	t2, level_map
	lw	t2, 0(t2)
	lw	t2, 0(t2)		# level width
	li	t3, SPRITE_SIZE
	sub	t2, t2, t3
	slli	t2, t2, 8		# largest x, fixed point
	ble	t1, t2, MovePlayerXEnd
	sw	t2, 0(t0)

MovePlayerXEnd:
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	lw	s4, 8(sp)
	addi	sp, sp, 12
	ret

# MovePlayerY: y += vy, stop at floor/ceiling
MovePlayerY:
	addi	sp, sp, -12
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	sw	s4, 8(sp)

	la	t0, player_vy
	lw	s4, 0(t0)		# s4 = vy
	beqz	s4, MovePlayerYEnd
	la	t0, player_y
	lw	t1, 0(t0)
	add	t1, t1, s4
	sw	t1, 0(t0)
	srai	s3, t1, 8		# s3 = new y in pixels

	addi	a0, s3, HITBOX_BOTTOM
	bgtz	s4, MovePlayerYProbe
	addi	a0, s3, HITBOX_TOP
MovePlayerYProbe:
	la	t0, player_x
	lw	a1, 0(t0)
	srai	a1, a1, 8
	addi	a2, a1, HITBOX_RIGHT
	addi	a1, a1, HITBOX_LEFT
	mv	s3, a0			# s3 = probed row
	call	CheckRow
	beqz	a0, MovePlayerYClamp

	# snap to the floor/ceiling
	srai	t1, s3, TILE_SHIFT
	slli	t1, t1, TILE_SHIFT	# top edge of the hit tile
	bgtz	s4, MovePlayerYSnapDown
	addi	t1, t1, TILE_SIZE
	li	t2, HITBOX_TOP
	sub	t1, t1, t2
	j	MovePlayerYSnap
MovePlayerYSnapDown:
	li	t2, HITBOX_BOTTOM
	sub	t1, t1, t2
	addi	t1, t1, -1
MovePlayerYSnap:
	slli	t1, t1, 8
	la	t0, player_y
	sw	t1, 0(t0)
	la	t0, player_vy
	sw	zero, 0(t0)

	# y >= 0
MovePlayerYClamp:
	la	t0, player_y
	lw	t1, 0(t0)
	bgez	t1, MovePlayerYEnd
	sw	zero, 0(t0)
	la	t0, player_vy
	sw	zero, 0(t0)

MovePlayerYEnd:
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	lw	s4, 8(sp)
	addi	sp, sp, 12
	ret
