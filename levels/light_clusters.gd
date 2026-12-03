class_name LightClusters
extends RefCounted
## Fewer, warmer pools of candlelight (specs/010-sellable-prologue.md, PRO-7).
##
## The Compatibility renderer gives each mesh every light whose range touches
## its bounds, and runs through that list on each of its pixels; a big merged
## mesh near many candles pays for all of them everywhere. So nearby candle
## fixtures on one floor share one key light.
##
## Grouping is leader clustering: take the first unused light in a fixed order
## as a seed, and give it every unused light on its floor (height within
## height_tolerance) within radius of it horizontally. Unlike chaining
## neighbours, a group can never grow past one radius around its seed, so a
## row of wall candles never collapses into one light for a whole hall.


## Indices of positions, partitioned into groups (each led by its seed).
static func group(positions: Array, radius: float, height_tolerance: float) -> Array:
	var order := range(positions.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _before(positions[a], positions[b]))
	var used := {}
	var groups: Array = []
	for seed_index in order:
		if used.has(seed_index):
			continue
		var seed: Vector3 = positions[seed_index]
		var members: Array[int] = []
		for index in order:
			if used.has(index):
				continue
			var p: Vector3 = positions[index]
			if absf(p.y - seed.y) <= height_tolerance \
				and Vector2(p.x - seed.x, p.z - seed.z).length() <= radius:
				members.append(index)
				used[index] = true
		groups.append(members)
	return groups


## One light for a group: placed at the energy-weighted centre, bright enough
## to read as the brightest member and a bit more per extra flame (sqrt(n), not
## n, so the pool does not burn white), and reaching as far as every member's
## light did.
static func merge(positions: Array, energies: Array, ranges: Array, members: Array) -> Dictionary:
	var weight := 0.0
	var centre := Vector3.ZERO
	var brightest := 0.0
	for index in members:
		var energy: float = energies[index]
		centre += (positions[index] as Vector3) * energy
		weight += energy
		brightest = maxf(brightest, energy)
	centre /= weight
	var reach := 0.0
	for index in members:
		reach = maxf(reach, centre.distance_to(positions[index]) + float(ranges[index]))
	return {
		"position": centre,
		"energy": brightest * sqrt(float(members.size())),
		"range": reach,
	}


static func _before(a: Vector3, b: Vector3) -> bool:
	if a.x != b.x:
		return a.x < b.x
	if a.y != b.y:
		return a.y < b.y
	return a.z < b.z
