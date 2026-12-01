# Exception and ecall handler v2.4 - Prof. Marcus Vinicius Lamar
# ecalls 1XX use the bitmap display and keyboard MMIO

.data
.align 2

# 8x8 font (ZX Spectrum), 8 bytes per character from ' ' to '~'.
# Byte n is row n; bit 0 is the rightmost pixel.
FontTable:
.word 	0x00000000, 0x00000000, 0x10101010, 0x00100010, 0x00002828, 0x00000000, 0x28FE2828, 0x002828FE,
	0x38503C10, 0x00107814, 0x10686400, 0x00004C2C, 0x28102818, 0x003A4446, 0x00001010, 0x00000000,
	0x20201008, 0x00081020, 0x08081020, 0x00201008, 0x38549210, 0x00109254, 0xFE101010, 0x00101010,
	0x00000000, 0x10081818, 0xFE000000, 0x00000000, 0x00000000, 0x18180000, 0x10080402, 0x00804020,
	0x54444438, 0x00384444, 0x10103010, 0x00381010, 0x08044438, 0x007C2010, 0x18044438, 0x00384404,
	0x7C482818, 0x001C0808, 0x7840407C, 0x00384404, 0x78404438, 0x00384444, 0x1008047C, 0x00202020,
	0x38444438, 0x00384444, 0x3C444438, 0x00384404, 0x00181800, 0x00001818, 0x00181800, 0x10081818,
	0x20100804, 0x00040810, 0x00FE0000, 0x000000FE, 0x04081020, 0x00201008, 0x08044438, 0x00100010,
	0x545C4438, 0x0038405C, 0x7C444438, 0x00444444, 0x78444478, 0x00784444, 0x40404438, 0x00384440,
	0x44444478, 0x00784444, 0x7840407C, 0x007C4040, 0x7C40407C, 0x00404040, 0x5C404438, 0x00384444,
	0x7C444444, 0x00444444, 0x10101038, 0x00381010, 0x0808081C, 0x00304848, 0x70484444, 0x00444448,
	0x20202020, 0x003C2020, 0x92AAC682, 0x00828282, 0x54546444, 0x0044444C, 0x44444438, 0x00384444,
	0x38242438, 0x00202020, 0x44444438, 0x0C384444, 0x78444478, 0x00444850, 0x38404438, 0x00384404,
	0x1010107C, 0x00101010, 0x44444444, 0x00384444, 0x28444444, 0x00101028, 0x54828282, 0x00282854,
	0x10284444, 0x00444428, 0x10284444, 0x00101010, 0x1008047C, 0x007C4020, 0x20202038, 0x00382020,
	0x10204080, 0x00020408, 0x08080838, 0x00380808, 0x00442810, 0x00000000, 0x00000000, 0xFE000000,
	0x00000810, 0x00000000, 0x3C043800, 0x003A4444, 0x24382020, 0x00582424, 0x201C0000, 0x001C2020,
	0x48380808, 0x00344848, 0x44380000, 0x0038407C, 0x70202418, 0x00202020, 0x443A0000, 0x38043C44,
	0x64584040, 0x00444444, 0x10001000, 0x00101010, 0x10001000, 0x60101010, 0x28242020, 0x00242830,
	0x08080818, 0x00080808, 0x49B60000, 0x00414149, 0x24580000, 0x00242424, 0x44380000, 0x00384444,
	0x24580000, 0x20203824, 0x48340000, 0x08083848, 0x302C0000, 0x00202020, 0x201C0000, 0x00380418,
	0x10381000, 0x00101010, 0x48480000, 0x00344848, 0x44440000, 0x00102844, 0x82820000, 0x0044AA92,
	0x28440000, 0x00442810, 0x24240000, 0x38041C24, 0x043C0000, 0x003C1008, 0x2010100C, 0x000C1010,
	0x10101010, 0x00101010, 0x04080830, 0x00300808, 0x92600000, 0x0000000C, 0x243C1818, 0xA55A7E3C,
	0x99FF5A81, 0x99663CFF, 0x10280000, 0x00000028, 0x10081020, 0x00081020

# PS/2 scancode -> ASCII
ScanCodeTable:

.byte 	0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
	0x00, 0x00, 0x00, 0x00, 0x00, 0x71, 0x31, 0x00, 0x00, 0x00, 0x7a, 0x73, 0x61, 0x77, 0x32, 0x00,
	0x00, 0x63, 0x78, 0x64, 0x65, 0x34, 0x33, 0x00, 0x00, 0x20, 0x76, 0x66, 0x74, 0x72, 0x35, 0x00,
	0x00, 0x6e, 0x62, 0x68, 0x67, 0x79, 0x36, 0x00, 0x00, 0x00, 0x6d, 0x6a, 0x75, 0x37, 0x38, 0x00,
	0x00, 0x2c, 0x6b, 0x69, 0x6f, 0x30, 0x39, 0x00, 0x00, 0x2e, 0x2f, 0x6c, 0x3b, 0x70, 0x2d, 0x00,
	0x00, 0x00, 0x27, 0x00, 0x00, 0x3d, 0x00, 0x00, 0x00, 0x00, 0x0A, 0x5b, 0x00, 0x5d, 0x00, 0x00,
	0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x08, 0x00, 0x00, 0x31, 0x00, 0x34, 0x37, 0x00, 0x00, 0x00,
	0x30, 0x2e, 0x32, 0x35, 0x36, 0x38, 0x00, 0x00,	0x00, 0x2b, 0x33, 0x2d, 0x2a, 0x39, 0x00, 0x00,
	0x00, 0x00, 0x00, 0x00, 0x00, 0x00

# PS/2 scancode -> ASCII with shift
ScanCodeShiftTable:
.byte   0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
	0x00, 0x00, 0x00, 0x00, 0x00, 0x51, 0x21, 0x00, 0x00, 0x00, 0x5a, 0x53, 0x41, 0x57, 0x40, 0x00,
	0x00, 0x43, 0x58, 0x44, 0x45, 0x24, 0x23, 0x00, 0x00, 0x00, 0x56, 0x46, 0x54, 0x52, 0x25, 0x00,
	0x00, 0x4e, 0x42, 0x48, 0x47, 0x59, 0x5e, 0x00, 0x00, 0x00, 0x4d, 0x4a, 0x55, 0x26, 0x2a, 0x00,
	0x00, 0x3c, 0x4b, 0x49, 0x4f, 0x29, 0x28, 0x00, 0x00, 0x3e, 0x3f, 0x4c, 0x3a, 0x50, 0x5f, 0x00,
	0x00, 0x00, 0x22, 0x00, 0x00, 0x2b, 0x00, 0x00, 0x00, 0x00, 0x00, 0x7b, 0x00, 0x7d, 0x00, 0x00,
	0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
	0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
	0x00, 0x00, 0x00, 0x00, 0x00, 0x00

.align 2

# Buffer for readString, readFloat, etc. (512 characters)
TempBuffer:
.space 512

HexDigits:		.string "0123456789ABCDEF  "
NumDenormP:		.string "+denorm"
NumDenormN:		.string "-denorm"
NumZero:		.string "0.00000000"
NumInfP:		.string "+Infinity"
NumInfN:		.string "-Infinity"
NumNaN:			.string "NaN"

