class_name PatrolPlanner
extends RefCounted
## Where should the warden go next? Value iteration over the room graph
## (specs/010-sellable-prologue.md, PRO-5; taught in lesson 08).
##
## States are rooms; from a room the warden may stay or move to a neighbour.
## Arriving in room a earns reward(a): the belief's probability that Sera is
## there. With discount gamma < 1 the Bellman backup
##     V(s) = max over a in {s} + neighbours(s) of  reward(a) + gamma * V(a)
## is a contraction, so repeating it converges to the one fixed point V*,
## whatever V starts as. The warden then takes the move that attains the max.


## One Bellman backup of V.
static func backup(values: Dictionary, edges: Dictionary, reward: Dictionary, gamma: float) -> Dictionary:
	var next := {}
	for state in edges:
		var best := -INF
		for action in _actions(state, edges):
			best = maxf(best, float(reward.get(action, 0.0)) + gamma * float(values.get(action, 0.0)))
		next[state] = best
	return next


## Repeat the backup until no value moves by more than `tolerance`.
static func value_iteration(edges: Dictionary, reward: Dictionary, gamma: float,
		tolerance: float = 1e-6, max_sweeps: int = 1000) -> Dictionary:
	var values := {}
	for state in edges:
		values[state] = 0.0
	for sweep in max_sweeps:
		var next := backup(values, edges, reward, gamma)
		var change := sup_distance(values, next)
		values = next
		if change < tolerance:
			break
	return values


## The move that attains the max in the Bellman backup (staying wins ties).
static func best_move(state: String, values: Dictionary, edges: Dictionary, reward: Dictionary, gamma: float) -> String:
	var best_action := state
	var best := -INF
	for action in _actions(state, edges):
		var q := float(reward.get(action, 0.0)) + gamma * float(values.get(action, 0.0))
		if q > best + 1e-12:
			best = q
			best_action = action
	return best_action


static func sup_distance(a: Dictionary, b: Dictionary) -> float:
	var largest := 0.0
	for key in a:
		largest = maxf(largest, absf(float(a[key]) - float(b.get(key, 0.0))))
	return largest


static func _actions(state: String, edges: Dictionary) -> Array:
	return [state] + edges.get(state, [])
