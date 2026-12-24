# Namen aller Bewegungen, die jede Figur kann. Gebaut werden sie in tools/blender/lib/figure_actions.py.
class_name FigureMoves
extends RefCounted

const CHOP: StringName = &"chop"
const HAMMER: StringName = &"hammer"
const SAW: StringName = &"saw"
const GATHER: StringName = &"gather"
const PICK_UP: StringName = &"pick_up"
const PICK_BUSH: StringName = &"pick_bush"
const USE: StringName = &"use"
const CLIMB: StringName = &"climb"
const KNEAD: StringName = &"knead"
const STIR: StringName = &"stir"
const TALK: StringName = &"talk"
const LOOK_OUT: StringName = &"look_out"
const SIT_GROUND: StringName = &"sit_ground"
const SIT_BENCH: StringName = &"sit_bench"
const DOZE: StringName = &"doze"
const WAVE: StringName = &"wave"
const SALUTE: StringName = &"salute"
const THUMBS_UP: StringName = &"thumbs_up"
const CLAP: StringName = &"clap"
const SHRUG: StringName = &"shrug"
const CHEER: StringName = &"cheer"
const POINT: StringName = &"point"
const DANCE: StringName = &"dance"

## Im Wasser wählt der FigureAnimator selbst: schwimmen, Wasser treten oder tauchen.
const SWIM: StringName = &"swim"
const TREAD: StringName = &"tread"
const DIVE: StringName = &"dive"

const IN_WATER: Array[StringName] = [SWIM, TREAD, DIVE]
## Laufen endlos, bis die Zeit um ist oder die Figur weitergeht.
const LOOPS: Array[StringName] = [CHOP, HAMMER, SAW, GATHER, CLIMB, KNEAD, STIR, TALK, LOOK_OUT, SIT_GROUND, SIT_BENCH, DOZE]
## Laufen einmal ab.
const GESTURES: Array[StringName] = [PICK_UP, PICK_BUSH, USE, WAVE, SALUTE, THUMBS_UP, CLAP, SHRUG, CHEER, POINT, DANCE]
const SITTING: Array[StringName] = [SIT_GROUND, SIT_BENCH, DOZE]


static func is_known(move: StringName) -> bool:
	return move in LOOPS or move in GESTURES
