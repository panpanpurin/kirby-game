# Level 2 enemies: count, then type, x, y
# types: 0 walker, 1 jumper, 2 flyer (max 8)
level2_enemies:
	.word 8
	.word 0, 170, 112	# after the first pit
	.word 2, 200, 60	# over the platform
	.word 1, 280, 96	# on the step
	.word 0, 380, 112	# before the pillar
	.word 1, 520, 128	# in the valley
	.word 2, 560, 60
	.word 0, 640, 112	# under the second platform
	.word 2, 730, 40	# before the wall
