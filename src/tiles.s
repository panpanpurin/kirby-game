# Collision map: one byte per 8x8 tile (0 empty, 255 solid, 7 door)

.eqv TILE_SHIFT		3		# tiles are 8x8 pixels
.eqv TILE_SIZE		8
.eqv TILE_EMPTY		0
.eqv TILE_SOLID		255
.eqv TILE_DOOR		7

.text

# CheckRow: a0 = y, a1 = x left, a2 = x right -> a0 = 1 if any tile is solid
CheckRow:
	addi	sp, sp, -16
	sw	ra, 0(sp)
	sw	s7, 4(sp)
	sw	s8, 8(sp)
	sw	s9, 12(sp)
	mv	s7, a0			# s7 = y
	mv	s8, a1			# s8 = current x
	mv	s9, a2			# s9 = last x
CheckRowLoop:
	mv	a0, s8
	mv	a1, s7
	call	IsSolid
	bnez	a0, CheckRowEnd
	beq	s8, s9, CheckRowEnd
	addi	s8, s8, TILE_SIZE
	ble	s8, s9, CheckRowLoop
	mv	s8, s9
	j	CheckRowLoop
CheckRowEnd:
	lw	ra, 0(sp)
	lw	s7, 4(sp)
	lw	s8, 8(sp)
	lw	s9, 12(sp)
	addi	sp, sp, 16
	ret

# CheckColumn: a0 = x, a1 = y top, a2 = y bottom -> a0 = 1 if any tile is solid
CheckColumn:
	addi	sp, sp, -16
	sw	ra, 0(sp)
	sw	s7, 4(sp)
	sw	s8, 8(sp)
	sw	s9, 12(sp)
	mv	s7, a0			# s7 = x
	mv	s8, a1			# s8 = current y
	mv	s9, a2			# s9 = last y
CheckColumnLoop:
	mv	a0, s7
	mv	a1, s8
	call	IsSolid
	bnez	a0, CheckColumnEnd
	beq	s8, s9, CheckColumnEnd
	addi	s8, s8, TILE_SIZE
	ble	s8, s9, CheckColumnLoop
	mv	s8, s9
	j	CheckColumnLoop
CheckColumnEnd:
	lw	ra, 0(sp)
	lw	s7, 4(sp)
	lw	s8, 8(sp)
	lw	s9, 12(sp)
	addi	sp, sp, 16
	ret

# GetTile: a0 = x, a1 = y -> a0 = tile (0 outside the level)
GetTile:
	bltz	a0, GetTileOutside
	bltz	a1, GetTileOutside
	la	t0, level_collision
	lw	t0, 0(t0)
	lw	t1, 0(t0)		# width in tiles
	lw	t2, 4(t0)		# height in tiles
	srai	t3, a0, TILE_SHIFT
	bge	t3, t1, GetTileOutside
	srai	t4, a1, TILE_SHIFT
	bge	t4, t2, GetTileOutside
	mul	t4, t4, t1
	add	t4, t4, t3
	add	t4, t4, t0
	lbu	a0, 8(t4)
	ret
GetTileOutside:
	li	a0, TILE_EMPTY
	ret

# IsSolid: a0 = x, a1 = y -> a0 = 1 if solid
# outside left/right/top counts as solid, below the level is open
IsSolid:
	bltz	a0, IsSolidYes
	bltz	a1, IsSolidYes
	la	t0, level_collision
	lw	t0, 0(t0)		# t0 = collision map address
	lw	t1, 0(t0)		# t1 = width in tiles
	lw	t2, 4(t0)		# t2 = height in tiles
	srai	t3, a0, TILE_SHIFT	# t3 = tile column
	bge	t3, t1, IsSolidYes
	srai	t4, a1, TILE_SHIFT	# t4 = tile row
	bge	t4, t2, IsSolidNo
	mul	t4, t4, t1
	add	t4, t4, t3
	add	t4, t4, t0
	lbu	t4, 8(t4)		# skip width/height
	li	t5, TILE_SOLID
	bne	t4, t5, IsSolidNo
IsSolidYes:
	li	a0, 1
	ret
IsSolidNo:
	li	a0, 0
	ret
