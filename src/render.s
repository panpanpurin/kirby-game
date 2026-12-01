# Drawing routines
# images: .word width, height, then one byte per pixel

# DrawMap: a0 = image, a1 = scroll x, a2 = screen y, a3 = frame
DrawMap:
	li	t0, 0xFF0
	add	t0, t0, a3
	slli	t0, t0, 20		# t0 = frame address
	li	t1, SCREEN_WIDTH
	mul	t1, t1, a2
	add	t0, t0, t1		# t0 = start of screen row y

	lw	t2, 0(a0)		# t2 = width
	lw	t3, 4(a0)		# t3 = image height
	addi	t4, a0, 8
	add	t4, t4, a1
	li	t5, 0			# t5 = row counter

DrawMapRow:
	mv	a4, t4			# a4 = source cursor
	mv	a5, t0			# a5 = screen cursor
	li	t6, SCREEN_WIDTH
DrawMapPixel:
	lbu	a6, 0(a4)
	sb	a6, 0(a5)
	addi	a4, a4, 1
	addi	a5, a5, 1
	addi	t6, t6, -1
	bnez	t6, DrawMapPixel

	add	t4, t4, t2		# next image row
	addi	t0, t0, SCREEN_WIDTH	# next screen row
	addi	t5, t5, 1
	blt	t5, t3, DrawMapRow
	ret

# DrawSprite: a0 = image, a1 = x, a2 = y, a3 = frame
DrawSprite:
	li	a4, 0
	li	a5, 0

# DrawSpriteFrame: a0 = sheet, a1 = x, a2 = y, a3 = frame, a4 = index, a5 = mirror
# frames are square and stacked vertically. clips left/right only
DrawSpriteFrame:
	lw	t2, 0(a0)		# t2 = size

	# horizontal clipping
	li	t3, 0			# t3 = first visible column
	bgez	a1, DrawSpriteFrameClipRight
	sub	t3, zero, a1
DrawSpriteFrameClipRight:
	mv	t5, t2			# t5 = end column
	add	t1, a1, t2
	li	t6, SCREEN_WIDTH
	ble	t1, t6, DrawSpriteFrameClipDone
	sub	t5, t6, a1
DrawSpriteFrameClipDone:
	bge	t3, t5, DrawSpriteFrameEnd	# completely off screen

	# destination
	li	t0, 0xFF0
	add	t0, t0, a3
	slli	t0, t0, 20		# t0 = frame address
	add	t0, t0, a1		# + x
	li	t1, SCREEN_WIDTH
	mul	t1, t1, a2
	add	t0, t0, t1		# + 320*y
	add	t0, t0, t3		# + clipped columns

	# source
	mul	t4, t2, t2		# bytes per frame
	mul	t4, t4, a4
	addi	t4, t4, 8
	add	t4, t4, a0
	li	a7, 1			# a7 = source step per pixel
	beqz	a5, DrawSpriteFrameSource
	add	t4, t4, t2		# mirrored: read backwards
	addi	t4, t4, -1
	li	a7, -1
DrawSpriteFrameSource:
	mul	t1, t3, a7
	add	t4, t4, t1		# skip the clipped columns
	sub	t5, t5, t3
	li	a3, 0			# a3 = row counter
	li	a6, TRANSPARENT_COLOR

DrawSpriteFrameRow:
	mv	t1, t0
	mv	a1, t4
	mv	t6, t5
DrawSpriteFramePixel:
	lbu	a2, 0(a1)
	beq	a2, a6, DrawSpriteFrameSkip	# transparent
	sb	a2, 0(t1)
DrawSpriteFrameSkip:
	add	a1, a1, a7
	addi	t1, t1, 1
	addi	t6, t6, -1
	bnez	t6, DrawSpriteFramePixel

	add	t4, t4, t2		# next source row
	addi	t0, t0, SCREEN_WIDTH	# next screen row
	addi	a3, a3, 1
	blt	a3, t2, DrawSpriteFrameRow
DrawSpriteFrameEnd:
	ret

# DrawRect: a0 = x, a1 = y, a2 = w, a3 = h, a4 = color, a5 = frame
DrawRect:
	li	t0, 0xFF0
	add	t0, t0, a5
	slli	t0, t0, 20
	add	t0, t0, a0
	li	t1, SCREEN_WIDTH
	mul	t1, t1, a1
	add	t0, t0, t1		# t0 = top-left pixel
	li	t2, 0			# t2 = row counter
DrawRectRow:
	mv	t1, t0
	mv	t3, a2
DrawRectPixel:
	sb	a4, 0(t1)
	addi	t1, t1, 1
	addi	t3, t3, -1
	bnez	t3, DrawRectPixel
	addi	t0, t0, SCREEN_WIDTH
	addi	t2, t2, 1
	blt	t2, a3, DrawRectRow
	ret
