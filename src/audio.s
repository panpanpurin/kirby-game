# Music and sound effects (ecall 31 does not block)
# track: .word loop, instrument, volume / pitch, ms ... / -1 (pitch 0 = rest)

.eqv TRACK_HEADER	12		# loop, instrument, volume
.eqv NOTE_SIZE		8		# pitch, duration
.eqv TRACK_END		-1
.eqv AUDIO_LATE_MS	100

# player: track, next note, time it is due
.eqv PLAYER_TRACK	0
.eqv PLAYER_NOTE	4
.eqv PLAYER_DUE		8

.data
music_player:	.word 0, 0, 0
sfx_player:	.word 0, 0, 0
music_state:	.word -1

# music per state (0 = keep current)
state_music:
	.word music_title		# STATE_TITLE
	.word 0				# STATE_PLAYING (uses level_music)
	.word 0				# STATE_PAUSED
	.word music_level_clear		# STATE_LEVEL_CLEAR
	.word music_game_over		# STATE_GAME_OVER
	.word music_victory		# STATE_VICTORY

.text

# WarmUpAudio: the first ecall 31 takes ~1 s in FPGRARS, so do it at startup
WarmUpAudio:
	li	a0, 60
	li	a1, 1
	li	a2, 0
	li	a3, 0
	li	a7, 31
	ecall
	ret

# PlaySfx: a0 = sound (only changes t0)
PlaySfx:
	la	t0, sfx_player
	sw	a0, PLAYER_TRACK(t0)
	addi	a0, a0, TRACK_HEADER
	sw	a0, PLAYER_NOTE(t0)
	sw	zero, PLAYER_DUE(t0)	# due right away
	ret

# StartMusic: a0 = track
StartMusic:
	la	t0, music_player
	sw	a0, PLAYER_TRACK(t0)
	addi	a0, a0, TRACK_HEADER
	sw	a0, PLAYER_NOTE(t0)
	sw	zero, PLAYER_DUE(t0)
	ret

# UpdateAudio: a0 = time in ms
UpdateAudio:
	addi	sp, sp, -8
	sw	ra, 0(sp)
	sw	s3, 4(sp)
	mv	s3, a0			# s3 = now

	# state changed?
	la	t0, game_state
	lw	t1, 0(t0)		# t1 = state
	la	t0, music_state
	lw	t2, 0(t0)		# t2 = last state
	beq	t1, t2, UpdateAudioPlay
	sw	t1, 0(t0)
	li	t3, STATE_PAUSED
	beq	t1, t3, UpdateAudioPlay	# paused
	li	t3, STATE_PLAYING
	bne	t1, t3, UpdateAudioPick
	beq	t2, t3, UpdateAudioPlay
	li	t3, STATE_PAUSED
	beq	t2, t3, UpdateAudioPlay	# resume
	la	t0, level_music
	lw	a0, 0(t0)
	j	UpdateAudioStart
UpdateAudioPick:
	la	t0, state_music
	slli	t2, t1, 2
	add	t0, t0, t2
	lw	a0, 0(t0)
UpdateAudioStart:
	call	StartMusic

UpdateAudioPlay:
	la	t0, game_state
	lw	t1, 0(t0)
	li	t2, STATE_PAUSED
	beq	t1, t2, UpdateAudioEnd
	la	a0, music_player
	mv	a1, s3
	call	StepPlayer
	la	a0, sfx_player
	mv	a1, s3
	call	StepPlayer
UpdateAudioEnd:
	lw	ra, 0(sp)
	lw	s3, 4(sp)
	addi	sp, sp, 8
	ret

# StepPlayer: a0 = player, a1 = time
StepPlayer:
	addi	sp, sp, -16
	sw	s3, 0(sp)
	sw	s4, 4(sp)
	sw	s5, 8(sp)
	sw	s6, 12(sp)
	mv	s3, a0			# s3 = player
	mv	s4, a1			# s4 = now

	lw	s5, PLAYER_TRACK(s3)	# s5 = track
	beqz	s5, StepPlayerEnd	# nothing playing
	lw	t0, PLAYER_DUE(s3)
	blt	s4, t0, StepPlayerEnd	# not yet

	lw	s6, PLAYER_NOTE(s3)	# s6 = note to play
	lw	t1, 0(s6)		# pitch
	li	t2, TRACK_END
	bne	t1, t2, StepPlayerNote
	lw	t3, 0(s5)		# loop?
	beqz	t3, StepPlayerStop
	addi	s6, s5, TRACK_HEADER
	lw	t1, 0(s6)

StepPlayerNote:
	# time the next note from the last one so it does not drift
	sub	t2, s4, t0
	li	t3, AUDIO_LATE_MS
	blt	t2, t3, StepPlayerDue
	mv	t0, s4
