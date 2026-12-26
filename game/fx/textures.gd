extends RefCounted
## The effect pictures, rendered by the scripts in art/fx, and where each thing is on them.
##
## sprites.png is 16 x 8 cells, fire.png 8 x 6, both grey data: red is sunlight reaching the
## smoke, green sky light, blue heat, alpha cover. marks.png and marks_n.png are 8 x 8 cells.

const SPRITES := preload("res://fx/tex/sprites.png")
const FIRE := preload("res://fx/tex/fire.png")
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