# Exception messages
Cause0: 		.string "Error: 0 Instruction address misaligned "
Cause1: 		.string "Error: 1 Instruction access fault "
Cause2: 		.string "Error: 2 Illegal Instruction "
Cause4: 		.string "Error: 4 Load address misaligned "
Cause5:			.string "Error: 5 Load access fault "
Cause6: 		.string "Error: 6 Store address misaligned "
Cause7: 		.string "Error: 7 Store access fault "
CauseD:			.string "Error: Unknown "
CauseE:			.string "Error: Ecall "

PC:     		.string "PC: "
Addrs:  		.string "Addrs: "
Instr:  		.string "Instr: "

.text

	csrwi ucause,1

# Entry point for every exception and ecall (utvec points here).
ExceptionHandling:	addi 	sp, sp, -8
	sw 	t0, 0(sp)
	sw 	s10, 4(sp)

	csrr	s10,ucause

	li 	t0, 8
	bne 	t0, s10, errorExceptions

	lw 	t0, 0(sp)
    	lw 	s10, 4(sp)
    	addi 	sp, sp, 8
	j 	ecallException

# Errors: blue screen with the cause, address and PC, then exit
errorExceptions: csrr 	s11, utval
	addi 	a0, zero, 0xc0
	addi 	a1, zero, 0
	addi 	a7, zero, 148
	jal 	clearScreen

End_Cause0:	li 	t0, 0
		bne 	t0, s10, End_Cause1
		la 	a0, Cause0
		li 	a1, 0
		li 	a2, 1
		li 	a3, 0x0000c0ff
		jal	printString
		j	End_uepc

End_Cause1:	li 	t0, 1
		bne 	t0, s10, End_Cause2
		la 	a0, Cause1
		li 	a1, 0
		li 	a2, 1
		li 	a3, 0x0000c0ff
		jal 	printString
		j	End_uepc

End_Cause2:	li 	t0, 2
		bne 	t0, s10, End_Cause4
		la 	a0, Cause2
		li 	a1, 0
		li 	a2, 1
		li 	a3, 0x0000c0ff
		jal 	printString

		la 	a0, Instr
		j	End_utval

End_Cause4:	addi 	t0, zero, 4
		bne	t0, s10, End_Cause5
		la 	a0, Cause4
		li 	a1, 0
		li 	a2, 1
		li 	a3, 0x0000c0ff
		jal	printString

		la 	a0, Addrs
		j	End_utval

End_Cause5:	li 	t0, 5
		bne 	t0, s10, End_Cause6
		la 	a0, Cause5
		li 	a1, 0
		li 	a2, 1
		li 	a3, 0x0000c0ff
		jal 	printString

		la 	a0, Addrs
		j	End_utval

End_Cause6:	li 	t0, 6
		bne 	t0, s10, End_Cause7
		la 	a0, Cause6
		li 	a1, 0
		li 	a2, 1
		li 	a3, 0x0000c0ff
		jal 	printString

		la 	a0, Addrs
		j	End_utval

End_Cause7:	li 	t0, 7
		bne 	t0, s10, End_CauseD
		la 	a0, Cause7
		li 	a1, 0
		li 	a2, 1
		li 	a3, 0x0000c0ff
		jal 	printString

		la 	a0, Addrs
		j	End_utval

End_CauseD: 	la 	a0, CauseD
		li 	a1, 0
		li 	a2, 1
		li 	a3, 0x0000c0ff
		jal 	printString

		la 	a0, Addrs

End_utval:	li 	a1, 0
		li 	a2, 24
		li 	a3, 0x000c0ff
		jal	printString

		mv 	a0, s11
		li 	a1, 56
		li 	a2, 24
		li 	a3, 0x0000c0ff
		jal 	printHex

End_uepc: 	la 	a0, PC
		li 	a1, 0
		li 	a2, 12
		li 	a3, 0x000c0ff
		jal 	printString

		csrr 	a0, uepc
		li	a1, 28
		li 	a2, 12
		li 	a3, 0x0000c0ff
		jal 	printHex

		j goToExit

