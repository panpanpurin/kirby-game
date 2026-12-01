# Keyboard
# KeyMap0..3 have one bit per held key (bit n = scancode n).
# Scancodes are PS/2 set 1.

.eqv SCANCODE_W		0x11
.eqv SCANCODE_A		0x1E
.eqv SCANCODE_S		0x1F
.eqv SCANCODE_D		0x20
.eqv SCANCODE_K		0x25
.eqv SCANCODE_P		0x19
.eqv SCANCODE_ESC	0x01
.eqv SCANCODE_SPACE	0x39

# input bits
.eqv INPUT_LEFT		1
.eqv INPUT_RIGHT	2
.eqv INPUT_JUMP		4
.eqv INPUT_DOWN		8
.eqv INPUT_ATTACK	16		# inhale / spit
.eqv INPUT_PAUSE		32		# p or Esc

.data
input_held:	.word 0		# buttons held this frame
input_pressed:	.word 0
input_released:	.word 0
.text

# ReadInput: updates input_held / input_pressed / input_released
ReadInput:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	li	s3, 0			# s3 = buttons held now

	li	a0, SCANCODE_A
	call	IsKeyDown
	beqz	a0, ReadInputRight
	ori	s3, s3, INPUT_LEFT
ReadInputRight:
	li	a0, SCANCODE_D
	call	IsKeyDown
	beqz	a0, ReadInputJumpW
	ori	s3, s3, INPUT_RIGHT
ReadInputJumpW:
	li	a0, SCANCODE_W
	call	IsKeyDown
	beqz	a0, ReadInputJumpSpace
	ori	s3, s3, INPUT_JUMP
ReadInputJumpSpace:
	li	a0, SCANCODE_SPACE
	call	IsKeyDown
	beqz	a0, ReadInputDown
	ori	s3, s3, INPUT_JUMP
ReadInputDown:
	li	a0, SCANCODE_S
	call	IsKeyDown
	beqz	a0, ReadInputAttack
	ori	s3, s3, INPUT_DOWN
ReadInputAttack:
	li	a0, SCANCODE_K
	call	IsKeyDown
	beqz	a0, ReadInputPause
	ori	s3, s3, INPUT_ATTACK
ReadInputPause:
	li	a0, SCANCODE_P
	call	IsKeyDown
	beqz	a0, ReadInputEsc
	ori	s3, s3, INPUT_PAUSE
ReadInputEsc:
	li	a0, SCANCODE_ESC
	call	IsKeyDown
	beqz	a0, ReadInputStore
	ori	s3, s3, INPUT_PAUSE

ReadInputStore:
	la	t0, input_held
	lw	t1, 0(t0)		# t1 = last frame
	not	t2, t1
	and	t2, t2, s3		# pressed  = now & ~before
	not	t3, s3
	and	t3, t3, t1		# released = before & ~now
	sw	s3, 0(t0)
	la	t0, input_pressed
	sw	t2, 0(t0)
	la	t0, input_released
	sw	t3, 0(t0)

	lw	ra, 0(sp)
	lw	s3, 4(sp)
	addi	sp, sp, 8
	ret

# IsKeyDown: a0 = scancode -> a0 = 1 if held
IsKeyDown:
	srli	t0, a0, 5		# which 32-bit word
	slli	t0, t0, 2
	li	t1, KeyMap0
	add	t1, t1, t0
	lw	t1, 0(t1)
	andi	t0, a0, 31		# which bit inside the word
	srl	t1, t1, t0
	andi	a0, t1, 1
	ret
