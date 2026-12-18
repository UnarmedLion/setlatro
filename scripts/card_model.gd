class_name CardModel
extends RefCounted

var uid: int = 0
var count: int = 1      # 1, 2, 3
var shape: int = 0      # 0=Diamond, 1=Oval, 2=Squiggle
var color: int = 0      # 0=Red, 1=Green, 2=Purple
var shading: int = 0    # 0=Solid, 1=Striped, 2=Open

var enhancement: String = "none"
var edition: String = "none"
var seal: String = "none"
var bonus_chips: int = 0
var face_down: bool = false
var debuffed: bool = false
var played_this_ante: bool = false

func _init(p_uid: int = 0, p_count: int = 1, p_shape: int = 0, p_color: int = 0, p_shading: int = 0) -> void:
	uid = p_uid
	count = clampi(p_count, 1, 3)
	shape = clampi(p_shape, 0, 2)
	color = clampi(p_color, 0, 2)
	shading = clampi(p_shading, 0, 2)

func base_chips() -> int:
	if enhancement == "stone":
		return 50 + bonus_chips + (25 if edition == "negative" else 0)
	var c := count * 10 + bonus_chips
	if edition == "negative":
		c += 25
	return c

func get_attr(idx: int) -> int:
	match idx:
		0: return count - 1
		1: return shape
		2: return color
		3: return shading
	return 0

func short_name() -> String:
	if enhancement == "stone":
		return "Stone Card"
	return "%d %s %s %s" % [count, GameData.COLORS[color], GameData.SHADINGS[shading], GameData.SHAPES[shape]]

func clone(new_uid: int) -> CardModel:
	var c := CardModel.new(new_uid, count, shape, color, shading)
	c.enhancement = enhancement
	c.edition = edition
	c.seal = seal
	c.bonus_chips = bonus_chips
	return c

func to_dict() -> Dictionary:
	return {
		"uid": uid,
		"count": count,
		"shape": shape,
		"color": color,
		"shading": shading,
		"enhancement": enhancement,
		"edition": edition,
		"seal": seal,
		"bonus_chips": bonus_chips,
		"played_this_ante": played_this_ante,
	}

static func from_dict(d: Dictionary) -> CardModel:
	var c := CardModel.new(
		int(d.get("uid", 0)),
		int(d.get("count", 1)),
		int(d.get("shape", 0)),
		int(d.get("color", 0)),
		int(d.get("shading", 0))
	)
	c.enhancement = str(d.get("enhancement", "none"))
	c.edition = str(d.get("edition", "none"))
	c.seal = str(d.get("seal", "none"))
	c.bonus_chips = int(d.get("bonus_chips", 0))
	c.played_this_ante = bool(d.get("played_this_ante", false))
	return c

# =============================================================================
# SET MATH ENGINE
# =============================================================================

static func _check_attr(v1: int, v2: int, v3: int, w1: bool, w2: bool, w3: bool, smeared_shading: bool) -> Dictionary:
	var non_wild: Array[int] = []
	if not w1:
		non_wild.append(v1)
	if not w2:
		non_wild.append(v2)
	if not w3:
		non_wild.append(v3)

	if non_wild.size() <= 1:
		return {"ok": true, "can_same": true, "can_diff": true, "all_val": non_wild[0] if non_wild.size() == 1 else -1}

	if non_wild.size() == 2:
		var a := non_wild[0]
		var b := non_wild[1]
		if a == b:
			return {"ok": true, "can_same": true, "can_diff": false, "all_val": a}
		if smeared_shading and ((a == 1 and b == 2) or (a == 2 and b == 1)):
			return {"ok": true, "can_same": true, "can_diff": true, "all_val": 1}
		return {"ok": true, "can_same": false, "can_diff": true, "all_val": -1}

	# All 3 are non-wild
	if v1 == v2 and v2 == v3:
		return {"ok": true, "can_same": true, "can_diff": false, "all_val": v1}
	if v1 != v2 and v2 != v3 and v1 != v3:
		return {"ok": true, "can_same": false, "can_diff": true, "all_val": -1}
	if smeared_shading:
		var s1 := 1 if v1 == 2 else v1
		var s2 := 1 if v2 == 2 else v2
		var s3 := 1 if v3 == 2 else v3
		if s1 == s2 and s2 == s3:
			return {"ok": true, "can_same": true, "can_diff": false, "all_val": s1}
	return {"ok": false, "can_same": false, "can_diff": false, "all_val": -1}

static func _hand_rank(hand_id: String) -> int:
	for i in range(GameData.HAND_TYPES.size()):
		if GameData.HAND_TYPES[i]["id"] == hand_id:
			return i
	return 99

static func _classify_valid_pattern(diffs: Array[bool], all_vals: Array[int]) -> String:
	var diff_count := 0
	for d in diffs:
		if d:
			diff_count += 1
	if diff_count == 0:
		return "clone_set"
	if diff_count == 1:
		if not diffs[0] and all_vals[0] == 2:
			return "grand_trio"
		return "triple_match"
	if diff_count == 2:
		return "dual_match"
	if diff_count == 3:
		if not diffs[2]:
			return "chromatic_trio"
		if not diffs[1]:
			return "morph_trio"
		if not diffs[3]:
			return "shade_trio"
		return "count_trio"
	return "pure_chaos"

static func is_valid_set(c1: CardModel, c2: CardModel, c3: CardModel, fuzzy_logic: bool = false, smeared_ink: bool = false) -> Dictionary:
	if c1.enhancement == "stone" or c2.enhancement == "stone" or c3.enhancement == "stone":
		return {"valid": false, "hand_id": "", "diff_count": 0, "mismatches": ["Stone card cannot form core Set"]}

	var w1 := (c1.enhancement == "wild")
	var w2 := (c2.enhancement == "wild")
	var w3 := (c3.enhancement == "wild")

	var attr_names := ["Count", "Shape", "Color", "Shading"]
	var checks: Array[Dictionary] = []
	var mismatches: Array[String] = []
	for a in range(4):
		var ch := _check_attr(
			c1.get_attr(a), c2.get_attr(a), c3.get_attr(a),
			w1, w2, w3,
			smeared_ink and a == 3
		)
		checks.append(ch)
		if not bool(ch["ok"]):
			mismatches.append(attr_names[a])

	if mismatches.size() > 1:
		return {"valid": false, "hand_id": "", "diff_count": 0, "mismatches": mismatches}

	if mismatches.size() == 1:
		if fuzzy_logic:
			return {"valid": true, "hand_id": "broken_set", "diff_count": 1, "mismatches": mismatches}
		return {"valid": false, "hand_id": "", "diff_count": 0, "mismatches": mismatches}

	# All 4 attributes are valid! Find optimal assignment when Wild cards allow both same and diff.
	var best_hand := ""
	var best_rank := 999
	var best_diff_count := 0

	for mask in range(16):
		var diffs: Array[bool] = []
		var all_vals: Array[int] = []
		var ok := true
		var dc := 0
		for a in range(4):
			var want_diff := bool((mask >> a) & 1)
			var ch: Dictionary = checks[a]
			if want_diff and not bool(ch["can_diff"]):
				ok = false
				break
			if not want_diff and not bool(ch["can_same"]):
				ok = false
				break
			diffs.append(want_diff)
			all_vals.append(int(ch["all_val"]))
			if want_diff:
				dc += 1
		if not ok:
			continue
		var hid := _classify_valid_pattern(diffs, all_vals)
		var r := _hand_rank(hid)
		if r < best_rank:
			best_rank = r
			best_hand = hid
			best_diff_count = dc

	return {"valid": true, "hand_id": best_hand, "diff_count": best_diff_count, "mismatches": []}

static func find_all_sets(cards: Array, fuzzy_logic: bool = false, smeared_ink: bool = false) -> Array:
	var results: Array = []
	var n := cards.size()
	for i in range(n):
		var ci: CardModel = cards[i]
		if ci.enhancement == "stone":
			continue
		for j in range(i + 1, n):
			var cj: CardModel = cards[j]
			if cj.enhancement == "stone":
				continue
			for k in range(j + 1, n):
				var ck: CardModel = cards[k]
				if ck.enhancement == "stone":
					continue
				var res := is_valid_set(ci, cj, ck, fuzzy_logic, smeared_ink)
				if bool(res["valid"]):
					results.append([i, j, k])
	return results

static func evaluate_selection(selected: Array, fuzzy_logic: bool = false, smeared_ink: bool = false, has_splash: bool = false) -> Dictionary:
	if selected.size() < 3 or selected.size() > 5:
		return {"valid": false, "hand_id": "", "core_cards": [], "scoring_cards": [], "mismatches": ["Select 3 Set cards"]}

	var stones: Array = []
	var non_stones: Array = []
	for c in selected:
		var cm: CardModel = c
		if cm.enhancement == "stone":
			stones.append(cm)
		else:
			non_stones.append(cm)

	if non_stones.size() < 3:
		return {"valid": false, "hand_id": "", "core_cards": [], "scoring_cards": [], "mismatches": ["Need 3 non-Stone cards"]}

	if non_stones.size() == 3:
		var res := is_valid_set(non_stones[0], non_stones[1], non_stones[2], fuzzy_logic, smeared_ink)
		if not bool(res["valid"]):
			return {"valid": false, "hand_id": "", "core_cards": [], "scoring_cards": [], "mismatches": res["mismatches"]}
		var scoring := non_stones.duplicate()
		scoring.append_array(stones)
		return {
			"valid": true,
			"hand_id": res["hand_id"],
			"diff_count": res["diff_count"],
			"core_cards": non_stones,
			"scoring_cards": scoring,
			"mismatches": []
		}

	# 4 or 5 non-stone cards: only allowed with Splash Joker!
	if not has_splash:
		return {"valid": false, "hand_id": "", "core_cards": [], "scoring_cards": [], "mismatches": ["Select 3 Set cards (or +Stone)"]}

	# Find best valid 3-card subset among non_stones
	var best_res := {}
	var best_rank := 999
	var best_core: Array = []
	var m := non_stones.size()
	for i in range(m):
		for j in range(i + 1, m):
			for k in range(j + 1, m):
				var res := is_valid_set(non_stones[i], non_stones[j], non_stones[k], fuzzy_logic, smeared_ink)
				if bool(res["valid"]):
					var r := _hand_rank(str(res["hand_id"]))
					if r < best_rank:
						best_rank = r
						best_res = res
						best_core = [non_stones[i], non_stones[j], non_stones[k]]

	if best_res.is_empty():
		return {"valid": false, "hand_id": "", "core_cards": [], "scoring_cards": [], "mismatches": ["No valid 3-card Set in selection"]}

	return {
		"valid": true,
		"hand_id": best_res["hand_id"],
		"diff_count": best_res["diff_count"],
		"core_cards": best_core,
		"scoring_cards": selected.duplicate(),
		"mismatches": []
	}