# Ecalls: saves every register, runs the ecall in a7, restores
# every register except a0/a1 and fa0/fa1 (the results)
ecallException:   addi    sp, sp, -264
    sw     x1,    0(sp)
    sw     x2,    4(sp)
    sw     x3,    8(sp)
    sw     x4,   12(sp)
    sw     x5,   16(sp)
    sw     x6,   20(sp)
    sw     x7,   24(sp)
    sw     x8,   28(sp)
    sw     x9,   32(sp)
    sw     x10,  36(sp)
    sw     x11,  40(sp)
    sw     x12,  44(sp)
    sw     x13,  48(sp)
    sw     x14,  52(sp)
    sw     x15,  56(sp)
    sw     x16,  60(sp)
    sw     x17,  64(sp)
    sw     x18,  68(sp)
    sw     x19,  72(sp)
    sw     x20,  76(sp)
    sw     x21,  80(sp)
    sw     x22,  84(sp)
    sw     x23,  88(sp)
    sw     x24,  92(sp)
    sw     x25,  96(sp)
    sw     x26, 100(sp)
    sw     x27, 104(sp)
    sw     x28, 108(sp)
    sw     x29, 112(sp)
    sw     x30, 116(sp)
    sw     x31, 120(sp)
    NO_F(s8,ecallException.noFloat)
    fsw    f0,  124(sp)
    fsw    f1,  128(sp)
    fsw    f2,  132(sp)
    fsw    f3,  136(sp)
    fsw    f4,  140(sp)
    fsw    f5,  144(sp)
    fsw    f6,  148(sp)
    fsw    f7,  152(sp)
    fsw    f8,  156(sp)
    fsw    f9,  160(sp)
    fsw    f10, 164(sp)
    fsw    f11, 168(sp)
    fsw    f12, 172(sp)
    fsw    f13, 176(sp)
    fsw    f14, 180(sp)
    fsw    f15, 184(sp)
    fsw    f16, 188(sp)
    fsw    f17, 192(sp)
    fsw    f18, 196(sp)
    fsw    f19, 200(sp)
    fsw    f20, 204(sp)
    fsw    f21, 208(sp)
    fsw    f22, 212(sp)
    fsw    f23, 216(sp)
    fsw    f24, 220(sp)
    fsw    f25, 224(sp)
    fsw    f26, 228(sp)
    fsw    f27, 232(sp)
    fsw    f28, 236(sp)
    fsw    f29, 240(sp)
    fsw    f30, 244(sp)
    fsw    f31, 248(sp)
 ecallException.noFloat:

    add     t0, zero, zero
    add     t1, zero, zero
    add     t2, zero, zero
    add     t3, zero, zero
    add     t4, zero, zero
    add     t5, zero, zero
    add     t6, zero, zero

    addi    t0, zero, 10
    beq     t0, a7, goToExit
    addi    t0, zero, 110
    beq     t0, a7, goToExit

    addi    t0, zero, 1
    beq     t0, a7, goToPrintInt
    addi    t0, zero, 101
    beq     t0, a7, goToPrintInt

    addi    t0, zero, 2
    beq     t0, a7, goToPrintFloat
    addi    t0, zero, 102
    beq     t0, a7, goToPrintFloat

    addi    t0, zero, 3
    beq     t0, a7, goToPrintDouble
    addi    t0, zero, 103
    beq     t0, a7, goToPrintDouble

    addi    t0, zero, 4
    beq     t0, a7, goToPrintString
    addi    t0, zero, 104
    beq     t0, a7, goToPrintString

    addi    t0, zero, 5
    beq     t0, a7, goToReadInt
    addi    t0, zero, 105
    beq     t0, a7, goToReadInt

    addi    t0, zero, 6
    beq     t0, a7, goToReadFloat
    addi    t0, zero, 106
    beq     t0, a7, goToReadFloat

    addi    t0, zero, 7
    beq     t0, a7, goToReadDouble
    addi    t0, zero, 107
    beq     t0, a7, goToReadDouble

    addi    t0, zero, 8
    beq     t0, a7, goToReadString
    addi    t0, zero, 108
    beq     t0, a7, goToReadString

    addi    t0, zero, 11
    beq     t0, a7, goToPrintChar
    addi    t0, zero, 111
    beq     t0, a7, goToPrintChar

    addi    t0, zero, 12
    beq     t0, a7, goToReadChar
    addi    t0, zero, 112
    beq     t0, a7, goToReadChar

    addi    t0, zero, 30
    beq     t0, a7, goToTime
    addi    t0, zero, 130
    beq     t0, a7, goToTime

    addi    t0, zero, 31
    beq     t0, a7, goToMidiOut
    addi    t0, zero, 131
    beq     t0, a7, goToMidiOut

    addi    t0, zero, 32
    beq     t0, a7, goToSleep
    addi    t0, zero, 132
    beq     t0, a7, goToSleep

    addi    t0, zero, 33
    beq     t0, a7, goToMidiOutSync
    addi    t0, zero, 133
    beq     t0, a7, goToMidiOutSync

    addi    t0, zero, 34
    beq     t0, a7, goToPrintHex
    addi    t0, zero, 134
    beq     t0, a7, goToPrintHex

    addi    t0, zero, 36
    beq     t0, a7, goToPrintIntUnsigned
    addi    t0, zero, 136
    beq     t0, a7, goToPrintIntUnsigned

    addi    t0, zero, 41
    beq     t0, a7, goToRandom
    addi    t0, zero, 141
    beq     t0, a7, goToRandom

    addi    t0, zero, 42
    beq     t0, a7, goToRandom2
    addi    t0, zero, 142
    beq     t0, a7, goToRandom2

    addi    t0, zero, 47
    beq     t0, a7, goToBRES
    addi    t0, zero, 147
    beq     t0, a7, goToBRES

    addi    t0, zero, 48
    beq     t0, a7, goToCLS
    addi    t0, zero, 148
    beq     t0, a7, goToCLS

    jal MissingEcall

	goToExit:   	DE1(s8,goToExitDE1)
			li 	a7, 10
			ecall
	goToExitDE1:	j 	goToExitDE1

	goToPrintInt:	jal     printInt
			j       endEcall

	goToPrintString: jal     printString
			 j       endEcall

	goToPrintChar:	jal     printChar
			j       endEcall

	goToPrintFloat: NO_F(s8,MissingEcall)
			jal     printFloat
			j       endEcall

	goToPrintDouble: NO_F(s8,MissingEcall)
			jal     printDouble
			j       endEcall

	goToReadChar:	jal     readChar
			j       endEcall

	goToReadInt:   	jal     readInt
			j       endEcall

	goToReadString:	jal     readString
			j       endEcall

	goToReadFloat:	NO_F(s8,MissingEcall)
			jal     readFloat
			j       endEcall

	goToReadDouble:	NO_F(s8,MissingEcall)
			jal     readDouble
			j       endEcall

	goToPrintHex:	jal     printHex
			j       endEcall

	goToPrintIntUnsigned: 	jal	printIntUnsigned
				j	endEcall

	goToMidiOut:	jal     midiOut
			j       endEcall

	goToMidiOutSync: jal     midiOutSync
			 j       endEcall

	goToTime:	jal     Time
			j       endEcall

	goToSleep:	jal     Sleep
			j       endEcall

	goToRandom:	jal     Random
			j       endEcall

	goToRandom2:	jal     Random2
			j       endEcall

	goToCLS:	jal     clearScreen
			j       endEcall

	goToBRES:	jal     BRESENHAM
			j       endEcall

endEcall:  	lw	x1,   0(sp)
		lw	x2,   4(sp)
		lw	x3,   8(sp)
		lw	x4,  12(sp)
		lw	x5,  16(sp)
		lw	x6,  20(sp)
		lw	x7,  24(sp)
		lw	x8,  28(sp)
		lw	x9,  32(sp)

		lw     x12, 44(sp)
		lw     x13, 48(sp)
		lw     x14, 52(sp)
		lw     x15, 56(sp)
		lw     x16, 60(sp)
		lw     x17, 64(sp)
		lw     x18, 68(sp)
		lw     x19, 72(sp)
		lw     x20, 76(sp)
		lw     x21, 80(sp)
		lw     x22, 84(sp)
		lw     x23, 88(sp)
		lw     x24, 92(sp)
		lw     x25, 96(sp)
		lw     x26, 100(sp)
		lw     x27, 104(sp)
		lw     x28, 108(sp)
		lw     x29, 112(sp)
		lw     x30, 116(sp)
		lw     x31, 120(sp)
		NO_F(s8,endEcall.noFloat)
		flw    f0,  124(sp)
		flw    f1,  128(sp)
		flw    f2,  132(sp)
		flw    f3,  136(sp)
		flw    f4,  140(sp)
		flw    f5,  144(sp)
		flw    f6,  148(sp)
		flw    f7,  152(sp)
		flw    f8,  156(sp)
		flw    f9,  160(sp)

		flw    f12, 172(sp)
		flw    f13, 176(sp)
		flw    f14, 180(sp)
		flw    f15, 184(sp)
		flw    f16, 188(sp)
		flw    f17, 192(sp)
		flw    f18, 196(sp)
		flw    f19, 200(sp)
		flw    f20, 204(sp)
		flw    f21, 208(sp)
		flw    f22, 212(sp)
		flw    f23, 216(sp)
		flw    f24, 220(sp)
		flw    f25, 224(sp)
		flw    f26, 228(sp)
		flw    f27, 232(sp)
		flw    f28, 236(sp)
		flw    f29, 240(sp)
		flw    f30, 244(sp)
		flw    f31, 248(sp)

endEcall.noFloat:	addi    sp, sp, 264

		csrr 	tp, uepc
		addi 	tp, tp, 4
		csrw 	tp, uepc
		uret

# Unknown ecall, or a floating-point ecall on a CPU without F
MissingEcall: addi 	a0, zero, 0xc0
		addi 	a1, zero, 0
		mv 	a6, a7
		addi 	a7, zero, 148
		jal 	clearScreen
  		la 	a0, CauseE
		li 	a1, 0
		li 	a2, 1
		li 	a3, 0x0000c0ff
		jal 	printString
		mv 	a0, a6
		li 	a1, 104
		li 	a2, 1
		li 	a3, 0x0000c0ff
		jal 	printInt
		csrr	a0,uepc
		li 	a1, 136
		li 	a2, 1
		li 	a3, 0x0000c0ff
		jal 	printHex
		j 	goToExit

# printInt (ecall 101): a0 = number, a1 = x, a2 = y,
# a3 = colors 0xBBFF (background, foreground), a4 = frame
printInt:	addi 	sp, sp, -4
		sw 	ra, 0(sp)
		la 	t0, TempBuffer

		bge 	a0, zero, printInt.positive
		li 	t1, '-'
		sb 	t1, 0(t0)
		addi 	t0, t0, 1
		sub 	a0, zero, a0

