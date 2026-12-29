# Namen aller Bewegungen, die jede Figur kann. Gebaut werden sie in tools/blender/lib/figure_actions.py.
class_name FigureMoves
extends RefCounted

const CHOP: StringName = &"chop"
## Axt seitlich in einen stehenden Stamm (chop schlägt von oben auf Liegendes und auf Stein).
const FELL: StringName = &"fell"
## Mit dem Beil in beiden Händen breitbeinig dastehen und zielen (WorkGame).
const AXE_READY: StringName = &"axe_ready"
## Säge waagrecht an einem stehenden Stamm (saw sägt Liegendes). Die erste Hälfte zieht, die zweite stösst, wie bei saw.
const SAW_TREE: StringName = &"saw_tree"
## Ein Bäumchen von Hand umbiegen und abbrechen.
const BREAK_TREE: StringName = &"break_tree"
## Hof und Handwerk (tools/blender/lib/figure_crafts.py): auf dem Schemel melken, das Schaf scheren, mit Messer, Schere oder Sichel
## schneiden, mit dem Rechen ziehen, mit der Gabel misten, das Fell striegeln.
const MILK: StringName = &"milk"
const SHEAR: StringName = &"shear"
const CUT: StringName = &"cut"
const SWEEP: StringName = &"sweep"
const FORK: StringName = &"fork"
const BRUSH: StringName = &"brush"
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

const FISH_CAST: StringName = &"fish_cast"
const FISH_WAIT: StringName = &"fish_wait"
const FISH_REEL: StringName = &"fish_reel"
const FISH_SHOW: StringName = &"fish_show"
const BOW_AIM: StringName = &"bow_aim"
const BOW_SHOT: StringName = &"bow_shot"
const PLAY_GUITAR: StringName = &"play_guitar"
const PLAY_GUITAR_GROUND: StringName = &"play_guitar_ground"

## Im Wasser wählt der FigureAnimator selbst: schwimmen, Wasser treten oder tauchen.
const SWIM: StringName = &"swim"
const TREAD: StringName = &"tread"
const DIVE: StringName = &"dive"

const IN_WATER: Array[StringName] = [SWIM, TREAD, DIVE]
## Laufen endlos, bis die Zeit um ist oder die Figur weitergeht.
const LOOPS: Array[StringName] = [CHOP, HAMMER, SAW, GATHER, CLIMB, KNEAD, STIR, TALK, LOOK_OUT, SIT_GROUND, SIT_BENCH, DOZE, FELL, AXE_READY, SAW_TREE, BREAK_TREE,
	MILK, SHEAR, CUT, SWEEP, FORK, BRUSH,
	FISH_WAIT, FISH_REEL, BOW_AIM, PLAY_GUITAR, PLAY_GUITAR_GROUND]
## Laufen einmal ab.
const GESTURES: Array[StringName] = [PICK_UP, PICK_BUSH, USE, WAVE, SALUTE, THUMBS_UP, CLAP, SHRUG, CHEER, POINT, DANCE, FISH_CAST, FISH_SHOW, BOW_SHOT]
const SITTING: Array[StringName] = [SIT_GROUND, SIT_BENCH, DOZE, MILK, PLAY_GUITAR, PLAY_GUITAR_GROUND]
## Wann der Schlag oder Griff sitzt (0–1 der Bewegung). Dann klingt es, und erst dann zählt der Schlag.
const IMPACTS: Dictionary[StringName, float] = {
	CHOP: 0.62, FELL: 0.62, BREAK_TREE: 0.62, HAMMER: 0.62, SAW: 0.12, SAW_TREE: 0.12, GATHER: 0.5, PICK_UP: 0.45, PICK_BUSH: 0.35,
	MILK: 0.5, SHEAR: 0.5, CUT: 0.5, SWEEP: 0.5, FORK: 0.5, BRUSH: 0.5, KNEAD: 0.5, STIR: 0.5,
}
## Geräusch ohne Werkzeug; mit Werkzeug gilt ItemData.work_sound.
const SOUNDS: Dictionary[StringName, StringName] = {
	CHOP: &"chop_wood", BREAK_TREE: &"wood_creak", HAMMER: &"hammer", SAW: &"saw", SAW_TREE: &"saw", GATHER: &"rustle", PICK_BUSH: &"rustle",
	MILK: &"milk_squirt", SHEAR: &"clipper", CUT: &"snip", SWEEP: &"brush_stroke", FORK: &"brush_stroke", BRUSH: &"brush_stroke",
}


static func is_known(move: StringName) -> bool:
	return move in LOOPS or move in GESTURES