StepPlayerDue:
	lw	a1, 4(s6)		# duration
	add	t0, t0, a1
	sw	t0, PLAYER_DUE(s3)
	addi	t2, s6, NOTE_SIZE
	sw	t2, PLAYER_NOTE(s3)
	beqz	t1, StepPlayerEnd	# rest

	mv	a0, t1			# pitch
	lw	a2, 4(s5)		# instrument
	lw	a3, 8(s5)		# volume
	li	a7, 31			# MIDI out
	ecall
	j	StepPlayerEnd

StepPlayerStop:
	sw	zero, PLAYER_TRACK(s3)

StepPlayerEnd:
	lw	s3, 0(sp)
	lw	s4, 4(sp)
	lw	s5, 8(sp)
	lw	s6, 12(sp)
	addi	sp, sp, 16
	ret

# Tracks
# instruments: 0 piano, 4 e-piano, 9 glockenspiel, 11 vibraphone, 12 marimba, 13 xylophone
.data

# music

# title
music_title:
	.word 1, 11, 70
	.word 67,180, 72,180, 76,180, 79,180, 76,180, 72,180, 74,360
	.word 65,180, 69,180, 72,180, 77,180, 76,180, 74,180, 72,360
	.word 67,180, 72,180, 76,180, 79,180, 81,180, 79,180, 76,180, 72,180
	.word 74,180, 76,180, 74,180, 71,180, 72,540, 0,180
	.word TRACK_END

# level 1
music_level1:
	.word 1, 0, 60
	.word 72,150, 76,150, 79,150, 76,150, 77,150, 81,150, 79,150, 0,150
	.word 76,150, 79,150, 84,150, 83,150, 81,150, 79,150, 76,150, 74,150
	.word 77,150, 76,150, 74,150, 76,150, 77,150, 79,150, 81,150, 77,150
	.word 76,150, 74,150, 72,150, 74,150, 76,300, 72,300
	.word TRACK_END

# level 2
music_level2:
	.word 1, 4, 60
	.word 69,130, 72,130, 76,130, 72,130, 74,130, 77,130, 76,130, 74,130
	.word 72,130, 76,130, 81,130, 79,130, 77,130, 76,130, 74,130, 72,130
	.word 71,130, 74,130, 77,130, 74,130, 76,130, 79,130, 77,130, 76,130
	.word 74,130, 72,130, 71,130, 72,130, 69,260, 0,260
	.word TRACK_END

# level clear
music_level_clear:
	.word 0, 9, 90
	.word 72,120, 76,120, 79,120, 84,120, 0,60, 79,120, 84,480
	.word TRACK_END

# game over
music_game_over:
	.word 0, 0, 80
	.word 72,250, 67,250, 64,250, 60,700
	.word TRACK_END

# victory
music_victory:
	.word 0, 9, 90
	.word 67,120, 72,120, 76,120, 79,240, 76,120, 79,120, 84,600
	.word 0,150, 81,150, 83,150, 84,800
	.word TRACK_END

# boss fight
music_boss:
	.word 1, 0, 70
	.word 57,110, 60,110, 64,110, 60,110, 57,110, 60,110, 65,110, 64,110
	.word 57,110, 60,110, 64,110, 69,110, 68,110, 64,110, 62,110, 59,110
	.word 56,110, 59,110, 62,110, 59,110, 56,110, 59,110, 64,110, 62,110
	.word 57,220, 64,110, 57,110, 0,330
	.word TRACK_END

# boss defeated
music_boss_clear:
	.word 0, 9, 90
	.word 67,100, 72,100, 76,100, 79,100, 84,200, 79,100, 84,600
	.word TRACK_END

# sound effects

sfx_shoot:
	.word 0, 12, 100
	.word 55,40, 50,60
	.word TRACK_END

sfx_boss_hit:
	.word 0, 0, 120
	.word 48,60, 43,60, 48,60, 36,120
	.word TRACK_END

sfx_jump:
	.word 0, 13, 100
	.word 72,40, 79,60
	.word TRACK_END

sfx_flap:
	.word 0, 13, 80
	.word 84,50
	.word TRACK_END

sfx_inhale:
	.word 0, 12, 110
	.word 48,70, 53,70, 58,70, 63,70, 68,100
	.word TRACK_END

sfx_spit:
	.word 0, 13, 110
	.word 91,40, 88,40, 96,80
	.word TRACK_END

sfx_catch:
	.word 0, 12, 100
	.word 67,40, 72,80
	.word TRACK_END

sfx_swallow:
	.word 0, 12, 110
	.word 60,60, 55,60, 48,120
	.word TRACK_END

sfx_hurt:
	.word 0, 0, 120
	.word 70,60, 64,60, 58,120
	.word TRACK_END

sfx_enemy_defeat:
	.word 0, 9, 100
	.word 84,40, 88,40, 91,40, 96,100
	.word TRACK_END

sfx_lose_life:
	.word 0, 0, 120
	.word 72,90, 67,90, 62,90, 57,90, 52,250
	.word TRACK_END

sfx_start:
	.word 0, 9, 100
	.word 79,60, 84,120
	.word TRACK_END

.text