printInt.positive:  li 	t2, 10
		li 	t1, 0

printInt.loop1:	HAS_M(s8,printInt.skip1)
		DIV10(t4,a0)
		REM10(t3,a0)
		j 	printInt.skip1d
printInt.skip1:	div 	t4, a0, t2
		rem 	t3, a0, t2
printInt.skip1d:addi 	sp, sp, -4
		sw 	t3, 0(sp)
		mv 	a0, t4
		addi 	t1, t1, 1
		bne 	a0, zero, printInt.loop1

printInt.loop2:	lw 	t2, 0(sp)
		addi 	sp, sp, 4
		addi 	t2, t2, 48
		sb 	t2, 0(t0)
		addi 	t0, t0, 1
		addi 	t1, t1, -1
		bne 	t1, zero, printInt.loop2
		sb 	zero, 0(t0)

		la 	a0, TempBuffer
		jal 	printString

		lw 	ra, 0(sp)
		addi 	sp, sp, 4
printInt.end:	ret

# printHex (ecall 134): a0 = number, a1 = x, a2 = y,
# a3 = colors, a4 = frame
printHex:	addi    sp, sp, -4
    		sw      ra, 0(sp)
		mv 	t0, a0
		la 	t1, HexDigits
		la 	t2, TempBuffer

		li 	t3,'0'
		sb 	t3,0(t2)
		li 	t3,'x'
		sb 	t3,1(t2)
		addi 	t2,t2,2

		li 	t3, 28
printHex.loop:	blt 	t3, zero, printHex.loopEnd
		srl 	t4, t0, t3
		andi 	t4, t4, 0x000F
		add 	t4, t1, t4
		lb 	t4, 0(t4)
		sb 	t4, 0(t2)
		addi 	t2, t2, 1
		addi 	t3, t3, -4
		j 	printHex.loop

printHex.loopEnd: sb 	zero,0(t2)
		la 	a0, TempBuffer
    		jal	printString

		lw 	ra, 0(sp)
		addi 	sp, sp, 4
printHex.end:	ret

# printString (ecall 104): a0 = string address, a1 = x,
# a2 = y, a3 = colors, a4 = frame
printString:	addi	sp, sp, -8
    		sw	ra, 0(sp)
    		sw	s0, 4(sp)
    		mv	s0, a0

printString.loop:lb	a0, 0(s0)

    		beq     a0, zero, printString.loopEnd

    		jal     printChar

		addi    a1, a1, 8
		li 	t6, 313
		blt	a1, t6, printString.sameLine
    		addi    a2, a2, 8
    		mv    	a1, zero

printString.sameLine:	addi    s0, s0, 1
    		j       printString.loop

printString.loopEnd:	lw      ra, 0(sp)
			lw 	s0, 0(sp)
    			addi    sp, sp, 8
printString.end:	ret

# printChar (ecall 111): a0 = ASCII character, a1 = x, a2 = y,
# a3 = colors 0xBBFF (BB = background, FF = foreground),
# a4 = frame (0 or 1)
# t0 = i, t1 = j, t2 = character address, t3 = half of the
# character, t4 = screen address, t5/t6 = background/foreground.
# Uses s9, since no temporary registers are left.
printChar:	li 	t4, 0xFF
		slli 	t4, t4, 8
		and    	t5, a3, t4
    		srli	t5, t5, 8
		andi   	t6, a3, 0xFF

		li 	tp, ' '
		blt 	a0, tp, printChar.notPrintable
		li 	tp, '~'
		bgt	a0, tp, printChar.notPrintable
    		j       printChar.printable

printChar.notPrintable: li      a0, 32

printChar.printable:	li	tp, NUMCOLUMNS
			HAS_M(s8,printChar.mul1)
			MULTIPLY(t4,tp,a2)
			j printChar.mul1d
printChar.mul1:		mul     t4, tp, a2
printChar.mul1d:	add     t4, t4, a1
			addi    t4, t4, 7
			li      tp, VGAADDRESSINI0
			beq 	a4, zero, printChar.frameChosen
			li      tp, VGAADDRESSINI1
printChar.frameChosen:	add     t4, t4, tp
			addi    t2, a0, -32
			slli    t2, t2, 3
			la      t3, FontTable
			add     t2, t2, t3
			lw      t3, 0(t2)
			li 	t0, 4

printChar.forChar1I:	beq     t0, zero, printChar.endForChar1I
    			addi    t1, zero, 8

printChar.forChar1J:	beq     t1, zero, printChar.endForChar1J
        		andi    s9, t3, 0x001
        		srli    t3, t3, 1
        		beq     s9, zero, printChar.printCharPixelbg1
        		sb      t6, 0(t4)
        		j       printChar.endCharPixel1
printChar.printCharPixelbg1:	sb      t5, 0(t4)
printChar.endCharPixel1: addi    t1, t1, -1
    			addi    t4, t4, -1
    			j       printChar.forChar1J

printChar.endForChar1J: addi    t0, t0, -1
    			addi    t4, t4, 328
    			j       printChar.forChar1I

printChar.endForChar1I:	lw      t3, 4(t2)
			li 	t0, 4
printChar.forChar2I:    beq     t0, zero, printChar.endForChar2I
    			addi    t1, zero, 8

printChar.forChar2J:	beq	t1, zero, printChar.endForChar2J
        		andi    s9, t3, 0x001
        		srli    t3, t3, 1
        		beq     s9, zero, printChar.printCharPixelbg2
        		sb      t6, 0(t4)
        		j       printChar.endCharPixel2

printChar.printCharPixelbg2:	sb      t5, 0(t4)

printChar.endCharPixel2:	addi    t1, t1, -1
    				addi    t4, t4, -1
    				j       printChar.forChar2J

printChar.endForChar2J:	addi	t0, t0, -1
    			addi    t4, t4, 328
    			j       printChar.forChar2I

printChar.endForChar2I:	ret

# readChar (ecall 112): -> a0 = ASCII code of the key
readChar: 		nop

readCharKDMMIO:		li 	t0, KDMMIO_Ctrl

readCharKDMMIO.loop:  	lw     	a0, 0(t0)
			andi 	a0, a0, 0x0001
			beqz    a0, readCharKDMMIO.loop
   			lw 	a0, 4(t0)
			j readChar.end

# DE1-SoC PS/2 keyboard (keyboard buffer 0). Changes a0, t0-t3 and s0.
# s0 must already hold the address of ScanCodeTable.
readCharDE1:  	li      t0, KeyboardBuffer0
    		lw     	t1, 0(t0)

readChar.loop:  	lw     	t2, 0(t0)
		bne     t2, t1, readChar.bufferChanged

readChar.updateBuffer:  mv t1, t2
    		j       readChar.loop

readChar.bufferChanged:	li t5, 0xFF
	slli 	t5, t5, 8
	and    	t3, t2, t5
	li 	tp, 0x0000F000
	beq     t3, tp, readChar.keyReleased
	li	tp, 0x000000FF
	and	t3, t2, tp
	li	tp, 0x00000012
    	bne 	t3, tp, readChar.updateBuffer
	la      s0, ScanCodeShiftTable
    	j       readChar.updateBuffer

readChar.keyReleased:		andi t3, t2, 0x00FF
	li	tp, 0x00000080
  	bgt	t3, tp, readChar.updateBuffer
  	li	tp, 0x00000012
	bne 	t3, tp, readChar.notShift
	la 	s0, ScanCodeTable
	j 	readChar.updateBuffer

readChar.notShift:	   	add     t3, s0, t3
    	lb      a0, 0(t3)
    	beq     a0, zero, readChar.updateBuffer

readChar.end: 	ret

# readString (ecall 108): a0 = buffer address, a1 = maximum length
# -> a2 = address of the last character, a3 = characters typed.
# Changes a2, a3, s2 and s0.
readString: 	addi 	sp, sp, -8
		sw 	s0, 4(sp)
		sw 	ra, 0(sp)
		li 	a3, 0
		mv 	s2, a0
    		la      s0, ScanCodeTable

readString.loop: beq 	a1, a3, readString.end

		addi 	sp, sp, -8
		sw 	ra, 0(sp)
		sw 	a0, 4(sp)
		jal 	readChar
		mv 	t6, a0
		lw 	ra, 0(sp)
		lw 	a0, 4(sp)
		addi 	sp, sp, 8

		li 	tp, 0x08
		bne	t6, tp, readString.notBackspace
		beq	zero, a3, readString.loop
		addi	a3, a3, -1
		addi 	a0, a0, -1
		sb 	zero, 0(a0)
		j readString.loop

readString.notBackspace:	li	tp, 0x0A
		beq 	t6, tp, readString.end
		sb 	t6, 0(a0)
		addi 	a3, a3, 1
		addi 	a0, a0, 1
		j readString.loop

readString.end: 	sb 	zero, 0(a0)
		addi 	a2, a0, -1
		mv	a0, s2
		lw 	ra, 0(sp)
		lw	s0, 4(sp)
		addi 	sp, sp, 8
		ret

# readInt (ecall 105): -> a0 = number typed
readInt: 	addi 	sp,sp,-4
	sw 	ra, 0(sp)
	la 	a0, TempBuffer
	li 	a1, 10
	jal 	readString
	mv 	t0, a2
	li 	t2, 10
	li 	t3, 1
	mv 	a0, zero

readInt.loop: 	beq	a3,zero, readInt.end
	lb 	t1, (t0)
	li	tp, 0x0000002D
	beq 	t1, tp, readInt.negative
	li	tp, 0x0000002B
	beq 	t1, tp, readInt.positive
	li	tp, 0x00000030
	blt 	t1, tp, readInt.notDigit
	li	tp, 0x00000039
	bgt 	t1, tp, readInt.notDigit
	addi 	t1, t1, -48
	HAS_M(s8,readInt.mul1)
	MULTIPLY(t1,t1,t3)
	j readInt.mul1d
readInt.mul1: 	mul 	t1, t1, t3
readInt.mul1d:	add 	a0, a0, t1
	HAS_M(s8,readInt.mul2)
	MULTIPLY(t3,t3,t2)
	j readInt.mul2d
readInt.mul2: 	mul 	t3, t3, t2
readInt.mul2d:	addi 	t0, t0, -1
	addi	a3, a3, -1
	j 	readInt.loop

readInt.notDigit:
		j readInt.end

readInt.negative:	sub a0,zero,a0

readInt.positive:

readInt.end:	lw 	ra, 0(sp)
		addi 	sp, sp, 4
		ret

# midiOut (ecall 131): plays a note and returns immediately.
# a0 = pitch (0-127), a1 = duration in ms, a2 = instrument (0-15),
# a3 = volume (0-127).
# Note word sent to the synthesizer: melody (1 bit), instrument (4),
# volume (7), pitch (7), duration (13).
midiOut:
	DE1(s8,midiOutDE1)

	li a7,31
	ecall
	j midiOut.end

midiOutDE1:	li      t0, NoteData
    		add     t1, zero, zero

   	 	andi    t2, a2, 0x0000000F
    		slli    t2, t2, 27
    		or      t1, t1, t2

    		andi    t2, a3, 0x0000007F
    		slli    t2, t2, 20
    		or      t1, t1, t2

    		andi    t2, a0, 0x0000007F
    		slli    t2, t2, 13
    		or      t1, t1, t2

		li 	t4, 0x1FF
		slli 	t4, t4, 4
		addi 	t4, t4, 0x00F
    		and    	t2, a1, t4
    		or      t1, t1, t2

    		j       midiOut.send

midiOut.send:	sw	t1, 0(t0)

	    		li      t2, NoteClock
Check_AUD_DACLRCK:     	lw      t3, 0(t2)
    			beq     t3, zero, Check_AUD_DACLRCK

midiOut.end:    		ret

# midiOutSync (ecall 133): like midiOut, but returns when the
# note ends.
midiOutSync:
	DE1(s8,midiOutSyncDE1)

	li a7,33
	ecall
	j midiOutSync.end

midiOutSyncDE1:	li      t0, NoteData
    		add     t1, zero, zero

    		lui    	t1, 0x08000
		slli	t1,t1,4

    		andi    t2, a2, 0x00F
    		slli    t2, t2, 27
    		or      t1, t1, t2

    		andi    t2, a3, 0x07F
    		slli    t2, t2, 20
    		or      t1, t1, t2

    		andi    t2, a0, 0x07F
    		slli    t2, t2, 13
    		or      t1, t1, t2

		li 	t4, 0x1FF
		slli 	t4, t4, 4
		addi 	t4, t4, 0x00F
    		and    	t2, a1, t4
    		or      t1, t1, t2

    		j       midiOutSync.send

midiOutSync.send:	sw	t1, 0(t0)

    		li      t2, NoteClock
    		li      t4, NoteMelody

Check_AUD_DACLRCKSync:	lw      t3, 0(t2)
    			beq     t3, zero, Check_AUD_DACLRCKSync

Melody:     	lw      t5, 0(t4)
    		bne     t5, zero, Melody

midiOutSync.end:	ret

# printFloat (ecall 102): prints fa0 at (a1, a2) with colors a3.
# Changes s0 and s1.
printFloat:	addi 	sp, sp, -4
		sw 	ra, 0(sp)
		la 	s0, TempBuffer

		li 	t0, '+'
		fmv.x.s s1, fa0
		srli	s1, s1, 31
		beq 	s1, zero, printFloat.positive
		li 	t0, '-'
printFloat.positive: sb 	t0, 0(s0)
		addi 	s0, s0, 1

		 fmv.x.s t0, fa0
		 lui	t1, 0x7F800
		 and 	t0, t0, t1
		 slli 	t0, t0, 1
		 srli 	t0, t0, 24

		fmv.x.s t1, fa0
		li 	t2, 0x007FFFFF
		and 	t1, t1, t2

		beq 	t0, zero, printFloat.exp0
		li	tp, 0x000000FF
		beq 	t0, tp, printFloat.exp255

		fabs.s 		ft0, fa0
		li		tp, 1
		fcvt.s.w 	ft1, tp
		li		tp, 10
		fcvt.s.w 	ft6, tp
		li		tp, 2
		fcvt.s.w 	ft8, tp
		fdiv.s		ft7, ft1, ft8

		flt.s 	t4, ft0, ft1
		bnez	t4, printFloat.lessThan1
		fmv.s 	ft2, ft6
		j 	printFloat.cont2
printFloat.lessThan1: fdiv.s ft2,ft1,ft6

printFloat.cont1: 	fmv.s 	ft4, ft0
		 	fmv.s 	ft3, ft1
printFloat.loop1: 	fdiv.s 	ft4, ft4, ft2
		 	fle.s 	t3, ft4, ft1
		 	beq 	t3,zero, printFloat.loop1End
		 	fadd.s 	ft3, ft3, ft1
		 	j 	printFloat.loop1

printFloat.loop1End: 	fdiv.s 	ft4, ft4, ft2
		 	j 	printFloat.intPart

printFloat.cont2:	fmv.s 	 ft4, ft0
		 	fcvt.s.w ft3, zero
printFloat.loop2:  	flt.s 	 t3, ft4, ft6
			fdiv.s 	 ft4, ft4, ft2
			bne 	 t3, zero, printFloat.intPart
		 	fadd.s 	 ft3, ft3, ft1
		 	j 	 printFloat.loop2

printFloat.intPart:		fmul.s 		ft4, ft4, ft2
			fsub.s		ft4, ft4, ft7
		  	fcvt.w.s	t0, ft4
			fadd.s		ft4, ft4, ft7
			bnez		t0, printFloat.skipOne
			li 		t0, 1
printFloat.skipOne:		addi 		t0, t0, 48
			sb 		t0, 0(s0)
		  	addi 		s0, s0, 1

		  	li 	t0, '.'
		  	sb 	t0, 0(s0)
		  	addi 	s0, s0, 1

		  	li 		t1, 8
printFloat.fracLoop:  	beq 		t1, zero, printFloat.fracEnd
			fsub.s		ft4, ft4, ft7
			fcvt.w.s 	t5, ft4
			fadd.s		ft4, ft4, ft7
			fcvt.s.w	ft5, t5
		  	fsub.s 		ft5, ft4, ft5
		  	fmul.s 		ft5, ft5, ft6
			fsub.s		ft5, ft5, ft7
			fcvt.w.s	t0, ft5
		  	addi 		t0, t0, 48

			li 		tp, 48
			blt		t0, tp, printFloat.skip1
			li		tp, 57
			ble		t0, tp, printFloat.skip2
printFloat.skip1:		li		t0, 48

printFloat.skip2:	  	sb 		t0, 0(s0)
		  	addi 		s0, s0, 1
		  	addi 		t1, t1, -1
			fadd.s		ft5, ft5, ft7
		  	fmv.s 		ft4, ft5
		  	j 		printFloat.fracLoop

printFloat.fracEnd: 	li 	t0,'E'
			sb 	t0, 0(s0)
			addi 	s0, s0, 1

		  	li 	t0, '+'
		  	beqz 	t4, printFloat.expPositive
		  	li 	t0, '-'
printFloat.expPositive: 	sb 	t0, 0(s0)
		  	addi 	s0, s0, 1

			li 	t1, 10
			fcvt.w.s  tp, ft3
			div 	t0, tp, t1
			rem	t2, tp, t1
			addi 	t0, t0, 48
			sb 	t0, 0(s0)
			addi 	t2, t2, 48
			sb 	t2, 1(s0)
			sb 	zero, 2(s0)
			la 	a0, TempBuffer
	  		j 	printFloat.end

printFloat.exp0: 	beq 	t1, zero, printFloat.zero

printFloat.denormal: 	la 	a0, NumDenormP
			beq 	s1, zero, printFloat.end
		 	la 	a0, NumDenormN
			j 	printFloat.end

printFloat.zero:		la 	a0, NumZero
			j 	printFloat.end

printFloat.exp255: 	beq 	t1, zero, printFloat.infinity

printFloat.nan:	la 	a0, NumNaN
			j 	printFloat.end

printFloat.infinity:	la 	a0, NumInfP
			beq 	s1, zero, printFloat.end
			la 	a0, NumInfN

printFloat.end:		jal 	printString
			lw 	ra, 0(sp)
			addi 	sp, sp, 4
			ret

# printDouble (ecall 103): prints fa0 at (a1, a2) with colors a3.
# Changes s0 and s1.
printDouble:

printDouble.end:

			ret

# readDouble (ecall 107): -> fa0 = number typed
readDouble:

readDouble.end:

			ret

# readFloat (ecall 106): -> fa0 = number typed
readFloat: addi sp, sp, -4
	sw 	ra, 0(sp)
	la 	a0, TempBuffer
	li 	a1, 32
	jal	readString
	mv 	s0, a2
	mv 	s1, a3
	la	s7, TempBuffer

readFloat.readFirst:	mv 	t0, s7
	lb 	t1, 0(t0)
	li	tp, 'e'
	beq 	t1, tp, readFloat.insertNewline
	li 	tp, 'E'
	beq 	t1, tp, readFloat.insertNewline
	li	tp, '.'
	beq 	t1, tp, readFloat.insertNewline
	li	tp, '+'
	beq 	t1, tp, readFloat.skipFirst
	li	tp, '-'
	beq 	t1, tp, readFloat.skipFirst
	j readFloat.readLast

readFloat.skipFirst: addi s7,s7,1
		  j readFloat.readFirst

readFloat.insertNewline: mv t0, s0
		   addi s0, s0, 1
	   	   addi s1, s1, 1
	   	   sb 	zero, 1(s0)
	   	   mv t5, s7
readFloat.insertNewlineLoop:	   beq 	t0, t5, readFloat.insertNewlineEnd
		   lb 	t1, 0(t0)
		   sb 	t1, 1(t0)
		   addi t0, t0, -1
		   j readFloat.insertNewlineLoop
readFloat.insertNewlineEnd: li t1, '0'
		   sb t1, 0(t0)

readFloat.readLast: lb  	t1, 0(s0)
		li	tp, 'e'
		beq 	t1, tp, readFloat.insertZeroPoint
		li 	tp, 'E'
		beq 	t1, tp, readFloat.insertZeroPoint
		li	tp, '.'
		beq 	t1, tp, readFloat.insertZeroPoint
		j 	readFloat.start

readFloat.insertZeroPoint: addi	s0, s0, 1
	   	   addi	s1, s1, 1
		   li 	t1,'0'
		   sb 	t1,0(s0)
		   sb 	zero,1(s0)

readFloat.start:  fcvt.s.w 	fa0, zero
		li 	t0, 10
		fcvt.s.w 	ft6, t0
		li 	t0, 1
		fcvt.s.w 	ft1, t0

readFloat.findE:	addi 	s3, s0, 1
			mv 	t0, s7
readFloat.findELoop: 	beq 	t0, s0, readFloat.noE
			lb 	t1, 0(t0)
			li	tp, 'e'
			beq 	t1, tp, readFloat.foundE
			li 	tp, 'E'
			beq	t1, tp, readFloat.foundE
			addi 	t0, t0, 1
			j 	readFloat.findELoop
readFloat.foundE: 		mv 	s3, t0
readFloat.noE:

readFloat.findPoint:	mv 	s2, s3
			mv 	t0, s7
readFloat.findPointLoop: 	beq 	t0, s0, readFloat.noPoint
			lb 	t1, 0(t0)
			li	tp, '.'
			beq 	t1, tp, readFloat.foundPoint
			addi 	t0, t0, 1
			j 	readFloat.findPointLoop
readFloat.foundPoint: 	mv 	s2, t0
readFloat.noPoint:

readFloat.intPart:		fcvt.s.w 	ft2, zero
			addi 	t0, s2, -1
			fmv.s 	ft3, ft1
			mv 	t5, s7
readFloat.intLoop: 	blt 	t0, t5, readFloat.intEnd
			lb 	t1, 0(t0)
			li	tp, '0'
			blt 	t1, tp, readFloat.error
			li	tp, '9'
			bgt 	t1, tp, readFloat.error
			addi 	t1, t1, -48
			fcvt.s.w  ft2, t1

			fmul.s 	ft2,ft2,ft3
			fadd.s 	fa0,fa0,ft2
			fmul.s 	ft3,ft3,ft6

			addi 	t0,t0,-1
			j 	readFloat.intLoop
readFloat.intEnd:

readFloat.fracPart:		fcvt.s.w 	ft2, zero
			addi 	t0, s2, 1
			fdiv.s 	ft3, ft1, ft6

readFloat.fracLoop: 	bge 	t0, s3, readFloat.fracEnd
			lb 	t1, 0(t0)
			li	tp, '0'
			blt 	t1, tp, readFloat.error
			li	tp, '9'
			bgt 	t1, tp, readFloat.error
			addi 	t1, t1, -48
			fcvt.s.w 	ft2, t1

			fmul.s 	ft2, ft2, ft3
			fadd.s 	fa0, fa0, ft2
			fdiv.s 	ft3, ft3, ft6

			addi 	t0, t0, 1
			j 	readFloat.fracLoop
readFloat.fracEnd:

readFloat.power:		fcvt.s.w 	ft2, zero
			addi 	t0, s3, 1
			li 	s4, 0
			lb 	t1, 0(t0)
			li	tp, '-'
			beq	t1, tp, readFloat.powerNegative
			li	tp, '+'
			beq 	t1, tp, readFloat.powerPositive
			j 	readFloat.powerSignDone
readFloat.powerNegative:	li 	s4, 1
readFloat.powerPositive:	addi 	t0, t0, 1
readFloat.powerSignDone:	mv 	s5, t0

			fmv.s 	ft3, ft1

readFloat.exponent:		li 	t2, 0
			mv 	t0, s0
			li 	t3, 10
			li 	t4, 1

readFloat.expLoop:	blt 	t0, s5, readFloat.expEnd
			lb 	t1, 0(t0)
			addi 	t1, t1, -48
			mul 	t1, t1, t4
			add 	t2, t2, t1
			mul 	t4, t4, t3
			addi 	t0, t0, -1
			j readFloat.expLoop
readFloat.expEnd:

			fmv.s 	ft2, ft1
			fmv.s 	ft3, ft6
			li	tp, 0x00000000
			beq 	s4, tp, readFloat.expSignPositive
			fdiv.s 	ft3, ft1, ft6
readFloat.expSignPositive:	li 	t0, 0
readFloat.expSign: 	beq 	t0, t2, readFloat.expSignEnd
			fmul.s 	ft2, ft2, ft3
			addi 	t0, t0, 1
			j 	readFloat.expSign
readFloat.expSignEnd:

		fmul.s 	fa0, fa0, ft2

		la 	t0, TempBuffer
		lb 	t1, 0(t0)
		li	tp, '-'
		bne 	t1, tp, readFloat.end
		fneg.s 	fa0, fa0

readFloat.error:
readFloat.end: 	lw 	ra, 0(sp)
		addi 	sp, sp, 4
		ret

# Time (ecall 130): -> a0 = time in ms, low word; a1 = high word
Time:  	DE1(s8,Time.DE1)
	li 	a7, 30
	ecall
	ret

Time.DE1:	csrr a0, time
		csrr a1, timeh
		ret

# Sleep (ecall 132): a0 = time in ms
Sleep:  DE1(s8,Sleep.DE1)
	li 	a7, 32
	ecall
	ret

Sleep.DE1:	csrr 	t0, time
		add 	t1, t0, a0
Sleep.Loop:	csrr	t0, time
		bltu	t0, t1, Sleep.Loop
		ret

# Random (ecall 141): -> a0 = random number
Random:	 DE1(s8,Random.DE1)
	li 	a7,41
	ecall
	ret

Random.DE1: 	li 	t0, LFSR
		lw 	a0, 0(t0)
		ret

# Random2 (ecall 142): a1 = maximum -> a0 = random number
Random2:	DE1(s8,Random2.DE1)
		li 	a7,42
		ecall
		ret

Random2.DE1: 	li 	t0, LFSR
		lw 	a0, 0(t0)
		jal 	__umodsi3

		ret

# clearScreen (ecall 148): a0 = color, a1 = frame
clearScreen:	beq 	a1, zero, clearScreen.frame0
	li      t1, VGAADDRESSINI1
   	li      t2, VGAADDRESSEND1
   	j 	clearScreen.skip
clearScreen.frame0: 	li      t1, VGAADDRESSINI0
   	    	li      t2, VGAADDRESSEND0
clearScreen.skip:	andi    a0, a0, 0x00FF

 		mv 	t0, a0
 		slli 	a0, a0, 8
 		or 	t0, t0, a0
 		slli 	a0, a0, 8
 		or 	t0, t0, a0
 		slli 	a0, a0, 8
 		or 	t0, t0, a0

clearScreen.loop:	beq     t1, t2, clearScreen.end
		sw      t0, 0(t1)
    		addi    t1, t1, 4
    		j       clearScreen.loop
clearScreen.end:	ret

# Draw line (ecall 147): from (a0, a1) to (a2, a3), color a4,
# frame a5 (0 or 1). Bresenham's algorithm.
BRESENHAM: 	li	a6, VGAADDRESSINI0
	   	beq	a5, zero, BRESENHAM.skip
	   	li 	a6, VGAADDRESSINI1

BRESENHAM.skip: 	li 	a7, 320
	  	sub 	t0, a3, a1
	  	bge 	t0, zero, BRESENHAM.skipA
	  	sub 	t0, zero, t0
BRESENHAM.skipA:	sub 	t1, a2, a0
	   	bge  	t1, zero, BRESENHAM.skipB
	   	sub  	t1, zero, t1
BRESENHAM.skipB: 	bge  	t0, t1, BRESENHAM.skipC
	   	ble  	a0, a2, BRESENHAM.skipC1
	   	mv 	a5, a0
	   	mv 	a0, a2
	   	mv 	a2, a5
	   	mv	a5, a1
	   	mv 	a1, a3
	   	mv 	a3, a5
BRESENHAM.skipC1:	j BRESENHAM.plotLow

BRESENHAM.skipC: 	ble  	a1, a3, BRESENHAM.skipC2
	   	mv 	a5, a0
	   	mv 	a0, a2
	   	mv 	a2, a5
	   	mv 	a5, a1
	   	mv 	a1, a3
	   	mv 	a3, a5
BRESENHAM.skipC2:	j BRESENHAM.plotHigh

BRESENHAM.plotLow:	sub 	t0, a2, a0
	 	sub 	t1, a3, a1
	 	li  	t2, 1
	 	bge 	t1, zero, BRESENHAM.skip1
	 	li  	t2, -1
	 	sub 	t1, zero, t1
BRESENHAM.skip1:	slli 	t3, t1, 1
		sub 	t3, t3, t0
		mv 	t4, a1
		mv 	t5, a0

BRESENHAM.loopX1:	HAS_M(s8,BRESENHAM.mul1)
		MULTIPLY(t6, t4, a7)
		j BRESENHAM.mul1d
BRESENHAM.mul1:	mul 	t6, t4, a7
BRESENHAM.mul1d:add 	t6, t6, t5
		add 	t6, t6, a6
		sb 	a4, 0(t6)

		ble 	t3, zero, BRESENHAM.skip2
		add 	t4, t4, t2
		slli 	t6, t0, 1
		sub 	t3, t3, t6
BRESENHAM.skip2:	slli 	t6, t1, 1
		add 	t3, t3, t6
		addi	t5, t5, 1
		bne 	t5, a2, BRESENHAM.loopX1
		ret

BRESENHAM.plotHigh: 	sub 	t0, a2, a0
	 	sub 	t1, a3, a1
	 	li 	t2, 1
	 	bge 	t0, zero, BRESENHAM.skip3
	 	li 	t2, -1
	 	sub 	t0, zero, t0
BRESENHAM.skip3:	slli 	t3, t0, 1
		sub 	t3, t3, t1
		mv 	t4, a0
		mv 	t5, a1

BRESENHAM.loopX2:	HAS_M(s8,BRESENHAM.mul2)
		MULTIPLY(t6, t5, a7)
		j BRESENHAM.mul2d
BRESENHAM.mul2:	mul 	t6, t5, a7
BRESENHAM.mul2d:add 	t6, t6, t4
		add 	t6, t6, a6
		sb 	a4, 0(t6)

		ble 	t3, zero, BRESENHAM.skip4
		add 	t4, t4, t2
		slli 	t6, t1, 1
		sub 	t3, t3, t6
BRESENHAM.skip4: 	slli 	t6, t0, 1
		add 	t3, t3, t6
		addi 	t5, t5, 1
		bne 	t5, a3, BRESENHAM.loopX2
		ret

# printIntUnsigned (ecall 136): a0 = number, a1 = x, a2 = y,
# a3 = colors, a4 = frame
printIntUnsigned:	addi 	sp, sp, -4
		sw 	ra, 0(sp)
		la 	t0, TempBuffer

		li 	t2, 10
		li 	t1, 0

printIntUnsigned.loop1:	HAS_M(s8,printIntUnsigned.skip1)
			DIVU10(t4,a0)
			REMU10(t3,a0)
			j	printIntUnsigned.skip1d
printIntUnsigned.skip1:	divu 	t4, a0, t2
			remu 	t3, a0, t2
printIntUnsigned.skip1d:addi 	sp, sp, -4
		sw 	t3, 0(sp)
		mv 	a0, t4
		addi 	t1, t1, 1
		bne 	a0, zero, printIntUnsigned.loop1

printIntUnsigned.loop2:	lw 	t2, 0(sp)
		addi 	sp, sp, 4
		addi 	t2, t2, 48
		sb 	t2, 0(t0)
		addi 	t0, t0, 1
		addi 	t1, t1, -1
		bne 	t1, zero, printIntUnsigned.loop2
		sb 	zero, 0(t0)

		la 	a0, TempBuffer
		jal 	printString

		lw 	ra, 0(sp)
		addi 	sp, sp, 4
printIntUnsigned.end:	ret

# Multiply, divide and remainder for RV32I (gcc names)

# Signed a0 * a1 -> a0
# https://github.com/gcc-mirror/gcc/tree/master/libgcc/config/epiphany
__mulsi3:	addi 	sp,sp,-12
		sw 	a1,0(sp)
		sw 	a4,4(sp)
		sw	a5,8(sp)

	 	mv      a5,a0
        	li      a0,0
mulsi3.L4: 	beqz    a5,mulsi3.L1
        	andi    a4,a5,1
        	beqz    a4,mulsi3.L3
        	add     a0,a0,a1
mulsi3.L3: 	srli    a5,a5,1
        	slli    a1,a1,1
        	j       mulsi3.L4

mulsi3.L1: 	lw 	a1,0(sp)
		lw	a4,4(sp)
		lw	a5,8(sp)
		addi 	sp,sp,12
		ret

# Unsigned a0 / a1 -> a0
# https://stackoverflow.com/questions/34457575/integer-division-algorithm-analysis
__udivsi3:	addi 	sp,sp,-16
		sw 	a1,0(sp)
		sw	a3,4(sp)
		sw 	a4,8(sp)
		sw	a5,12(sp)

 		mv      a4,a0
        	srli    a3,a0,1
        	li      a5,1
udivsi3.L3:    	bltu    a3,a1,udivsi3.L6
        	slli    a5,a5,1
        	slli    a1,a1,1
        	j       udivsi3.L3
udivsi3.L6:    	li      a0,0
udivsi3.L2:   	beqz    a5,udivsi3.L1
        	bltu    a4,a1,udivsi3.L5
        	sub     a4,a4,a1
        	add     a0,a0,a5
udivsi3.L5:    	srli    a5,a5,1
        	srli    a1,a1,1
        	j       udivsi3.L2

udivsi3.L1: 	lw 	a1,0(sp)
		lw	a3,4(sp)
		lw	a4,8(sp)
		lw	a5,12(sp)
		addi 	sp,sp,16
    		ret

# Unsigned a0 % a1 -> a0
__umodsi3:	addi	sp, sp, -12
		sw 	t0, 0(sp)
		sw 	t1, 4(sp)
		sw 	ra, 8(sp)
	 	mv 	t0, a0
		mv 	t1, a1
		jal 	__udivsi3
		mv 	a1, t1
		jal 	__mulsi3
		sub 	a0, t0, a0
		lw 	t0, 0(sp)
		lw 	t1, 4(sp)
		lw 	ra, 8(sp)
		addi 	sp, sp, 12
		ret

# Signed a0 / a1 -> a0
__divsi3:	addi	sp, sp, -16
		sw 	t0, 0(sp)
		sw 	t1, 4(sp)
		sw 	t2, 8(sp)
		sw 	ra, 12(sp)
		srai	t0,a0,31
		srai 	t1,a1,31
		xor	t2,t0,t1
		beqz 	t0,divsi3.skip1
		neg	a0,a0
divsi3.skip1:	beqz 	t1,divsi3.pula2
		neg	a1,a1
divsi3.pula2:	jal 	__udivsi3
		beqz	t2, divsi3.skip3
		neg	a0,a0
divsi3.skip3:	lw 	t0, 0(sp)
		lw 	t1, 4(sp)
		lw 	t2, 8(sp)
		lw 	ra, 12(sp)
		addi 	sp, sp, 16
		ret

# Signed a0 % a1 -> a0
__modsi3:	addi	sp, sp, -12
		sw 	t0, 0(sp)
		sw 	t1, 4(sp)
		sw 	ra, 8(sp)
		srai	t0,a0,31
		srai 	t1,a1,31
		beqz 	t0,modsi3.skip1
		neg	a0,a0
modsi3.skip1:	beqz 	t1,modsi3.skip2
		neg	a1,a1
modsi3.skip2:	jal 	__umodsi3
		beqz	t0, modsi3.skip3
		neg	a0,a0
modsi3.skip3:	lw 	t0, 0(sp)
		lw 	t1, 4(sp)
		lw 	ra, 8(sp)
		addi 	sp, sp, 12
		ret
