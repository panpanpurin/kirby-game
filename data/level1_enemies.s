# Level 1 enemies: count, then type, x, y
# types: 0 walker, 1 jumper, 2 flyer (max 8)
level1_enemies:
	.word 8
	.word 0, 200, 112	# first stretch of grass
	.word 1, 420, 112	# after the bump
	.word 0, 480, 112
	.word 2,  600, 50	# above the steps
	.word 0, 600, 96	# patrols the step
	.word 1, 660, 112	# in the dip after the steps
	.word 2,  860, 40	# over the tall block
	.word 0, 900, 96	# near the door
