extends SceneTree
## Checks the authored Prologue hub graph (specs/009-level-design.md LD-1, 2, 3, 5)
## before any geometry exists, so the design is proven on paper first.
## Run: godot --headless --path . --script tests/level_graph_test.gd

var failures := 0


func _initialize() -> void:
	var rooms: Dictionary = PrologueHub.ROOMS
	var links: Array = PrologueHub.LINKS
	for link in links:
		_check(rooms.has(link["from"]) and rooms.has(link["to"]), "link names an unknown room: %s" % link)

	# LD-1: loops and a real junction (two-way links, every gate open).
	var two_way := {}
	for link in links:
		if not link.get("one_way", false):
			two_way[link["from"]] = two_way.get(link["from"], []) + [link["to"]]
			two_way[link["to"]] = two_way.get(link["to"], []) + [link["from"]]
	var edges := 0
	for room in two_way:
		edges += (two_way[room] as Array).size()
	edges /= 2
	var loops := edges - rooms.size() + _components(rooms.keys(), two_way)
	var widest := 0
	for room in two_way:
		widest = maxi(widest, (two_way[room] as Array).size())
	_check(loops >= 2, "LD-1 the hub needs at least two loops (has %d)" % loops)
	_check(widest >= 3, "LD-1 some room needs three or more exits (widest has %d)" % widest)

	# LD-2: the heist is completable by collecting grants in order, and progress
	# reopens space: some room is reachable only after a later grant.
	var have := {}
	var reachable_at_start := _reachable("roof", have)
	var steps := 0
	while not have.has("heart") or not _reachable("roof", have).has("sea_gate") or not have.has("seals_2"):
		var before := have.size()
		for room in _reachable("roof", have):
			for grant in PrologueHub.GRANTS.get(room, []):
				have[grant] = true
		if have.has("seal_gallery") and have.has("seal_bell"):
			have["seals_2"] = true
		steps += 1
		if have.size() == before or steps > 20:
			break
	_check(have.has("heart") and _reachable("roof", have).has("sea_gate"),
		"LD-2 the heist cannot be completed: reached %s with %s" % [_reachable("roof", have).keys(), have.keys()])
	_check(_reachable("roof", have).size() > reachable_at_start.size(),
		"LD-2 progress should open rooms that were closed at the start")
	_check(not reachable_at_start.has("tide_engine"), "LD-2 the tide engine should need the Orrery's lesson")
	_check(have.has("orrery_solved"), "decision 3: the Orrery is on the critical path")

	# LD-3: landmarks orient. Each is seen from 3+ rooms; every room sees one.
	for landmark in PrologueHub.LANDMARKS:
		var seen_from := rooms.keys().filter(func(r): return landmark in rooms[r]["sees"]).size()
		_check(seen_from >= 3, "LD-3 %s is visible from only %d rooms" % [landmark, seen_from])
	for room in rooms:
		_check(not (rooms[room]["sees"] as Array).is_empty(), "LD-3 %s shows no landmark" % room)

	# LD-5: at least three floor heights.
	var heights := {}
	for room in rooms:
		heights[snappedf((rooms[room]["centre"] as Vector3).y, 0.5)] = true
	_check(heights.size() >= 3, "LD-5 the hub uses only %d floor heights" % heights.size())

	# Decision 2: compact. The hub (without the Orrery Wing) fits in about 60 x 60 m.
	var bounds := Rect2()
	var first := true
	for room in rooms:
		if room == "orrery":
			continue
		var c: Vector3 = rooms[room]["centre"]
		var s: Vector2 = rooms[room]["size"]
		var r := Rect2(Vector2(c.x, c.z) - s * 0.5, s)
		bounds = r if first else bounds.merge(r)
		first = false
	_check(bounds.size.x <= 60.0 and bounds.size.y <= 60.0, "decision 2: hub footprint %s exceeds 60 x 60 m" % bounds.size)

	_check_ward()

	print("Level graph: %d rooms, %d loops, widest junction %d exits, %d floor heights, footprint %.0f x %.0f m"
		% [rooms.size(), loops, widest, heights.size(), bounds.size.x, bounds.size.y])
	if failures == 0:
		print("Level graph tests passed.")
	quit(1 if failures else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _components(nodes: Array, adjacency: Dictionary) -> int:
	var seen := {}
	var count := 0
	for start in nodes:
		if seen.has(start):
			continue
		count += 1
		var stack := [start]
		while not stack.is_empty():
			var node = stack.pop_back()
			if seen.has(node):
				continue
			seen[node] = true
			stack.append_array(adjacency.get(node, []))
	return count


## Spec 016 L1-1, L1-2: the Unwritten Ward's graph.
func _check_ward() -> void:
	var rooms: Dictionary = WardHub.ROOMS
	var links: Array = WardHub.LINKS
	for link in links:
		_check(rooms.has(link["from"]) and rooms.has(link["to"]), "Ward: link names an unknown room: %s" % link)
	# L1-1: every room but the one past the Chord Gate is open from the landing.
	var open_rooms := _reachable("landing", {}, links)
	for room in rooms:
		if room != "approach":
			_check(open_rooms.has(room), "L1-1 the Ward's %s is not reachable from the landing" % room)
	_check(not open_rooms.has("approach"), "L1-1 the Approach should need the Chord Gate")
	# L1-2: three latches in three rooms, each reached with no latch tuned.
	var latch_rooms := {}
	for room in WardHub.GRANTS:
		for grant: String in WardHub.GRANTS[room]:
			if grant in WardHub.LATCH_GRANTS:
				latch_rooms[grant] = room
				_check(open_rooms.has(room), "L1-2 %s's room %s needs another latch first" % [grant, room])
	_check(latch_rooms.size() == 3 and latch_rooms.values().filter(
		func(r): return latch_rooms.values().count(r) == 1).size() == 3,
		"L1-2 the three latches should be in three different rooms (%s)" % latch_rooms)
	# The exit: all three latches open the Chord Gate.
	_check(_reachable("landing", {"latches_3": true}, links).has("approach"),
		"L1-1 the Chord Gate should open onto the Approach")
	# A hub, not a strip: one room with four or more exits.
	var exits := {}
	for link in links:
		exits[link["from"]] = exits.get(link["from"], 0) + 1
		exits[link["to"]] = exits.get(link["to"], 0) + 1
	_check(exits.values().max() >= 4, "L1-1 the Ward needs a square with four or more exits")


func _reachable(start: String, have: Dictionary, links: Array = PrologueHub.LINKS) -> Dictionary:
	var seen := {start: true}
	var queue := [start]
	while not queue.is_empty():
		var room: String = queue.pop_front()
		for link in links:
			if link.has("gate") and not have.has(link["gate"]):
				continue
			var next := ""
			if link["from"] == room:
				next = link["to"]
			elif link["to"] == room and not link.get("one_way", false):
				next = link["from"]
			if next != "" and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen
