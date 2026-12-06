extends RefCounted
## Version 2: 8, 10 or 11 relays with 4, 5 or 6 distinct scramble moves.
## Each cycle is invertible over GF(2) (count is not a multiple of three).
## The unique parity solution therefore has exactly the advertised move count.
const VERSION := 2
const COUNTS := [8,10,11]
const SCRAMBLES := [4,5,6]
const NAMES := ["Discovery","Enigma","Mastery"]

static func build(seed: int) -> Dictionary:
	var tier := posmod(seed,3)
	var count: int = COUNTS[tier]
	var minimum: int = SCRAMBLES[tier]
	var full := (1 << count)-1
	var rng := (seed ^ (seed >> 11) ^ 0x59d2f15) & 0x7fffffff
	var order: Array[int] = []
	for i in count:
		order.append(i)
	for i in range(count-1,0,-1):
		rng = (rng * 1664525 + 1013904223) & 0x7fffffff
		var j := rng % (i+1)
		var tmp := order[i]
		order[i] = order[j]
		order[j] = tmp
	var masks: Array[int] = []
	masks.resize(count)
	for i in count:
		masks[order[i]] = (1 << order[i]) | (1 << order[(i+count-1)%count]) | (1 << order[(i+1)%count])
	var state := full
	var choices: Array[int] = []
	for i in count:
		choices.append(i)
	for i in minimum:
		rng = (rng * 1664525 + 1013904223) & 0x7fffffff
		var j := rng % choices.size()
		state ^= masks[choices[j]]
		choices.remove_at(j)
	var positions: Array[Vector2] = []
	for i in count:
		rng = (rng * 1664525 + 1013904223) & 0x7fffffff
		var floor_index := floori(float(i)/4.0)
		positions.append(Vector2(650 + (i%4)*440 + (rng%101)-50, 1220 - floor_index*700))
	return {"seed":seed,"tier":tier,"count":count,"minimum":minimum,"full":full,"initial":state,"masks":masks,"positions":positions}
static func day_seed(day: String) -> int:
	return int(day.replace("-",""))
