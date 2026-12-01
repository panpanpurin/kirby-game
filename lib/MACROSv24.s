# Definitions and macros v2.4 - Prof. Marcus Vinicius Lamar
# include this file first

# Jumps to %target when running on the DE1-SoC (there gp = 0).
.macro DE1(%reg,%target)
	li %reg, 0x10008000
	bne gp, %reg, %target
.end_macro

# Jumps when the CPU has the F extension (floating point).
.macro HAS_F(%reg,%target)
	csrr %reg, misa
	andi %reg, %reg, 0x020
	bnez %reg, %target
.end_macro

# Jumps when the CPU has no F extension.
.macro NO_F(%reg,%target)
	csrr %reg, misa
	andi %reg, %reg, 0x020
	beqz %reg, %target
.end_macro

# Jumps when the CPU has the M extension (mul/div).
.macro HAS_M(%reg,%target)
	csrr %reg, misa
	srli %reg, %reg, 12
	andi %reg, %reg, 0x001
	bnez %reg, %target
.end_macro

# Jumps when the CPU has no M extension.
.macro NO_M(%reg,%target)
	csrr %reg, misa
	srli %reg, %reg, 12
	andi %reg, %reg, 0x001
	beqz %reg, %target
.end_macro

# %rd = %r1 * %r2 without the M extension.
.macro MULTIPLY(%rd,%r1,%r2)
		addi 	sp, sp, -12
		sw	a0, 0(sp)
		sw	a1, 4(sp)
		sw	ra, 8(sp)

		mv 	a0, %r1
		mv 	a1, %r2
		jal 	__mulsi3
        	csrw	a0,uscratch

		lw	a0, 0(sp)
		lw	a1, 4(sp)
		lw	ra, 8(sp)
		addi 	sp, sp, 12
		csrr	%rd,uscratch
.end_macro

# %rd = %r1 / 10 (unsigned) without the M extension.
# https://stackoverflow.com/questions/5558492/divide-by-10-using-bit-shifts
.macro DIVU10(%rd,%r1)
		addi 	sp, sp, -16
		sw	a0, 0(sp)
		sw	a4, 4(sp)
		sw	a5, 8(sp)
		sw	ra, 12(sp)
	mv 	a0, %r1
        srli    a4,a0,1
        srli    a5,a0,2
        add     a5,a4,a5
        srli    a4,a5,4
        add     a4,a4,a5
        srli    a5,a4,8
        add     a4,a5,a4
        srli    a5,a4,16
        add     a5,a5,a4
        srli    a5,a5,3
        slli    a4,a5,2
        add     a4,a4,a5
        slli    a4,a4,1
        sub     a0,a0,a4
        sltiu   a0,a0,10
        xori    a0,a0,1
        add     a0,a0,a5
        csrw	a0,uscratch
        	lw	a0, 0(sp)
		lw	a4, 4(sp)
		lw	a5, 8(sp)
		lw	ra, 12(sp)
		addi 	sp, sp, 16
	csrr	%rd,uscratch
.end_macro

# %rd = %r1 / 10 (signed) without the M extension.
.macro DIV10(%rd,%r1)
		addi 	sp,sp,-12
		sw	a0,0(sp)
		sw	a1,4(sp)
		sw	a2,8(sp)
		mv 	a2,%r1
		srai 	a1,a2,31
		mv 	a0,a2
		beqz 	a1,div10.skip1
		neg 	a0,a2
div10.skip1:	DIVU10(%rd,a0)
		beqz 	a1,div10.skip2
		neg 	%rd,%rd
div10.skip2:	csrw	%rd,uscratch
		lw	a0,0(sp)
		lw 	a1,4(sp)
		lw	a2,8(sp)
		addi 	sp,sp,12
		csrr	%rd,uscratch
.end_macro

# %rd = %r1 % 10 (unsigned) without the M extension.
.macro REMU10(%rd,%r1)
		addi 	sp,sp,-16
		sw	a0,0(sp)
		sw	a1,4(sp)
		sw	a2,8(sp)
		sw	a3,12(sp)

		mv 	a3,%r1
		li 	a2,10
		DIVU10(a0,a3)
		MULTIPLY(a1,a0,a2)
		sub 	%rd,a3,a1

		csrw	%rd,uscratch
		lw	a0,0(sp)
		lw 	a1,4(sp)
		lw	a2,8(sp)
		lw	a3,12(sp)
		addi 	sp,sp,16
		csrr	%rd,uscratch
.end_macro

# %rd = %r1 % 10 (signed) without the M extension.
.macro REM10(%rd,%r1)
		addi 	sp,sp,-16
		sw	a0,0(sp)
		sw	a1,4(sp)
		sw	a2,8(sp)
		sw	a3,12(sp)

		mv 	a3,%r1
		li 	a2,10
		DIV10(a0,a3)
		MULTIPLY(a1,a0,a2)
		sub 	%rd,a3,a1

		csrw	%rd,uscratch
		lw	a0,0(sp)
		lw 	a1,4(sp)
		lw	a2,8(sp)
		lw 	a3,12(sp)
		addi 	sp,sp,16
		csrr	%rd,uscratch
.end_macro

# MMIO address map
.eqv VGAADDRESSINI0     0xFF000000
.eqv VGAADDRESSEND0     0xFF012C00
.eqv VGAADDRESSINI1     0xFF100000
.eqv VGAADDRESSEND1     0xFF112C00
.eqv NUMROWS          240
.eqv NUMCOLUMNS         320
.eqv VGAFRAMESELECT	0xFF200604

.eqv KDMMIO_Ctrl	0xFF200000
.eqv KDMMIO_Data	0xFF200004

.eqv KeyboardBuffer0     0xFF200100
.eqv KeyboardBuffer1     0xFF200104

.eqv KeyboardMouseSelect      0xFF200110
.eqv MouseBuffer        0xFF200114

.eqv AudioBase		0xFF200160
.eqv AudioINL           0xFF200160
.eqv AudioINR           0xFF200164
.eqv AudioOUTL          0xFF200168
.eqv AudioOUTR          0xFF20016C
.eqv AudioCTRL1         0xFF200170
.eqv AudioCTRL2         0xFF200174

# Synthesizer
.eqv NoteData           0xFF200178
.eqv NoteClock          0xFF20017C
.eqv NoteMelody         0xFF200180
.eqv MusicTempo         0xFF200184
.eqv MusicAddress       0xFF200188

.eqv IrDA_CTRL 		0xFF200500
.eqv IrDA_RX 		0xFF200504
.eqv IrDA_TX		0xFF200508

.eqv STOPWATCH		0xFF200510

.eqv LFSR		0xFF200514

.eqv KeyMap0		0xFF200520
.eqv KeyMap1		0xFF200524
.eqv KeyMap2		0xFF200528
.eqv KeyMap3		0xFF20052C

.eqv TimerLOW		0xFF200700
.eqv TimerHIGH		0xFF200704
.eqv InterLOW		0xFF200708
.eqv InterHIGH		0xFF20070C

.eqv FDIVIDER		0xFF200710

.text

# Install the exception handler from SYSTEMv24.s
 	la 	tp, ExceptionHandling
 	csrw 	tp, utvec
 	csrsi 	ustatus, 1
