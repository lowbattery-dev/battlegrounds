extends RefCounted
## The effect pictures, rendered by the scripts in art/fx, and where each thing is on them.
##
## sprites.png is 16 x 8 cells of shaped noise (smoke.py). blast.png (8 x 8, with its motion
## picture) and loops.png (16 x 8, tall cells) are made from real fluid simulations (unity.py).
## All are data: red is sunlight reaching the smoke, green sky light, blue heat, alpha cover. marks.png and marks_n.png are 8 x 8 cells.

const SPRITES := preload("res://fx/tex/sprites.png")
const BLAST := preload("res://fx/tex/blast.png")
const BLAST_FLOW := preload("res://fx/tex/blast_flow.png")
const LOOPS := preload("res://fx/tex/loops.png")
const MUZZLE := preload("res://fx/tex/muzzle.png")
const MARKS := preload("res://fx/tex/marks.png")
const MARK_NORMALS := preload("res://fx/tex/marks_n.png")

# Moving pictures: first cell of a row of 16.
const PUFF_A := 0
const PUFF_B := 16
const WISP := 32
const BURST := 48
const COLUMN := 64
const BILLOW := 80
const GRIT_BURST := 96
# Still cells.
const GLOW := 112
const STREAK := 113
const FLASH := 114  # 4 of them
const CRUMB := 118  # 6
const SPECKS := 124  # 4

# Bullet marks: first of 4 looks each. Scorches are numbered from SCORCH.
const HOLE_CONCRETE := 0
const HOLE_PAINT := 4
const HOLE_THIN := 8
const HOLE_WOOD := 12
const PIT_DIRT := 16
const SCORCH := 64

# Simulated sheets. The effects shader is told of them by a number below zero: -1 - cell for
# blast.png, and SIM_COLUMN further for loops.png.
const SIM_COLUMN := 200
const FIREBALL := 0  # 32: white ball, orange lumps, black smoke
const SMOKEBURST := 32  # 32: lumpy burst, little fire, grey lit smoke
const FLAME_A := 0  # 32 of loops.png
const FLAME_B := 32  # 32
const COLUMN_SMOKE := 64  # 64
