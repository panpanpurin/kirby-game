# Kirby's animation: picks the sprite frame from the player state

# frames in kirby_sheet
.eqv KIRBY_FRAME_IDLE	0
.eqv KIRBY_FRAME_BLINK	1
.eqv KIRBY_FRAME_WALK	2		# 4 frames: 2, 3, 4, 5
.eqv KIRBY_FRAME_JUMP	6
.eqv KIRBY_FRAME_FALL	7
.eqv KIRBY_FRAME_FLOAT	8		# 2 frames: 8, 9
.eqv KIRBY_FRAME_INHALE	10
.eqv KIRBY_FRAME_FULL	11
.eqv KIRBY_FRAME_HURT	12

# animation states
.eqv ANIM_IDLE		0
.eqv ANIM_WALK		1
.eqv ANIM_JUMP		2
.eqv ANIM_FALL		3
.eqv ANIM_FLOAT		4
.eqv ANIM_HURT		5
.eqv ANIM_INHALE	6
.eqv ANIM_FULL		7

# timings (frames)
.eqv WALK_FRAME_TIME	3		# 10 walk frames per second
.eqv WALK_FRAME_COUNT	4
.eqv FLOAT_FRAME_TIME	4
.eqv BLINK_PERIOD	90		# blink every 3 seconds...
.eqv BLINK_LENGTH	4		# eyes closed

.data
player_anim_state:	.word ANIM_IDLE
player_anim_timer:	.word 0
player_anim_frame:	.word KIRBY_FRAME_IDLE	# sheet frame to draw
.text

# UpdatePlayerAnimation (after UpdatePlayer)
UpdatePlayerAnimation:
	# pick the state
	li	t0, ANIM_HURT
	la	t1, player_knockback
	lw	t1, 0(t1)
	bnez	t1, AnimStateChosen
	li	t0, ANIM_INHALE
	la	t1, player_inhaling
	lw	t1, 0(t1)
	bnez	t1, AnimStateChosen
	li	t0, ANIM_FULL
	la	t1, player_mouth_full
	lw	t1, 0(t1)
	bnez	t1, AnimStateChosen

	li	t0, ANIM_FLOAT
	la	t1, player_floating
	lw	t1, 0(t1)
	bnez	t1, AnimStateChosen

	la	t1, player_on_ground
	lw	t1, 0(t1)
	bnez	t1, AnimOnGround
	li	t0, ANIM_JUMP
	la	t1, player_vy
	lw	t1, 0(t1)
	bltz	t1, AnimStateChosen
	li	t0, ANIM_FALL
	j	AnimStateChosen

AnimOnGround:
	li	t0, ANIM_IDLE
	la	t1, player_vx
	lw	t1, 0(t1)
	beqz	t1, AnimStateChosen	# not moving
	li	t0, ANIM_WALK

AnimStateChosen:
	# new state: restart timer
	la	t1, player_anim_state
	lw	t2, 0(t1)
	la	t3, player_anim_timer
	lw	t4, 0(t3)
	addi	t4, t4, 1
	beq	t0, t2, AnimStoreTimer
	sw	t0, 0(t1)
	li	t4, 0
AnimStoreTimer:
	sw	t4, 0(t3)		# t4 = timer, t0 = state

	# pick the frame
	li	t1, ANIM_WALK
	beq	t0, t1, AnimWalk
	li	t1, ANIM_JUMP
	beq	t0, t1, AnimJump
	li	t1, ANIM_FALL
	beq	t0, t1, AnimFall
	li	t1, ANIM_FLOAT
	beq	t0, t1, AnimFloat
	li	t5, KIRBY_FRAME_HURT
	li	t1, ANIM_HURT
	beq	t0, t1, AnimStoreFrame
	li	t5, KIRBY_FRAME_INHALE
	li	t1, ANIM_INHALE
	beq	t0, t1, AnimStoreFrame
	li	t5, KIRBY_FRAME_FULL
	li	t1, ANIM_FULL
	beq	t0, t1, AnimStoreFrame

	# idle: blink at the end of each period
	li	t5, KIRBY_FRAME_IDLE
	li	t1, BLINK_PERIOD
	rem	t2, t4, t1
	li	t1, BLINK_PERIOD
	li	t3, BLINK_LENGTH
	sub	t1, t1, t3
	blt	t2, t1, AnimStoreFrame
	li	t5, KIRBY_FRAME_BLINK
	j	AnimStoreFrame

AnimWalk:
	li	t1, WALK_FRAME_TIME
	div	t2, t4, t1
	li	t1, WALK_FRAME_COUNT
	rem	t2, t2, t1
	addi	t5, t2, KIRBY_FRAME_WALK
	j	AnimStoreFrame

AnimJump:
	li	t5, KIRBY_FRAME_JUMP
	j	AnimStoreFrame

AnimFall:
	li	t5, KIRBY_FRAME_FALL
	j	AnimStoreFrame

AnimFloat:
	li	t1, FLOAT_FRAME_TIME
	div	t2, t4, t1
	andi	t2, t2, 1
	addi	t5, t2, KIRBY_FRAME_FLOAT

AnimStoreFrame:
	la	t1, player_anim_frame
	sw	t5, 0(t1)
	ret
