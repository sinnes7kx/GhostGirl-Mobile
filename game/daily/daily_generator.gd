extends RefCounted
## Version 1 contract: UTC day YYYYMMDD, 8 relays, a permuted cycle, exactly
## four distinct scramble moves. For an 8-node cycle the neighbor-toggle
## matrix is invertible over GF(2), so every generated puzzle is solvable.
const VERSION := 1
const COUNT := 8
const FULL := 255
static func build(seed: int) -> Dictionary:
	var rng := seed
	var order: Array[int] = [0,1,2,3,4,5,6,7]
	for i in range(COUNT-1,0,-1):
		rng = (rng * 1664525 + 1013904223) & 0x7fffffff
		var j := rng % (i+1)
		var tmp := order[i]
		order[i] = order[j]
		order[j] = tmp
	var masks: Array[int] = []
	masks.resize(COUNT)
	for i in COUNT:
		masks[order[i]] = (1 << order[i]) | (1 << order[(i+7)%COUNT]) | (1 << order[(i+1)%COUNT])
	var state := FULL
	var choices: Array[int] = [0,1,2,3,4,5,6,7]
	for i in 4:
		rng = (rng * 1664525 + 1013904223) & 0x7fffffff
		var j := rng % choices.size()
		state ^= masks[choices[j]]
		choices.remove_at(j)
	var positions: Array[Vector2] = []
	for i in COUNT:
		rng = (rng * 1664525 + 1013904223) & 0x7fffffff
		positions.append(Vector2(650 + (i%4)*440 + (rng%101)-50, 1220 if i<4 else 520))
	return {"seed":seed,"initial":state,"masks":masks,"positions":positions}
static func day_seed(day: String) -> int:
	return int(day.replace("-",""))
