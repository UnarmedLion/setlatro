class_name RunState
extends RefCounted

const SAVE_PATH = "user://setlatro_save.json"
const PROFILE_PATH = "user://setlatro_profile.json"

var seed_str: String = ""
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var deck_id: String = "red"
var stake_idx: int = 0
var ante: int = 1
var round_num: int = 0
var blind_idx: int = 0 # 0=Small, 1=Big, 2=Boss
var phase: String = "title" # title, blind_select, playing, cashout, shop, pack, gameover, victory
var endless_mode: bool = false

var money: int = 4
var base_hands: int = 4
var base_discards: int = 3
var hands_left: int = 4
var discards_left: int = 3
var base_board_size: int = 12
var board_size: int = 12
var joker_slots: int = 5
var consumable_slots: int = 2

var round_score: float = 0.0
var blind_target: float = 300.0
var best_hand_score: float = 0.0
var total_sets_played: int = 0
var total_money_earned: int = 0
var _next_uid: int = 1

var full_deck: Array[CardModel] = []
var draw_pile: Array[CardModel] = []
var board: Array[CardModel] = []
var discard_pile: Array[CardModel] = []

var jokers: Array[Dictionary] = []
var consumables: Array[Dictionary] = []
var vouchers: Array[String] = []
var active_tags: Array[String] = []

var hand_levels: Dictionary = {}
var hand_plays: Dictionary = {}
var played_hand_types_this_round: Array[String] = []
var first_hand_type_this_round: String = ""
var last_consumable_id: String = ""
var last_played_hand_id: String = ""

var current_boss_id: String = ""
var boss_disabled: bool = false
var crimson_disabled_joker_idx: int = -1
var sold_joker_this_blind: bool = false
var boss_rerolled_this_ante: bool = false

var small_tag_id: String = ""
var big_tag_id: String = ""
var ante_boss_pool_used: Array[String] = []

# Shop & Pack state
var shop_items: Array[Dictionary] = []
var locked_shop_item: Dictionary = {}
var shop_voucher_id: String = ""
var shop_packs: Array[Dictionary] = []
var reroll_cost: int = 5
var free_rerolls_left: int = 0

var active_pack: Dictionary = {}
var pack_choices: Array[Dictionary] = []
var pack_picks_left: int = 0
var pack_sample_cards: Array[CardModel] = []

var pending_cashout: Dictionary = {}

# =============================================================================
# INITIALIZATION & DECK BUILDING
# =============================================================================

func _init() -> void:
	_init_hand_tables()

func _init_hand_tables() -> void:
	hand_levels.clear()
	hand_plays.clear()
	for h in GameData.HAND_TYPES:
		var hid := str(h["id"])
		hand_levels[hid] = 1
		hand_plays[hid] = 0

func start_new_run(p_deck_id: String, p_stake_idx: int, p_seed: String = "") -> void:
	deck_id = p_deck_id
	stake_idx = clampi(p_stake_idx, 0, GameData.STAKES.size() - 1)
	if p_seed.strip_edges() == "":
		var chars := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
		var r := RandomNumberGenerator.new()
		r.randomize()
		seed_str = ""
		for _i in range(8):
			seed_str += chars[r.randi() % chars.length()]
	else:
		seed_str = p_seed.strip_edges().to_upper()

	rng = RandomNumberGenerator.new()
	rng.seed = seed_str.hash()

	ante = 1
	round_num = 0
	blind_idx = 0
	phase = "blind_select"
	endless_mode = false

	money = 4
	base_hands = 4
	base_discards = 3
	base_board_size = 12
	joker_slots = 5
	consumable_slots = 2

	round_score = 0.0
	best_hand_score = 0.0
	total_sets_played = 0
	total_money_earned = 0
	_next_uid = 1

	jokers.clear()
	consumables.clear()
	vouchers.clear()
	active_tags.clear()
	locked_shop_item.clear()
	pack_sample_cards.clear()
	played_hand_types_this_round.clear()
	first_hand_type_this_round = ""
	last_consumable_id = ""
	last_played_hand_id = ""
	ante_boss_pool_used.clear()
	_init_hand_tables()

	# Stake modifiers
	if stake_idx >= 4: # Blue Stake: -1 Discard
		base_discards = maxi(1, base_discards - 1)

	# Deck modifiers
	match deck_id:
		"red":
			base_discards += 1
		"blue":
			base_hands += 1
		"yellow":
			money += 10
		"black":
			joker_slots += 1
			base_hands = maxi(1, base_hands - 1)
		"magic":
			vouchers.append("crystal_ball")
			consumable_slots += 1
			add_consumable("fool")
			add_consumable("fool")
		"nebula":
			vouchers.append("telescope")
			consumable_slots = maxi(1, consumable_slots - 1)
		"ghost":
			add_consumable("hex")
		"painted":
			base_board_size += 3
			joker_slots = maxi(1, joker_slots - 1)

	_build_starting_deck()
	_setup_ante_blinds()
	save_run()

func _build_starting_deck() -> void:
	full_deck.clear()
	if deck_id == "abandoned":
		# 54 cards: Count 1 & 2 only (2 * 3 * 3 * 3 = 54)
		for cnt in [1, 2]:
			for sh in range(3):
				for col in range(3):
					for shd in range(3):
						full_deck.append(_make_card(cnt, sh, col, shd))
	elif deck_id == "chromatic":
		# Red & Purple only (3 * 3 * 2 * 3 = 54) + 9 Wild cards
		for cnt in [1, 2, 3]:
			for sh in range(3):
				for col in [0, 2]:
					for shd in range(3):
						full_deck.append(_make_card(cnt, sh, col, shd))
		for i in range(9):
			var c := _make_card((i % 3) + 1, (i / 3) % 3, 1, i % 3)
			c.enhancement = "wild"
			full_deck.append(c)
	else:
		# Classic 81-card Set deck!
		for cnt in [1, 2, 3]:
			for sh in range(3):
				for col in range(3):
					for shd in range(3):
						full_deck.append(_make_card(cnt, sh, col, shd))
		if deck_id == "gilded":
			var indices: Array[int] = []
			for i in range(full_deck.size()):
				indices.append(i)
			_shuffle_array(indices)
			for k in range(mini(6, indices.size())):
				full_deck[indices[k]].enhancement = "gold"

func _make_card(cnt: int, sh: int, col: int, shd: int) -> CardModel:
	var c := CardModel.new(_next_uid, cnt, sh, col, shd)
	_next_uid += 1
	return c

func _setup_ante_blinds() -> void:
	small_tag_id = _pick_random_tag()
	big_tag_id = _pick_random_tag()
	boss_rerolled_this_ante = false
	current_boss_id = _pick_boss_blind()
	_update_blind_target()

func _pick_random_tag() -> String:
	var idx := rng.randi() % GameData.SKIP_TAGS.size()
	return str(GameData.SKIP_TAGS[idx]["id"])

func _pick_boss_blind() -> String:
	var is_finisher := (ante % 8 == 0)
	var pool: Array[String] = []
	for b in GameData.BOSS_BLINDS:
		if bool(b["finisher"]) == is_finisher:
			var bid := str(b["id"])
			if not ante_boss_pool_used.has(bid):
				pool.append(bid)
	if pool.is_empty():
		for b in GameData.BOSS_BLINDS:
			if bool(b["finisher"]) == is_finisher:
				pool.append(str(b["id"]))
	var chosen := pool[rng.randi() % pool.size()]
	ante_boss_pool_used.append(chosen)
	return chosen

func _update_blind_target() -> void:
	var base := float(GameData.get_ante_base_score(ante, stake_idx))
	if deck_id == "plasma":
		base *= 2.0
	elif deck_id == "gilded":
		base *= 1.15
	if blind_idx == 0:
		blind_target = base
	elif blind_idx == 1:
		blind_target = round(base * 1.5 / 10.0) * 10.0
	else:
		var bdef := GameData.get_boss(current_boss_id)
		var mult := float(bdef.get("mult", 2.0))
		blind_target = round(base * mult / 10.0) * 10.0

func can_afford(cost: int) -> bool:
	if cost <= 0:
		return true
	var min_bal := -20 if has_joker("credit_card") else 0
	return (money - cost) >= min_bal

func reroll_boss_blind() -> bool:
	if not has_voucher("directors_cut") and not has_voucher("retcon"):
		return false
	if boss_rerolled_this_ante and not has_voucher("retcon"):
		return false
	if not can_afford(10):
		return false
	money -= 10
	boss_rerolled_this_ante = true
	var old := current_boss_id
	for _attempt in range(10):
		var cand := _pick_boss_blind()
		if cand != old:
			current_boss_id = cand
			break
	_update_blind_target()
	save_run()
	return true

# =============================================================================
# JOKER & VOUCHER HELPERS
# =============================================================================

func has_voucher(vid: String) -> bool:
	return vouchers.has(vid)

func is_joker_active(idx: int) -> bool:
	if idx < 0 or idx >= jokers.size():
		return false
	var j := jokers[idx]
	if bool(j.get("perishable", false)) and int(j.get("perishable_left", 0)) <= 0:
		return false
	if blind_idx == 2 and not boss_disabled and current_boss_id == "crimson_heart" and idx == crimson_disabled_joker_idx:
		return false
	return true

func has_joker(jid: String) -> bool:
	for i in range(jokers.size()):
		if is_joker_active(i) and str(jokers[i]["id"]) == jid:
			return true
	return false

func max_joker_slots() -> int:
	var s := joker_slots
	for j in jokers:
		if str(j.get("edition", "none")) == "negative":
			s += 1
	return s

func max_consumable_slots() -> int:
	var s := consumable_slots
	for c in consumables:
		if str(c.get("edition", "none")) == "negative":
			s += 1
	return s

func get_copy_target_status(idx: int) -> Dictionary:
	if idx < 0 or idx >= jokers.size():
		return {"compatible": false, "target_name": "", "reason": "Invalid slot", "bbcode": ""}
	var jid := str(jokers[idx]["id"])
	if jid != "blueprint" and jid != "brainstorm":
		return {"compatible": false, "target_name": "", "reason": "", "bbcode": ""}
	var t_idx := (idx + 1) if jid == "blueprint" else 0
	if t_idx < 0 or t_idx >= jokers.size():
		return {"compatible": false, "target_name": "", "reason": "No Joker in target slot", "bbcode": "\n[color=#ff5252][b]Incompatible[/b] (No Joker in target slot)[/color]"}
	if t_idx == idx:
		return {"compatible": false, "target_name": "", "reason": "Cannot copy itself", "bbcode": "\n[color=#ff5252][b]Incompatible[/b] (Cannot copy itself)[/color]"}

	var visited := {idx: true}
	var cur := t_idx
	while cur >= 0 and cur < jokers.size():
		if visited.has(cur):
			return {"compatible": false, "target_name": "", "reason": "Copy loop", "bbcode": "\n[color=#ff5252][b]Incompatible[/b] (Copy loop)[/color]"}
		visited[cur] = true
		if not is_joker_active(cur):
			var dname := str(GameData.get_joker(str(jokers[cur]["id"]))["name"])
			return {"compatible": false, "target_name": dname, "reason": "Target disabled/perished", "bbcode": "\n[color=#ff5252][b]Incompatible[/b] (%s disabled)[/color]" % dname}
		var cid := str(jokers[cur]["id"])
		if cid == "blueprint":
			cur = cur + 1
			if cur >= jokers.size():
				return {"compatible": false, "target_name": "", "reason": "Chain ends empty", "bbcode": "\n[color=#ff5252][b]Incompatible[/b] (Chain ends empty)[/color]"}
			continue
		if cid == "brainstorm":
			cur = 0
			continue
		var tname := str(GameData.get_joker(cid)["name"])
		var non_copy := [
			"juggler", "drunkard", "fuzzy_logic", "smeared_ink", "splash",
			"chaos_clown", "to_the_moon", "oops_all_6s", "chicot", "perkeo",
			"egg", "golden_joker", "rocket", "credit_card", "invisible_joker"
		]
		if non_copy.has(cid):
			return {"compatible": false, "target_name": tname, "reason": "%s cannot be copied" % tname, "bbcode": "\n[color=#ff5252][b]Incompatible[/b] (%s is passive)[/color]" % tname}
		return {"compatible": true, "target_name": tname, "reason": "", "bbcode": "\n[color=#51cf66][b]Compatible[/b] (copying %s)[/color]" % tname}

	return {"compatible": false, "target_name": "", "reason": "No target", "bbcode": "\n[color=#ff5252][b]Incompatible[/b] (No target)[/color]"}

func get_effective_joker_id(idx: int, depth: int = 0) -> String:
	if depth > 6 or not is_joker_active(idx):
		return ""
	var jid := str(jokers[idx]["id"])
	if jid == "blueprint":
		if idx + 1 < jokers.size():
			return get_effective_joker_id(idx + 1, depth + 1)
		return ""
	if jid == "brainstorm":
		if idx != 0 and jokers.size() > 0:
			return get_effective_joker_id(0, depth + 1)
		return ""
	return jid

func get_joker_sell_value(j: Dictionary) -> int:
	var jdef := GameData.get_joker(str(j["id"]))
	var base := int(jdef.get("cost", 4))
	var ed := str(j.get("edition", "none"))
	base += int(GameData.EDITIONS.get(ed, {}).get("cost_add", 0))
	if bool(j.get("rental", false)):
		return 1 + int(j.get("sell_bonus", 0))
	return maxi(1, int(floor(float(base) * 0.5)) + int(j.get("sell_bonus", 0)))

func get_consumable_sell_value(c: Dictionary) -> int:
	var cdef := GameData.get_consumable(str(c["id"]))
	return maxi(1, int(floor(float(int(cdef.get("cost", 3))) * 0.5)))

func add_joker(jid: String, edition: String = "none", eternal: bool = false, perishable: bool = false, rental: bool = false) -> bool:
	var extra_slot := 1 if edition == "negative" else 0
	if jokers.size() >= max_joker_slots() + extra_slot:
		return false
	var st := {}
	match jid:
		"green_joker": st = {"mult": 0}
		"constellation": st = {"xmult": 1.0}
		"hologram": st = {"xmult": 1.0}
		"lucky_cat": st = {"xmult": 1.0}
		"glass_joker": st = {"xmult": 1.0}
		"vampire": st = {"xmult": 1.0}
		"red_card": st = {"mult": 0}
		"flash_card": st = {"mult": 0}
		"wee_joker": st = {"chips": 0}
		"runner": st = {"chips": 0}
		"rocket": st = {"payout": 1}
		"canio": st = {"xmult": 1.0}
		"yorick": st = {"xmult": 1.0, "discards_rem": 15}
		"popcorn": st = {"mult": 20}
		"ramen": st = {"xmult": 2.0}
		"campfire": st = {"xmult": 1.0}
		"loyalty_card": st = {"rem": 5}
		"invisible_joker": st = {"rounds": 0}
		"fortuna": st = {"xmult": 1.0}
	jokers.append({
		"id": jid,
		"edition": edition,
		"eternal": eternal,
		"perishable": perishable,
		"perishable_left": 5 if perishable else 0,
		"rental": rental,
		"sell_bonus": 0,
		"face_down": false,
		"state": st,
	})
	return true

func add_consumable(cid: String, edition: String = "none") -> bool:
	var extra := 1 if edition == "negative" else 0
	if consumables.size() >= max_consumable_slots() + extra:
		return false
	consumables.append({"id": cid, "edition": edition})
	return true

# =============================================================================
# BLIND START, SKIP & BOARD DEALING
# =============================================================================

func start_blind() -> void:
	round_num += 1
	round_score = 0.0
	phase = "playing"
	played_hand_types_this_round.clear()
	first_hand_type_this_round = ""
	sold_joker_this_blind = false
	crimson_disabled_joker_idx = -1

	boss_disabled = (blind_idx != 2) or has_joker("chicot")

	hands_left = base_hands
	discards_left = base_discards
	if has_voucher("grabber"):
		hands_left += 1
	if has_voucher("nacho_tong"):
		hands_left += 1
	if has_voucher("wasteful"):
		discards_left += 1
	if has_voucher("recyclomancy"):
		discards_left += 1

	for i in range(jokers.size()):
		var eff := get_effective_joker_id(i)
		if eff == "burglar":
			hands_left += 3
			discards_left = 0
		elif eff == "drunkard":
			discards_left += 1

	board_size = base_board_size
	if has_voucher("paint_brush"):
		board_size += 2
	if has_voucher("palette"):
		board_size += 2
	for i in range(jokers.size()):
		if get_effective_joker_id(i) == "juggler":
			board_size += 3
	if active_tags.has("juggle"):
		board_size += 3
		active_tags.erase("juggle")

	if blind_idx == 2 and not boss_disabled:
		match current_boss_id:
			"the_water":
				discards_left = 0
			"the_manacle":
				board_size = maxi(6, board_size - 2)
			"the_needle":
				hands_left = 1
			"amber_acorn":
				for j in jokers:
					j["face_down"] = true
				_shuffle_array(jokers)
			"crimson_heart":
				if not jokers.is_empty():
					crimson_disabled_joker_idx = rng.randi() % jokers.size()

	_update_blind_target()

	# Prepare piles
	draw_pile.clear()
	board.clear()
	discard_pile.clear()
	for c in full_deck:
		c.face_down = false
		c.debuffed = false
		draw_pile.append(c)
	_shuffle_array(draw_pile)

	_refill_board(board_size)
	_refresh_board_debuffs()
	save_run()

func skip_blind() -> Dictionary:
	if blind_idx >= 2:
		return {"ok": false, "msg": "Cannot skip Boss Blind!"}
	var tag_id := small_tag_id if blind_idx == 0 else big_tag_id
	var msg := _grant_skip_tag(tag_id)
	blind_idx += 1
	_update_blind_target()
	save_run()
	return {"ok": true, "tag_id": tag_id, "msg": msg}

func _grant_skip_tag(tag_id: String) -> String:
	var tdef := GameData.get_tag(tag_id)
	match tag_id:
		"economy":
			var gain := mini(40, maxi(0, money))
			money += gain
			total_money_earned += gain
			return "Economy Tag: +$%d!" % gain
		"charm":
			var added := 0
			for _i in range(2):
				var tid := str(GameData.TAROTS[rng.randi() % GameData.TAROTS.size()]["id"])
				if add_consumable(tid):
					added += 1
			return "Charm Tag: +%d Tarot!" % added
		"meteor":
			var added := 0
			for _i in range(2):
				var pid := str(GameData.PLANETS[rng.randi() % GameData.PLANETS.size()]["id"])
				if add_consumable(pid):
					added += 1
			return "Meteor Tag: +%d Planet!" % added
		"buffoon":
			var jid := _pick_joker_by_rarity("Common")
			if add_joker(jid):
				return "Buffoon Tag: Gained %s!" % GameData.get_joker(jid)["name"]
			return "Buffoon Tag: No Joker room!"
		"ethereal":
			var sid := str(GameData.SPECTRALS[rng.randi() % GameData.SPECTRALS.size()]["id"])
			if add_consumable(sid):
				return "Ethereal Tag: Gained %s!" % GameData.get_spectral(sid)["name"]
			return "Ethereal Tag: No Consumable room!"
		"orbital":
			var hid := str(GameData.HAND_TYPES[rng.randi() % 9]["id"])
			hand_levels[hid] = int(hand_levels.get(hid, 1)) + 3
			return "Orbital Tag: %s +3 Levels!" % GameData.get_hand_def(hid)["name"]
		_:
			active_tags.append(tag_id)
			return "%s queued!" % str(tdef.get("name", tag_id))

func _refill_board(target_count: int) -> void:
	while board.size() < target_count:
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break
			for dc in discard_pile:
				dc.face_down = false
				draw_pile.append(dc)
			discard_pile.clear()
			_shuffle_array(draw_pile)
		var c: CardModel = draw_pile.pop_back()
		_apply_draw_face_down(c)
		board.append(c)

func _apply_draw_face_down(c: CardModel) -> void:
	c.face_down = false
	if blind_idx == 2 and not boss_disabled:
		if current_boss_id == "the_house" and board.size() < 4:
			c.face_down = true
		elif current_boss_id == "the_wheel":
			var denom := 2 if has_joker("oops_all_6s") else 4
			if rng.randi() % denom == 0:
				c.face_down = true

func _refresh_board_debuffs() -> void:
	for c in board:
		c.debuffed = false
		if blind_idx == 2 and not boss_disabled:
			match current_boss_id:
				"the_crimson_curse":
					if c.color == 0 or c.enhancement == "wild":
						c.debuffed = true
				"the_emerald_curse":
					if c.color == 1 or c.enhancement == "wild":
						c.debuffed = true
				"the_violet_curse":
					if c.color == 2 or c.enhancement == "wild":
						c.debuffed = true
				"the_shard":
					if c.shape == 0 or c.enhancement == "wild":
						c.debuffed = true
				"the_stripe":
					if c.shading == 1 or c.enhancement == "wild":
						c.debuffed = true
				"verdant_leaf":
					if not sold_joker_this_blind:
						c.debuffed = true

func deal_extra_three() -> Dictionary:
	var sets := find_board_sets()
	if not sets.is_empty():
		return {"ok": false, "msg": "A valid Set is already on the board!"}
	if draw_pile.is_empty() and not discard_pile.is_empty():
		for dc in discard_pile:
			dc.face_down = false
			draw_pile.append(dc)
		discard_pile.clear()
		_shuffle_array(draw_pile)
	if draw_pile.is_empty():
		return {"ok": false, "msg": "No more cards in deck!"}
	var added := 0
	for _i in range(3):
		if draw_pile.is_empty():
			break
		var c: CardModel = draw_pile.pop_back()
		_apply_draw_face_down(c)
		board.append(c)
		added += 1
	_refresh_board_debuffs()
	save_run()
	return {"ok": true, "added": added}

func find_board_sets() -> Array:
	return CardModel.find_all_sets(board, has_joker("fuzzy_logic"), has_joker("smeared_ink"))

func preview_selection(indices: Array) -> Dictionary:
	var sel: Array = []
	for idx in indices:
		if idx >= 0 and idx < board.size():
			sel.append(board[idx])
	var res := CardModel.evaluate_selection(sel, has_joker("fuzzy_logic"), has_joker("smeared_ink"), has_joker("splash"))
	if bool(res["valid"]):
		var hid := str(res["hand_id"])
		var lvl := int(hand_levels.get(hid, 1))
		var hdef := GameData.get_hand_def(hid)
		var chips := int(hdef["base_chips"]) + (lvl - 1) * int(hdef["lvl_chips"])
		var mult := float(int(hdef["base_mult"]) + (lvl - 1) * int(hdef["lvl_mult"]))
		if blind_idx == 2 and not boss_disabled and current_boss_id == "the_flint":
			chips = maxi(1, int(floor(float(chips) * 0.5)))
			mult = maxf(1.0, floor(mult * 0.5))
		res["hand_name"] = str(hdef["name"])
		res["level"] = lvl
		res["chips"] = chips
		res["mult"] = mult
	return res

# =============================================================================
# DISCARD & PLAY SET SCORING PIPELINE
# =============================================================================

func discard_selected(indices: Array) -> Dictionary:
	if discards_left <= 0:
		return {"ok": false, "msg": "No discards remaining!"}
	if indices.is_empty() or indices.size() > 5:
		return {"ok": false, "msg": "Select 1 to 5 cards to discard."}

	discards_left -= 1
	var sorted := indices.duplicate()
	sorted.sort()
	sorted.reverse()

	var purple_tarots := 0
	for idx in sorted:
		if idx < 0 or idx >= board.size():
			continue
		var c: CardModel = board[idx]
		board.remove_at(idx)
		discard_pile.append(c)
		if not c.debuffed and c.seal == "purple":
			var tid := str(GameData.TAROTS[rng.randi() % GameData.TAROTS.size()]["id"])
			if add_consumable(tid):
				purple_tarots += 1

	# Scaling Jokers on discard
	for i in range(jokers.size()):
		var eff := get_effective_joker_id(i)
		if eff == "green_joker":
			jokers[i]["state"]["mult"] = maxi(0, int(jokers[i]["state"].get("mult", 0)) - 1)
		elif eff == "yorick":
			var rem := int(jokers[i]["state"].get("discards_rem", 15)) - indices.size()
			while rem <= 0:
				rem += 15
				jokers[i]["state"]["xmult"] = float(jokers[i]["state"].get("xmult", 1.0)) + 1.0
			jokers[i]["state"]["discards_rem"] = rem
		elif eff == "ramen":
			var rx := float(jokers[i]["state"].get("xmult", 2.0)) - 0.05 * float(indices.size())
			jokers[i]["state"]["xmult"] = maxf(1.0, rx)

	_refill_board(board_size)
	_refresh_board_debuffs()
	save_run()
	return {"ok": true, "purple_tarots": purple_tarots}

func play_selected(indices: Array) -> Dictionary:
	if hands_left <= 0:
		return {"ok": false, "msg": "No hands remaining!"}

	var sel: Array[CardModel] = []
	for idx in indices:
		if idx >= 0 and idx < board.size():
			sel.append(board[idx])

	var eval := CardModel.evaluate_selection(sel, has_joker("fuzzy_logic"), has_joker("smeared_ink"), has_joker("splash"))
	if not bool(eval["valid"]):
		return {"ok": false, "msg": "Invalid Set!"}

	var hid := str(eval["hand_id"])
	if blind_idx == 2 and not boss_disabled:
		if current_boss_id == "the_eye" and played_hand_types_this_round.has(hid):
			return {"ok": false, "msg": "The Eye: Cannot repeat %s this round!" % GameData.get_hand_def(hid)["name"]}
		if current_boss_id == "the_mouth" and first_hand_type_this_round != "" and hid != first_hand_type_this_round:
			return {"ok": false, "msg": "The Mouth: Only %s allowed this round!" % GameData.get_hand_def(first_hand_type_this_round)["name"]}

	hands_left -= 1
	total_sets_played += 1
	last_played_hand_id = hid
	if first_hand_type_this_round == "":
		first_hand_type_this_round = hid

	var is_first_hand_of_round := played_hand_types_this_round.is_empty()
	var already_played_this_round := played_hand_types_this_round.has(hid)
	played_hand_types_this_round.append(hid)

	var events: Array[Dictionary] = []

	# Boss: The Ox
	if blind_idx == 2 and not boss_disabled and current_boss_id == "the_ox":
		var most_id := _get_most_played_hand_id()
		if hid == most_id and int(hand_plays.get(hid, 0)) > 0:
			money = 0
			events.append({"type": "boss", "text": "The Ox: $0!"})

	# Boss: The Arm
	if blind_idx == 2 and not boss_disabled and current_boss_id == "the_arm":
		var cur_lvl := int(hand_levels.get(hid, 1))
		if cur_lvl > 1:
			hand_levels[hid] = cur_lvl - 1
			events.append({"type": "boss", "text": "The Arm: -1 Level!"})

	# Boss: The Tooth
	if blind_idx == 2 and not boss_disabled and current_boss_id == "the_tooth":
		var loss := sel.size()
		money -= loss
		if loss > 0:
			events.append({"type": "boss", "text": "The Tooth: -$%d" % loss})

	hand_plays[hid] = int(hand_plays.get(hid, 0)) + 1

	var lvl := int(hand_levels.get(hid, 1))
	var hdef := GameData.get_hand_def(hid)
	var chips := float(int(hdef["base_chips"]) + (lvl - 1) * int(hdef["lvl_chips"]))
	var mult := float(int(hdef["base_mult"]) + (lvl - 1) * int(hdef["lvl_mult"]))

	if blind_idx == 2 and not boss_disabled and current_boss_id == "the_flint":
		chips = maxf(1.0, floor(chips * 0.5))
		mult = maxf(1.0, floor(mult * 0.5))

	events.append({
		"type": "base",
		"hand_name": str(hdef["name"]),
		"level": lvl,
		"chips": chips,
		"mult": mult
	})

	# DNA Joker: duplicate leftmost scored card on first hand of round
	var scoring_cards: Array = eval["scoring_cards"]
	if is_first_hand_of_round and has_joker("dna") and not scoring_cards.is_empty():
		var copy_c: CardModel = scoring_cards[0].clone(_next_uid)
		_next_uid += 1
		full_deck.append(copy_c)
		draw_pile.append(copy_c)
		_notify_card_added()
		events.append({"type": "joker_note", "text": "DNA Copied!"})

	# Vagabond Joker: create Tarot if money <= $4
	if money <= 4 and has_joker("vagabond"):
		var tid := str(GameData.TAROTS[rng.randi() % GameData.TAROTS.size()]["id"])
		if add_consumable(tid):
			events.append({"type": "joker_note", "text": "Vagabond: +Tarot!"})

	# Pre-score scaling Jokers
	for i in range(jokers.size()):
		var eff := get_effective_joker_id(i)
		if eff == "green_joker":
			jokers[i]["state"]["mult"] = int(jokers[i]["state"].get("mult", 0)) + 1
		elif eff == "runner" and int(eval.get("diff_count", 0)) == 4:
			jokers[i]["state"]["chips"] = int(jokers[i]["state"].get("chips", 0)) + 15

	var prob_mult := 2 if has_joker("oops_all_6s") else 1
	var is_final_hand := (hands_left == 0)
	var first_3count_triggered := false
	var shattered_uids: Array[int] = []

	# Score each card + retriggers
	for s_idx in range(scoring_cards.size()):
		var card: CardModel = scoring_cards[s_idx]
		var card_board_idx := board.find(card)
		var triggers := 1
		if not card.debuffed and card.seal == "red":
			triggers += 1
		for ji in range(jokers.size()):
			var eff := get_effective_joker_id(ji)
			if eff == "hanging_chad" and s_idx == 0:
				triggers += 2
			elif eff == "hack" and card.count == 1 and card.enhancement != "stone":
				triggers += 1
			elif eff == "sock_buskin" and card.count == 3 and card.enhancement != "stone":
				triggers += 1
			elif eff == "dusk" and is_final_hand:
				triggers += 1

		for trig in range(triggers):
			if card.debuffed:
				events.append({"type": "card", "board_idx": card_board_idx, "text": "DEBUFFED", "chips": chips, "mult": mult, "is_retrigger": trig > 0})
				continue

			# Vampire check (only on first trigger)
			if trig == 0 and card.enhancement != "none" and has_joker("vampire"):
				card.enhancement = "none"
				for ji in range(jokers.size()):
					if get_effective_joker_id(ji) == "vampire":
						jokers[ji]["state"]["xmult"] = float(jokers[ji]["state"].get("xmult", 1.0)) + 0.1

			var c_add := float(card.base_chips())
			chips += c_add
			var pop_parts: Array[String] = ["+%d" % int(c_add)]

			# Enhancement
			match card.enhancement:
				"bonus":
					chips += 30.0
					pop_parts.append("+30C")
				"mult":
					mult += 4.0
					pop_parts.append("+4M")
				"glass":
					mult *= 2.0
					pop_parts.append("X2M")
				"steel":
					mult *= 1.5
					pop_parts.append("X1.5M")
				"lucky":
					var lucky_hit := false
					if rng.randi() % 4 < prob_mult:
						mult += 20.0
						pop_parts.append("+20M")
						lucky_hit = true
					if rng.randi() % 10 < prob_mult:
						money += 20
						total_money_earned += 20
						pop_parts.append("+$20")
						lucky_hit = true
					if lucky_hit:
						for ji in range(jokers.size()):
							if get_effective_joker_id(ji) == "lucky_cat":
								jokers[ji]["state"]["xmult"] = float(jokers[ji]["state"].get("xmult", 1.0)) + 0.25

			# Edition
			match card.edition:
				"foil":
					chips += 50.0
					pop_parts.append("+50C")
				"holo":
					mult += 10.0
					pop_parts.append("+10M")
				"poly":
					mult *= 1.5
					pop_parts.append("X1.5M")

			# Gold Seal
			if card.seal == "gold":
				money += 3
				total_money_earned += 3
				pop_parts.append("+$3")

			# Card-triggered Jokers
			for ji in range(jokers.size()):
				var eff := get_effective_joker_id(ji)
				if eff == "":
					continue
				match eff:
					"crimson_joker":
						if card.color == 0 or card.enhancement == "wild":
							mult += 3.0
							pop_parts.append("+3M")
					"emerald_joker":
						if card.color == 1 or card.enhancement == "wild":
							mult += 3.0
							pop_parts.append("+3M")
					"violet_joker":
						if card.color == 2 or card.enhancement == "wild":
							mult += 3.0
							pop_parts.append("+3M")
					"diamond_baron":
						if card.shape == 0 or card.enhancement == "wild":
							chips += 40.0
							pop_parts.append("+40C")
					"oval_orbit":
						if card.shape == 1 or card.enhancement == "wild":
							chips += 40.0
							pop_parts.append("+40C")
					"squiggle_dance":
						if card.shape == 2 or card.enhancement == "wild":
							chips += 40.0
							pop_parts.append("+40C")
					"solid_gold":
						if card.shading == 0 or card.enhancement == "wild":
							mult += 4.0
							pop_parts.append("+4M")
					"zebra_stripes":
						if card.shading == 1 or card.enhancement == "wild":
							mult += 4.0
							pop_parts.append("+4M")
					"hollow_echo":
						if card.shading == 2 or card.enhancement == "wild":
							mult += 4.0
							pop_parts.append("+4M")
					"rule_of_one":
						if card.count == 1 and card.enhancement != "stone":
							chips += 50.0
							pop_parts.append("+50C")
					"double_vision":
						if card.count == 2 and card.enhancement != "stone":
							mult += 5.0
							pop_parts.append("+5M")
					"trinity":
						if card.count == 3 and card.enhancement != "stone":
							mult += 6.0
							pop_parts.append("+6M")
					"prism_lens":
						if card.enhancement == "wild":
							mult *= 1.5
							pop_parts.append("X1.5M")
					"photograph":
						if card.count == 3 and card.enhancement != "stone" and not first_3count_triggered:
							first_3count_triggered = true
							mult *= 2.0
							pop_parts.append("X2M")
					"wee_joker":
						if card.count == 1 and card.enhancement != "stone":
							jokers[ji]["state"]["chips"] = int(jokers[ji]["state"].get("chips", 0)) + 12
					"triboulet":
						if card.count == 3 and card.shading == 0 and card.enhancement != "stone":
							mult *= 2.0
							pop_parts.append("X2M")

			events.append({
				"type": "card",
				"board_idx": card_board_idx,
				"text": " ".join(pop_parts),
				"chips": chips,
				"mult": mult,
				"is_retrigger": trig > 0
			})

		# Glass shatter check once per scored Glass card
		if not card.debuffed and card.enhancement == "glass":
			if rng.randi() % 4 < prob_mult:
				shattered_uids.append(card.uid)
				for ji in range(jokers.size()):
					if get_effective_joker_id(ji) == "glass_joker":
						jokers[ji]["state"]["xmult"] = float(jokers[ji]["state"].get("xmult", 1.0)) + 0.75
					elif get_effective_joker_id(ji) == "canio":
						jokers[ji]["state"]["xmult"] = float(jokers[ji]["state"].get("xmult", 1.0)) + 1.0
				events.append({"type": "shatter", "board_idx": card_board_idx, "text": "SHATTER!"})

	# Held-on-board Steel cards (+ Mime retriggers)
	var mime_count := 0
	for ji in range(jokers.size()):
		if get_effective_joker_id(ji) == "mime":
			mime_count += 1
	for bi in range(board.size()):
		var hc: CardModel = board[bi]
		if scoring_cards.has(hc) or hc.debuffed:
			continue
		if hc.enhancement == "steel":
			for _m in range(1 + mime_count):
				mult *= 1.5
				events.append({
					"type": "held_card",
					"board_idx": bi,
					"text": "X1.5M",
					"chips": chips,
					"mult": mult
				})

	# Observatory Voucher: held Planets matching played Set type give X1.5 Mult
	if has_voucher("observatory"):
		for c in consumables:
			var pdef := GameData.get_planet(str(c["id"]))
			if not pdef.is_empty() and str(pdef.get("hand_id", "")) == hid:
				mult *= 1.5
				events.append({"type": "joker_note", "text": "Observatory X1.5M"})

	# Jokers independent scoring phase (left to right!)
	for ji in range(jokers.size()):
		if not is_joker_active(ji):
			continue
		var eff := get_effective_joker_id(ji)
		var j_ed := str(jokers[ji].get("edition", "none"))
		var j_pops: Array[String] = []

		match eff:
			"joker":
				mult += 4.0
				j_pops.append("+4M")
			"minimalist":
				if hid == "triple_match":
					mult += 15.0
					j_pops.append("+15M")
			"symmetry":
				if hid == "dual_match":
					chips += 60.0
					mult += 12.0
					j_pops.append("+60C +12M")
			"green_joker":
				var gm := int(jokers[ji]["state"].get("mult", 0))
				if gm > 0:
					mult += float(gm)
					j_pops.append("+%dM" % gm)
			"supernova":
				var plays := int(hand_plays.get(hid, 0))
				if plays > 0:
					mult += float(plays)
					j_pops.append("+%dM" % plays)
			"red_card":
				var rm := int(jokers[ji]["state"].get("mult", 0))
				if rm > 0:
					mult += float(rm)
					j_pops.append("+%dM" % rm)
			"flash_card":
				var fm := int(jokers[ji]["state"].get("mult", 0))
				if fm > 0:
					mult += float(fm)
					j_pops.append("+%dM" % fm)
			"runner":
				var rc := int(jokers[ji]["state"].get("chips", 0))
				if rc > 0:
					chips += float(rc)
					j_pops.append("+%dC" % rc)
			"wee_joker":
				var wc := int(jokers[ji]["state"].get("chips", 0))
				if wc > 0:
					chips += float(wc)
					j_pops.append("+%dC" % wc)
			"spectrum_master":
				if int(eval.get("diff_count", 0)) >= 3:
					mult *= 2.0
					j_pops.append("X2M")
			"monochrome":
				if hid == "chromatic_trio":
					mult *= 2.5
					j_pops.append("X2.5M")
			"chaos_theory":
				if hid == "pure_chaos":
					mult *= 3.0
					j_pops.append("X3M")
			"clone_lab":
				if hid == "clone_set":
					mult *= 4.0
					j_pops.append("X4M")
			"acrobat":
				if is_final_hand:
					mult *= 3.0
					j_pops.append("X3M")
			"card_sharp":
				if already_played_this_round:
					mult *= 3.0
					j_pops.append("X3M")
			"constellation":
				var cx := float(jokers[ji]["state"].get("xmult", 1.0))
				if cx > 1.0:
					mult *= cx
					j_pops.append("X%.2fM" % cx)
			"hologram":
				var hx := float(jokers[ji]["state"].get("xmult", 1.0))
				if hx > 1.0:
					mult *= hx
					j_pops.append("X%.2fM" % hx)
			"lucky_cat":
				var lx := float(jokers[ji]["state"].get("xmult", 1.0))
				if lx > 1.0:
					mult *= lx
					j_pops.append("X%.2fM" % lx)
			"glass_joker":
				var gx := float(jokers[ji]["state"].get("xmult", 1.0))
				if gx > 1.0:
					mult *= gx
					j_pops.append("X%.2fM" % gx)
			"steel_joker":
				var sc := 0
				for fc in full_deck:
					if fc.enhancement == "steel":
						sc += 1
				var sx := 1.0 + float(sc) * 0.2
				if sx > 1.0:
					mult *= sx
					j_pops.append("X%.1fM" % sx)
			"vampire":
				var vx := float(jokers[ji]["state"].get("xmult", 1.0))
				if vx > 1.0:
					mult *= vx
					j_pops.append("X%.1fM" % vx)
			"canio":
				var cnx := float(jokers[ji]["state"].get("xmult", 1.0))
				if cnx > 1.0:
					mult *= cnx
					j_pops.append("X%.1fM" % cnx)
			"yorick":
				var yx := float(jokers[ji]["state"].get("xmult", 1.0))
				if yx > 1.0:
					mult *= yx
					j_pops.append("X%.1fM" % yx)
			"popcorn":
				var pm := int(jokers[ji]["state"].get("mult", 20))
				if pm > 0:
					mult += float(pm)
					j_pops.append("+%dM" % pm)
			"abstract":
				var am := jokers.size() * 3
				if am > 0:
					mult += float(am)
					j_pops.append("+%dM" % am)
			"loyalty_card":
				var lrem := int(jokers[ji]["state"].get("rem", 5)) - 1
				if lrem <= 0:
					jokers[ji]["state"]["rem"] = 5
					mult *= 4.0
					j_pops.append("X4M")
				else:
					jokers[ji]["state"]["rem"] = lrem
			"ramen":
				var rxm := float(jokers[ji]["state"].get("xmult", 2.0))
				if rxm > 1.0:
					mult *= rxm
					j_pops.append("X%.2fM" % rxm)
			"campfire":
				var cfx := float(jokers[ji]["state"].get("xmult", 1.0))
				if cfx > 1.0:
					mult *= cfx
					j_pops.append("X%.2fM" % cfx)
			"fortuna":
				var ftx := float(jokers[ji]["state"].get("xmult", 1.0))
				if ftx > 1.0:
					mult *= ftx
					j_pops.append("X%.1fM" % ftx)

		# Joker's own Edition
		match j_ed:
			"foil":
				chips += 50.0
				j_pops.append("+50C")
			"holo":
				mult += 10.0
				j_pops.append("+10M")
			"poly":
				mult *= 1.5
				j_pops.append("X1.5M")

		if not j_pops.is_empty():
			events.append({
				"type": "joker",
				"joker_idx": ji,
				"text": " ".join(j_pops),
				"chips": chips,
				"mult": mult
			})

	# Plasma Deck: balance Chips & Mult!
	if deck_id == "plasma":
		var avg := (chips + mult) * 0.5
		chips = avg
		mult = avg
		events.append({
			"type": "plasma_balance",
			"chips": chips,
			"mult": mult,
			"text": "BALANCED!"
		})

	var hand_total := floor(chips * mult)
	round_score += hand_total
	if hand_total > best_hand_score:
		best_hand_score = hand_total

	# Remove played cards from board (shattered ones are destroyed from full_deck!)
	var rem_indices: Array[int] = []
	for c in sel:
		var bi := board.find(c)
		if bi >= 0:
			rem_indices.append(bi)
	rem_indices.sort()
	rem_indices.reverse()
	for bi in rem_indices:
		var c: CardModel = board[bi]
		board.remove_at(bi)
		if shattered_uids.has(c.uid):
			full_deck.erase(c)
		else:
			discard_pile.append(c)

	# Boss: The Hook discards 2 extra random cards from board
	if blind_idx == 2 and not boss_disabled and current_boss_id == "the_hook":
		for _h in range(2):
			if not board.is_empty():
				var ridx := rng.randi() % board.size()
				var dc: CardModel = board[ridx]
				board.remove_at(ridx)
				discard_pile.append(dc)

	# Boss: Crimson Heart picks a new random disabled Joker
	if blind_idx == 2 and not boss_disabled and current_boss_id == "crimson_heart" and not jokers.is_empty():
		crimson_disabled_joker_idx = rng.randi() % jokers.size()

	var won := round_score >= blind_target
	var lost := (not won) and (hands_left <= 0)

	if not won and not lost:
		_refill_board(board_size)
		_refresh_board_debuffs()
	elif won:
		_trigger_end_of_round_effects()

	if lost:
		phase = "gameover"

	save_run()
	return {
		"ok": true,
		"hand_id": hid,
		"hand_name": str(hdef["name"]),
		"final_score": hand_total,
		"chips": chips,
		"mult": mult,
		"won": won,
		"lost": lost,
		"events": events,
	}

func _trigger_end_of_round_effects() -> void:
	var mime_count := 0
	for ji in range(jokers.size()):
		if get_effective_joker_id(ji) == "mime":
			mime_count += 1

	# Held Gold cards & Blue Seals on board
	for c in board:
		if c.debuffed:
			continue
		if c.enhancement == "gold":
			for _m in range(1 + mime_count):
				money += 3
				total_money_earned += 3
		if c.seal == "blue" and last_played_hand_id != "":
			var hdef := GameData.get_hand_def(last_played_hand_id)
			var pid := str(hdef.get("planet", "pluto"))
			for _m in range(1 + mime_count):
				add_consumable(pid)

	# Perishable, Egg, Popcorn, Invisible Joker, Campfire & Rental Jokers
	var to_drop: Array[Dictionary] = []
	for j in jokers:
		j["face_down"] = false
		if str(j["id"]) == "egg":
			j["sell_bonus"] = int(j.get("sell_bonus", 0)) + 3
		elif str(j["id"]) == "popcorn":
			var pm := int(j["state"].get("mult", 20)) - 4
			j["state"]["mult"] = pm
			if pm <= 0:
				to_drop.append(j)
		elif str(j["id"]) == "invisible_joker":
			j["state"]["rounds"] = mini(2, int(j["state"].get("rounds", 0)) + 1)
		elif str(j["id"]) == "campfire" and blind_idx == 2:
			j["state"]["xmult"] = 1.0
		if bool(j.get("perishable", false)) and int(j.get("perishable_left", 0)) > 0:
			j["perishable_left"] = int(j["perishable_left"]) - 1
		if bool(j.get("rental", false)):
			money -= 3
	for dj in to_drop:
		jokers.erase(dj)

	if blind_idx == 2 and deck_id == "anaglyph":
		_grant_skip_tag(_pick_random_tag())

	pending_cashout = compute_cashout()
	phase = "cashout"

func compute_cashout() -> Dictionary:
	var items: Array[Dictionary] = []
	var total := 0

	var blind_reward := 3
	if blind_idx == 0:
		blind_reward = 0 if stake_idx >= 1 else 3 # Red Stake: Small Blind $0
	elif blind_idx == 1:
		blind_reward = 4
	else:
		blind_reward = 5
	items.append({"label": "Blind Reward", "amount": blind_reward})
	total += blind_reward

	if deck_id == "green":
		var h_cash := hands_left * 2
		var d_cash := discards_left * 1
		if h_cash > 0:
			items.append({"label": "Remaining Hands (%d x $2)" % hands_left, "amount": h_cash})
			total += h_cash
		if d_cash > 0:
			items.append({"label": "Remaining Discards (%d x $1)" % discards_left, "amount": d_cash})
			total += d_cash
	else:
		if hands_left > 0:
			items.append({"label": "Remaining Hands (%d x $1)" % hands_left, "amount": hands_left})
			total += hands_left
		var int_cap := 8 if deck_id == "gilded" else 5
		if has_voucher("seed_money"):
			int_cap += 5
		if has_voucher("money_tree"):
			int_cap += 10
		var per_5 := 1
		for ji in range(jokers.size()):
			if get_effective_joker_id(ji) == "to_the_moon":
				per_5 += 1
		var interest := mini(int_cap, int(floor(float(maxi(0, money)) / 5.0))) * per_5
		if interest > 0:
			items.append({"label": "Interest", "amount": interest})
			total += interest

	for ji in range(jokers.size()):
		var eff := get_effective_joker_id(ji)
		if eff == "golden_joker":
			items.append({"label": "Golden Joker", "amount": 4})
			total += 4
		elif eff == "rocket":
			var rp := int(jokers[ji]["state"].get("payout", 1))
			if blind_idx == 2:
				rp += 2
				jokers[ji]["state"]["payout"] = rp
			items.append({"label": "Rocket", "amount": rp})
			total += rp

	if blind_idx == 2 and active_tags.has("investment"):
		active_tags.erase("investment")
		items.append({"label": "Investment Tag", "amount": 25})
		total += 25

	return {"items": items, "total": total}

func collect_cashout() -> void:
	var tot := int(pending_cashout.get("total", 0))
	money += tot
	total_money_earned += tot
	pending_cashout.clear()

	if blind_idx == 2 and ante == 8 and not endless_mode:
		phase = "victory"
		save_run()
		return

	_advance_after_blind()

func continue_endless() -> void:
	endless_mode = true
	_advance_after_blind()

func _advance_after_blind() -> void:
	if blind_idx == 2:
		ante += 1
		blind_idx = 0
		_setup_ante_blinds()
	else:
		blind_idx += 1
		_update_blind_target()
	enter_shop()

# =============================================================================
# SHOP & BOOSTER PACKS
# =============================================================================

func enter_shop() -> void:
	phase = "shop"
	free_rerolls_left = 0
	for ji in range(jokers.size()):
		if get_effective_joker_id(ji) == "chaos_clown":
			free_rerolls_left += 1
	reroll_cost = 0 if active_tags.has("d6") else _base_reroll_cost()
	if active_tags.has("d6"):
		active_tags.erase("d6")
	_populate_shop_items()
	_populate_shop_voucher()
	_populate_shop_packs()
	save_run()

func _base_reroll_cost() -> int:
	var c := 5
	if has_voucher("reroll_surplus"):
		c -= 2
	if has_voucher("reroll_glut"):
		c -= 2
	if has_joker("fortuna"):
		c -= 2
	return maxi(1, c)

func _shop_discount_mult() -> float:
	if has_voucher("liquidation"):
		return 0.50
	if has_voucher("clearance_sale"):
		return 0.75
	return 1.0

func _apply_discount(base_cost: int) -> int:
	if active_tags.has("coupon"):
		return 0
	return maxi(1, int(floor(float(base_cost) * _shop_discount_mult())))

func _shop_slot_count() -> int:
	var n := 2
	if has_voucher("overstock"):
		n += 1
	if has_voucher("overstock_plus"):
		n += 1
	return n

func _populate_shop_items() -> void:
	shop_items.clear()
	var slots := _shop_slot_count()
	var start_i := 0
	if not locked_shop_item.is_empty():
		var locked_copy := locked_shop_item.duplicate(true)
		locked_copy["locked"] = true
		locked_copy["sold"] = false
		shop_items.append(locked_copy)
		start_i = 1
	for s_i in range(start_i, slots):
		var item := _roll_shop_card()
		# Check Skip Tag modifiers on first unlocked Joker slot
		if s_i == start_i and item["kind"] == "joker":
			for tag in ["uncommon", "rare", "foil", "holo", "poly", "negative"]:
				if active_tags.has(tag):
					active_tags.erase(tag)
					if tag == "uncommon":
						item["id"] = _pick_joker_by_rarity("Uncommon")
					elif tag == "rare":
						item["id"] = _pick_joker_by_rarity("Rare")
					else:
						item["edition"] = tag
					item["cost"] = 0
					break
		shop_items.append(item)

func toggle_lock_shop_item(idx: int) -> Dictionary:
	if idx < 0 or idx >= shop_items.size():
		return {"ok": false, "msg": "Invalid item."}
	var item := shop_items[idx]
	if bool(item.get("sold", false)):
		return {"ok": false, "msg": "Already sold."}
	if bool(item.get("locked", false)):
		item["locked"] = false
		locked_shop_item.clear()
		save_run()
		return {"ok": true, "locked": false, "msg": "Unlocked shop card."}
	for si in shop_items:
		si["locked"] = false
	item["locked"] = true
	locked_shop_item = item.duplicate(true)
	save_run()
	return {"ok": true, "locked": true, "msg": "Locked card for next shops!"}

func _roll_shop_card() -> Dictionary:
	var r := rng.randf()
	var ghost_spec := 0.08 if deck_id == "ghost" else 0.0
	if r < 0.70 - ghost_spec:
		var rar_r := rng.randf()
		var rar := "Common"
		if rar_r > 0.94:
			rar = "Rare"
		elif rar_r > 0.70:
			rar = "Uncommon"
		var jid := _pick_joker_by_rarity(rar)
		var jdef := GameData.get_joker(jid)
		var ed := _roll_edition(true)
		var cost := _apply_discount(int(jdef["cost"]) + int(GameData.EDITIONS[ed]["cost_add"]))
		var eternal := (stake_idx >= 3 and rng.randf() < 0.25)
		var perishable := (stake_idx >= 6 and not eternal and rng.randf() < 0.25)
		var rental := (stake_idx >= 7 and rng.randf() < 0.25)
		return {
			"kind": "joker", "id": jid, "edition": ed, "cost": cost,
			"eternal": eternal, "perishable": perishable, "rental": rental, "sold": false
		}
	elif r < 0.85 - ghost_spec:
		var tid := str(GameData.TAROTS[rng.randi() % GameData.TAROTS.size()]["id"])
		return {"kind": "consumable", "id": tid, "edition": "none", "cost": _apply_discount(3), "sold": false}
	elif r < 1.0 - ghost_spec:
		var pid := str(GameData.PLANETS[rng.randi() % GameData.PLANETS.size()]["id"])
		return {"kind": "consumable", "id": pid, "edition": "none", "cost": _apply_discount(3), "sold": false}
	else:
		var sid := str(GameData.SPECTRALS[rng.randi() % GameData.SPECTRALS.size()]["id"])
		return {"kind": "consumable", "id": sid, "edition": "none", "cost": _apply_discount(4), "sold": false}

func _populate_shop_voucher() -> void:
	var avail: Array[String] = []
	for v in GameData.VOUCHERS:
		var vid := str(v["id"])
		var req := str(v["req"])
		if not has_voucher(vid) and (req == "" or has_voucher(req)):
			avail.append(vid)
	shop_voucher_id = avail[rng.randi() % avail.size()] if not avail.is_empty() else ""

func _populate_shop_packs() -> void:
	shop_packs.clear()
	for _i in range(2):
		var pk: Dictionary = GameData.BOOSTER_PACKS[rng.randi() % GameData.BOOSTER_PACKS.size()]
		shop_packs.append({
			"id": str(pk["id"]),
			"cost": _apply_discount(int(pk["cost"])),
			"opened": false
		})

func reroll_shop() -> Dictionary:
	var cost := 0 if free_rerolls_left > 0 else reroll_cost
	if not can_afford(cost):
		return {"ok": false, "msg": "Not enough money!"}
	money -= cost
	if free_rerolls_left > 0:
		free_rerolls_left -= 1
	else:
		reroll_cost += 1
	for ji in range(jokers.size()):
		if get_effective_joker_id(ji) == "flash_card":
			jokers[ji]["state"]["mult"] = int(jokers[ji]["state"].get("mult", 0)) + 2
	_populate_shop_items()
	save_run()
	return {"ok": true}

func _notify_fortuna_buy() -> void:
	for ji in range(jokers.size()):
		if get_effective_joker_id(ji) == "fortuna":
			jokers[ji]["state"]["xmult"] = float(jokers[ji]["state"].get("xmult", 1.0)) + 0.2

func can_buy_and_use(item: Dictionary) -> bool:
	if str(item.get("kind", "")) != "consumable":
		return false
	var cid := str(item.get("id", ""))
	if cid == "fool":
		return last_consumable_id != ""
	var cdef := GameData.get_consumable(cid)
	return int(cdef.get("min_sel", 0)) == 0

func buy_and_use_shop_item(idx: int) -> Dictionary:
	if idx < 0 or idx >= shop_items.size():
		return {"ok": false, "msg": "Invalid item."}
	var item := shop_items[idx]
	if bool(item.get("sold", false)):
		return {"ok": false, "msg": "Already sold."}
	if not can_buy_and_use(item):
		return {"ok": false, "msg": "Cannot use immediately."}
	var cost := int(item["cost"])
	if not can_afford(cost):
		return {"ok": false, "msg": "Need $%d!" % cost}
	var res := _apply_consumable_effect(str(item["id"]), [])
	if not bool(res.get("ok", false)):
		return res
	money -= cost
	item["sold"] = true
	if bool(item.get("locked", false)):
		locked_shop_item.clear()
	_notify_fortuna_buy()
	save_run()
	return res

func buy_shop_item(idx: int) -> Dictionary:
	if idx < 0 or idx >= shop_items.size():
		return {"ok": false, "msg": "Invalid item."}
	var item := shop_items[idx]
	if bool(item.get("sold", false)):
		return {"ok": false, "msg": "Already sold."}
	var cost := int(item["cost"])
	if not can_afford(cost):
		return {"ok": false, "msg": "Need $%d!" % cost}

	if item["kind"] == "joker":
		if not add_joker(str(item["id"]), str(item.get("edition", "none")), bool(item.get("eternal", false)), bool(item.get("perishable", false)), bool(item.get("rental", false))):
			return {"ok": false, "msg": "Joker slots full!"}
	else:
		if not add_consumable(str(item["id"]), str(item.get("edition", "none"))):
			return {"ok": false, "msg": "Consumable slots full!"}

	money -= cost
	item["sold"] = true
	if bool(item.get("locked", false)):
		locked_shop_item.clear()
	_notify_fortuna_buy()
	save_run()
	return {"ok": true}

func buy_voucher() -> Dictionary:
	if shop_voucher_id == "":
		return {"ok": false, "msg": "No voucher available."}
	var vdef := GameData.get_voucher(shop_voucher_id)
	var cost := _apply_discount(int(vdef.get("cost", 10)))
	if not can_afford(cost):
		return {"ok": false, "msg": "Need $%d!" % cost}
	money -= cost
	vouchers.append(shop_voucher_id)
	if shop_voucher_id == "crystal_ball":
		consumable_slots += 1
	elif shop_voucher_id == "antimatter":
		joker_slots += 1
	shop_voucher_id = ""
	_notify_fortuna_buy()
	save_run()
	return {"ok": true}

func buy_pack(idx: int) -> Dictionary:
	if idx < 0 or idx >= shop_packs.size():
		return {"ok": false, "msg": "Invalid pack."}
	var pk_entry := shop_packs[idx]
	if bool(pk_entry.get("opened", false)):
		return {"ok": false, "msg": "Pack already opened."}
	var cost := int(pk_entry["cost"])
	if not can_afford(cost):
		return {"ok": false, "msg": "Need $%d!" % cost}
	money -= cost
	pk_entry["opened"] = true
	_notify_fortuna_buy()
	_open_pack(str(pk_entry["id"]))
	save_run()
	return {"ok": true}

func _open_pack(pack_id: String) -> void:
	var pdef := GameData.get_pack(pack_id)
	active_pack = pdef
	pack_picks_left = int(pdef.get("picks", 1))
	pack_choices.clear()
	pack_sample_cards.clear()
	phase = "pack"
	var kind := str(pdef.get("kind", "arcana"))
	if (kind == "arcana" or kind == "spectral") and not full_deck.is_empty():
		var pool := full_deck.duplicate()
		_shuffle_array(pool)
		for k in range(mini(6, pool.size())):
			pack_sample_cards.append(pool[k])
	var cnt := int(pdef.get("choices", 3))

	for i in range(cnt):
		match kind:
			"arcana":
				if has_voucher("omen_globe") and rng.randf() < 0.22:
					var sid := str(GameData.SPECTRALS[rng.randi() % GameData.SPECTRALS.size()]["id"])
					pack_choices.append({"kind": "consumable", "id": sid, "picked": false})
				else:
					var tid := str(GameData.TAROTS[rng.randi() % GameData.TAROTS.size()]["id"])
					pack_choices.append({"kind": "consumable", "id": tid, "picked": false})
			"celestial":
				if i == 0 and has_voucher("telescope"):
					var mpid := str(GameData.get_hand_def(_get_most_played_hand_id()).get("planet", "mercury"))
					pack_choices.append({"kind": "consumable", "id": mpid, "picked": false})
				else:
					var pid := str(GameData.PLANETS[rng.randi() % GameData.PLANETS.size()]["id"])
					pack_choices.append({"kind": "consumable", "id": pid, "picked": false})
			"spectral":
				var sid2 := str(GameData.SPECTRALS[rng.randi() % GameData.SPECTRALS.size()]["id"])
				pack_choices.append({"kind": "consumable", "id": sid2, "picked": false})
			"buffoon":
				var rar := "Rare" if rng.randf() < 0.10 else ("Uncommon" if rng.randf() < 0.35 else "Common")
				var jid := _pick_joker_by_rarity(rar)
				pack_choices.append({"kind": "joker", "id": jid, "edition": _roll_edition(true), "picked": false})
			"standard":
				var card := _make_card((rng.randi() % 3) + 1, rng.randi() % 3, rng.randi() % 3, rng.randi() % 3)
				if rng.randf() < 0.40:
					var enhs := ["bonus", "mult", "wild", "glass", "steel", "stone", "gold", "lucky"]
					card.enhancement = enhs[rng.randi() % enhs.size()]
				card.edition = _roll_edition(false)
				if rng.randf() < 0.18:
					var seals := ["red", "blue", "gold", "purple"]
					card.seal = seals[rng.randi() % seals.size()]
				pack_choices.append({"kind": "playing", "card": card, "picked": false})

func move_pack_sample_card(idx: int, delta: int) -> bool:
	var n := idx + delta
	if idx < 0 or idx >= pack_sample_cards.size() or n < 0 or n >= pack_sample_cards.size():
		return false
	var tmp := pack_sample_cards[idx]
	pack_sample_cards[idx] = pack_sample_cards[n]
	pack_sample_cards[n] = tmp
	return true

func use_pack_consumable_now(choice_idx: int, sample_indices: Array) -> Dictionary:
	if choice_idx < 0 or choice_idx >= pack_choices.size() or pack_picks_left <= 0:
		return {"ok": false, "msg": "Cannot use."}
	var ch := pack_choices[choice_idx]
	if bool(ch.get("picked", false)) or ch["kind"] != "consumable":
		return {"ok": false, "msg": "Not a consumable."}
	var cid := str(ch["id"])
	var res := _apply_consumable_effect(cid, sample_indices, pack_sample_cards)
	if not bool(res.get("ok", false)):
		return res
	ch["picked"] = true
	pack_picks_left -= 1
	if pack_picks_left <= 0:
		pack_sample_cards.clear()
		phase = "shop"
	save_run()
	return res

func pick_pack_choice(idx: int) -> Dictionary:
	if idx < 0 or idx >= pack_choices.size() or pack_picks_left <= 0:
		return {"ok": false, "msg": "Cannot pick."}
	var ch := pack_choices[idx]
	if bool(ch.get("picked", false)):
		return {"ok": false, "msg": "Already picked."}

	var msg := ""
	if ch["kind"] == "joker":
		if not add_joker(str(ch["id"]), str(ch.get("edition", "none"))):
			return {"ok": false, "msg": "Joker slots full!"}
		msg = "Added %s!" % GameData.get_joker(str(ch["id"]))["name"]
	elif ch["kind"] == "playing":
		var c: CardModel = ch["card"]
		full_deck.append(c)
		_notify_card_added()
		msg = "Added %s to deck!" % c.short_name()
	else:
		var cid := str(ch["id"])
		var cdef := GameData.get_consumable(cid)
		if int(cdef.get("min_sel", 0)) == 0:
			var res := _apply_consumable_effect(cid, [])
			if not bool(res["ok"]):
				return res
			msg = str(res["msg"])
		else:
			if not add_consumable(cid):
				return {"ok": false, "msg": "Consumable slots full!"}
			msg = "Stored %s in Consumables!" % str(cdef["name"])

	ch["picked"] = true
	pack_picks_left -= 1
	if pack_picks_left <= 0:
		pack_sample_cards.clear()
		phase = "shop"
	save_run()
	return {"ok": true, "msg": msg}

func skip_pack() -> void:
	for ji in range(jokers.size()):
		if get_effective_joker_id(ji) == "red_card":
			jokers[ji]["state"]["mult"] = int(jokers[ji]["state"].get("mult", 0)) + 3
	pack_sample_cards.clear()
	phase = "shop"
	save_run()

func leave_shop() -> void:
	active_tags.erase("coupon")
	# Perkeo: create Negative copy of 1 random consumable when leaving shop
	if has_joker("perkeo") and not consumables.is_empty():
		var rc := consumables[rng.randi() % consumables.size()]
		consumables.append({"id": str(rc["id"]), "edition": "negative"})
	phase = "blind_select"
	save_run()

# =============================================================================
# CONSUMABLES (TAROTS, PLANETS, SPECTRALS) & SELLING
# =============================================================================

func use_consumable(idx: int, selected_board_indices: Array) -> Dictionary:
	if idx < 0 or idx >= consumables.size():
		return {"ok": false, "msg": "Invalid consumable."}
	var cid := str(consumables[idx]["id"])
	var res := _apply_consumable_effect(cid, selected_board_indices)
	if bool(res["ok"]):
		consumables.remove_at(idx)
		save_run()
	return res

func _apply_consumable_effect(cid: String, sel_indices: Array, target_pool: Array = []) -> Dictionary:
	var cdef := GameData.get_consumable(cid)
	if cdef.is_empty():
		return {"ok": false, "msg": "Unknown consumable."}

	var pool: Array = target_pool if not target_pool.is_empty() else board
	var ctype := str(cdef.get("type", ""))
	var min_sel := int(cdef.get("min_sel", 0))
	var max_sel := int(cdef.get("max_sel", 0))
	if min_sel > 0 and (sel_indices.size() < min_sel or sel_indices.size() > max_sel):
		return {"ok": false, "msg": "Select %d to %d cards first!" % [min_sel, max_sel]}

	var sel_cards: Array[CardModel] = []
	for bi in sel_indices:
		if bi >= 0 and bi < pool.size():
			sel_cards.append(pool[bi])

	if ctype == "planet":
		var hid := str(cdef["hand_id"])
		hand_levels[hid] = int(hand_levels.get(hid, 1)) + 1
		last_consumable_id = cid
		for ji in range(jokers.size()):
			if get_effective_joker_id(ji) == "constellation":
				jokers[ji]["state"]["xmult"] = float(jokers[ji]["state"].get("xmult", 1.0)) + 0.1
		return {"ok": true, "msg": "%s leveled up to Lv.%d!" % [GameData.get_hand_def(hid)["name"], hand_levels[hid]]}

	if cid != "fool" and (ctype == "tarot" or ctype == "planet"):
		last_consumable_id = cid

	match cid:
		"fool":
			if last_consumable_id == "":
				return {"ok": false, "msg": "No Tarot or Planet used yet!"}
			if not add_consumable(last_consumable_id):
				return {"ok": false, "msg": "Consumable slots full!"}
			return {"ok": true, "msg": "Created %s!" % GameData.get_consumable(last_consumable_id)["name"]}
		"magician":
			for c in sel_cards: c.enhancement = "lucky"
			return {"ok": true, "msg": "Enhanced to Lucky!"}
		"empress":
			for c in sel_cards: c.enhancement = "mult"
			return {"ok": true, "msg": "Enhanced to Mult!"}
		"hierophant":
			for c in sel_cards: c.enhancement = "bonus"
			return {"ok": true, "msg": "Enhanced to Bonus!"}
		"lovers":
			sel_cards[0].enhancement = "wild"
			return {"ok": true, "msg": "Enhanced to Wild!"}
		"chariot":
			sel_cards[0].enhancement = "steel"
			return {"ok": true, "msg": "Enhanced to Steel!"}
		"justice":
			sel_cards[0].enhancement = "glass"
			return {"ok": true, "msg": "Enhanced to Glass!"}
		"devil":
			sel_cards[0].enhancement = "gold"
			return {"ok": true, "msg": "Enhanced to Gold!"}
		"tower":
			sel_cards[0].enhancement = "stone"
			return {"ok": true, "msg": "Enhanced to Stone!"}
		"high_priestess":
			var n := 0
			for _i in range(2):
				var pid := str(GameData.PLANETS[rng.randi() % GameData.PLANETS.size()]["id"])
				if add_consumable(pid): n += 1
			return {"ok": true, "msg": "Created %d Planet(s)!" % n}
		"emperor":
			var n := 0
			for _i in range(2):
				var tid := str(GameData.TAROTS[rng.randi() % GameData.TAROTS.size()]["id"])
				if add_consumable(tid): n += 1
			return {"ok": true, "msg": "Created %d Tarot(s)!" % n}
		"hermit":
			var g := mini(20, maxi(0, money))
			money += g
			total_money_earned += g
			return {"ok": true, "msg": "Hermit: +$%d!" % g}
		"temperance":
			var sum := 0
			for j in jokers:
				sum += get_joker_sell_value(j)
			sum = mini(50, sum)
			money += sum
			total_money_earned += sum
			return {"ok": true, "msg": "Temperance: +$%d!" % sum}
		"wheel":
			if jokers.is_empty():
				return {"ok": false, "msg": "No Jokers to enhance!"}
			var denom := 2 if has_joker("oops_all_6s") else 4
			if rng.randi() % denom == 0:
				var eds := ["foil", "holo", "poly"]
				var ji := rng.randi() % jokers.size()
				jokers[ji]["edition"] = eds[rng.randi() % eds.size()]
				return {"ok": true, "msg": "Wheel hit! Added Edition!"}
			return {"ok": true, "msg": "Nope!"}
		"strength":
			for c in sel_cards:
				c.count = (c.count % 3) + 1
			return {"ok": true, "msg": "Cycled card Count!"}
		"hanged_man":
			_destroy_board_cards(sel_cards)
			return {"ok": true, "msg": "Destroyed %d card(s)!" % sel_cards.size()}
		"death":
			var left_c := sel_cards[0]
			var right_c := sel_cards[1]
			left_c.count = right_c.count
			left_c.shape = right_c.shape
			left_c.color = right_c.color
			left_c.shading = right_c.shading
			left_c.enhancement = right_c.enhancement
			left_c.edition = right_c.edition
			left_c.seal = right_c.seal
			return {"ok": true, "msg": "Copied right card onto left!"}
		"crimson":
			for c in sel_cards: c.color = 0
			return {"ok": true, "msg": "Converted to Red!"}
		"emerald":
			for c in sel_cards: c.color = 1
			return {"ok": true, "msg": "Converted to Green!"}
		"amethyst":
			for c in sel_cards: c.color = 2
			return {"ok": true, "msg": "Converted to Purple!"}
		"prism":
			for c in sel_cards: c.shape = (c.shape + 1) % 3
			return {"ok": true, "msg": "Cycled Shape!"}
		"judgement":
			var jid := _pick_joker_by_rarity("Common")
			if not add_joker(jid):
				return {"ok": false, "msg": "Joker slots full!"}
			return {"ok": true, "msg": "Created %s!" % GameData.get_joker(jid)["name"]}
		"familiar":
			if not board.is_empty():
				var rc: CardModel = board[rng.randi() % board.size()]
				_destroy_board_cards([rc])
			var enhs := ["bonus", "mult", "wild", "glass", "steel", "lucky"]
			for _i in range(3):
				var nc := _make_card(3, rng.randi() % 3, rng.randi() % 3, rng.randi() % 3)
				nc.enhancement = enhs[rng.randi() % enhs.size()]
				full_deck.append(nc)
				board.append(nc)
				_notify_card_added()
			return {"ok": true, "msg": "Added 3 Enhanced Count-3 cards!"}
		"aura":
			var eds := ["foil", "holo", "poly"]
			sel_cards[0].edition = eds[rng.randi() % eds.size()]
			return {"ok": true, "msg": "Added %s!" % sel_cards[0].edition.capitalize()}
		"wraith":
			var rjid := _pick_joker_by_rarity("Rare")
			if not add_joker(rjid):
				return {"ok": false, "msg": "Joker slots full!"}
			money = 0
			return {"ok": true, "msg": "Created %s! Money set to $0." % GameData.get_joker(rjid)["name"]}
		"sigil":
			var col := rng.randi() % 3
			for i in range(mini(4, board.size())):
				board[i].color = col
			return {"ok": true, "msg": "Converted 4 cards to %s!" % GameData.COLORS[col]}
		"ouija":
			var sh := rng.randi() % 3
			for i in range(mini(4, board.size())):
				board[i].shape = sh
			base_board_size = maxi(6, base_board_size - 1)
			board_size = maxi(6, board_size - 1)
			return {"ok": true, "msg": "Converted 4 cards to %s! -1 Board Size." % GameData.SHAPES[sh]}
		"ectoplasm":
			if jokers.is_empty():
				return {"ok": false, "msg": "No Jokers!"}
			var ji := rng.randi() % jokers.size()
			jokers[ji]["edition"] = "negative"
			base_board_size = maxi(6, base_board_size - 1)
			board_size = maxi(6, board_size - 1)
			return {"ok": true, "msg": "Added Negative to %s!" % GameData.get_joker(str(jokers[ji]["id"]))["name"]}
		"immolate":
			var to_kill: Array[CardModel] = []
			for _i in range(mini(5, board.size())):
				var idx := rng.randi() % board.size()
				if not to_kill.has(board[idx]):
					to_kill.append(board[idx])
			_destroy_board_cards(to_kill)
			money += 20
			total_money_earned += 20
			return {"ok": true, "msg": "Destroyed %d cards, +$20!" % to_kill.size()}
		"ankh":
			if jokers.is_empty():
				return {"ok": false, "msg": "No Jokers!"}
			var kept := jokers[rng.randi() % jokers.size()].duplicate(true)
			var next_j: Array[Dictionary] = [kept]
			for j in jokers:
				if bool(j.get("eternal", false)) and j != kept:
					next_j.append(j)
			next_j.append(kept.duplicate(true))
			jokers = next_j
			return {"ok": true, "msg": "Copied %s!" % GameData.get_joker(str(kept["id"]))["name"]}
		"deja_vu":
			sel_cards[0].seal = "red"
			return {"ok": true, "msg": "Added Red Seal!"}
		"hex":
			if jokers.is_empty():
				return {"ok": false, "msg": "No Jokers!"}
			var kept := jokers[rng.randi() % jokers.size()]
			kept["edition"] = "poly"
			var next_j: Array[Dictionary] = [kept]
			for j in jokers:
				if bool(j.get("eternal", false)) and j != kept:
					next_j.append(j)
			jokers = next_j
			return {"ok": true, "msg": "Added Polychrome to %s!" % GameData.get_joker(str(kept["id"]))["name"]}
		"trance":
			sel_cards[0].seal = "blue"
			return {"ok": true, "msg": "Added Blue Seal!"}
		"medium":
			sel_cards[0].seal = "purple"
			return {"ok": true, "msg": "Added Purple Seal!"}
		"talisman":
			sel_cards[0].seal = "gold"
			return {"ok": true, "msg": "Added Gold Seal!"}
		"cryptid":
			for _i in range(2):
				var nc := sel_cards[0].clone(_next_uid)
				_next_uid += 1
				full_deck.append(nc)
				board.append(nc)
				_notify_card_added()
			return {"ok": true, "msg": "Created 2 exact copies!"}
		"black_hole":
			for h in GameData.HAND_TYPES:
				var hid := str(h["id"])
				hand_levels[hid] = int(hand_levels.get(hid, 1)) + 1
			return {"ok": true, "msg": "All Set Hand Types +1 Level!"}
		"soul":
			var lid := _pick_joker_by_rarity("Legendary")
			if not add_joker(lid):
				return {"ok": false, "msg": "Joker slots full!"}
			return {"ok": true, "msg": "Summoned %s!" % GameData.get_joker(lid)["name"]}
		"alchemist":
			sel_cards[0].bonus_chips += 25
			return {"ok": true, "msg": "+25 Bonus Chips added!"}
		"mirror":
			var mc := sel_cards[0].clone(_next_uid)
			_next_uid += 1
			full_deck.append(mc)
			if phase == "playing":
				board.append(mc)
			_notify_card_added()
			return {"ok": true, "msg": "Cloned %s into deck!" % mc.short_name()}
		"jester_tarot":
			var rar_j := "Uncommon" if rng.randf() < 0.35 else "Common"
			var jid := _pick_joker_by_rarity(rar_j)
			var added := add_joker(jid)
			money += 3
			total_money_earned += 3
			if added:
				return {"ok": true, "msg": "Jester: +%s & +$3!" % GameData.get_joker(jid)["name"]}
			return {"ok": true, "msg": "Jester: +$3 (Joker slots full)"}
		"incantation":
			if not full_deck.is_empty():
				var kill_c: CardModel = pool[rng.randi() % pool.size()] if not pool.is_empty() else full_deck[rng.randi() % full_deck.size()]
				_destroy_board_cards([kill_c])
			var enhs := ["bonus", "mult", "wild", "glass", "steel", "gold", "lucky"]
			for _i in range(3):
				var nc := _make_card((rng.randi() % 3) + 1, rng.randi() % 3, rng.randi() % 3, rng.randi() % 3)
				nc.enhancement = enhs[rng.randi() % enhs.size()]
				full_deck.append(nc)
				if phase == "playing":
					board.append(nc)
				_notify_card_added()
			return {"ok": true, "msg": "Added 3 Enhanced Set cards!"}

	return {"ok": false, "msg": "Consumable failed."}

func _destroy_board_cards(cards: Array) -> void:
	for c in cards:
		board.erase(c)
		pack_sample_cards.erase(c)
		full_deck.erase(c)
		for ji in range(jokers.size()):
			if get_effective_joker_id(ji) == "canio":
				jokers[ji]["state"]["xmult"] = float(jokers[ji]["state"].get("xmult", 1.0)) + 1.0
	if phase == "playing":
		_refill_board(board_size)
		_refresh_board_debuffs()

func _notify_card_added() -> void:
	for ji in range(jokers.size()):
		if get_effective_joker_id(ji) == "hologram":
			jokers[ji]["state"]["xmult"] = float(jokers[ji]["state"].get("xmult", 1.0)) + 0.25

func sell_joker(idx: int) -> Dictionary:
	if idx < 0 or idx >= jokers.size():
		return {"ok": false, "msg": "Invalid Joker."}
	if bool(jokers[idx].get("eternal", false)):
		return {"ok": false, "msg": "Eternal Jokers cannot be sold!"}
	var sold_j := jokers[idx]
	var val := get_joker_sell_value(sold_j)
	money += val
	total_money_earned += val
	jokers.remove_at(idx)
	sold_joker_this_blind = true
	var extra_msg := ""
	if str(sold_j["id"]) == "invisible_joker" and int(sold_j["state"].get("rounds", 0)) >= 2 and not jokers.is_empty():
		var src := jokers[rng.randi() % jokers.size()].duplicate(true)
		if str(src.get("edition", "none")) == "negative":
			src["edition"] = "none"
		jokers.append(src)
		extra_msg = " & Cloned %s!" % GameData.get_joker(str(src["id"]))["name"]
	for ji in range(jokers.size()):
		if get_effective_joker_id(ji) == "campfire":
			jokers[ji]["state"]["xmult"] = float(jokers[ji]["state"].get("xmult", 1.0)) + 0.25
	if phase == "playing":
		_refresh_board_debuffs()
	save_run()
	return {"ok": true, "val": val, "msg": "Sold for $%d%s" % [val, extra_msg]}

func sell_consumable(idx: int) -> Dictionary:
	if idx < 0 or idx >= consumables.size():
		return {"ok": false, "msg": "Invalid consumable."}
	var val := get_consumable_sell_value(consumables[idx])
	money += val
	total_money_earned += val
	consumables.remove_at(idx)
	for ji in range(jokers.size()):
		if get_effective_joker_id(ji) == "campfire":
			jokers[ji]["state"]["xmult"] = float(jokers[ji]["state"].get("xmult", 1.0)) + 0.25
	save_run()
	return {"ok": true, "val": val}

func move_joker(idx: int, dir: int) -> void:
	var n := idx + dir
	if idx < 0 or idx >= jokers.size() or n < 0 or n >= jokers.size():
		return
	var tmp := jokers[idx]
	jokers[idx] = jokers[n]
	jokers[n] = tmp
	save_run()

# =============================================================================
# UTILITY & PERSISTENCE
# =============================================================================

func _pick_joker_by_rarity(rar: String) -> String:
	var pool: Array[String] = []
	for j in GameData.JOKERS:
		if str(j["rarity"]) == rar:
			pool.append(str(j["id"]))
	if pool.is_empty():
		return "joker"
	return pool[rng.randi() % pool.size()]

func _roll_edition(is_joker: bool) -> String:
	var mult := 1.0
	if has_voucher("hone"):
		mult = 2.0
	if has_voucher("glow_up"):
		mult = 4.0
	var r := rng.randf()
	if r < 0.008 * mult:
		return "poly"
	if r < 0.025 * mult:
		return "holo"
	if r < 0.060 * mult:
		return "foil"
	if is_joker and rng.randf() < 0.008:
		return "negative"
	return "none"

func _get_most_played_hand_id() -> String:
	var best_id := "triple_match"
	var best_p := -1
	for h in GameData.HAND_TYPES:
		var hid := str(h["id"])
		var p := int(hand_plays.get(hid, 0))
		if p > best_p:
			best_p = p
			best_id = hid
	return best_id

func _shuffle_array(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp

func sort_board(mode: String) -> void:
	board.sort_custom(func(a: CardModel, b: CardModel) -> bool:
		match mode:
			"color":
				if a.color != b.color: return a.color < b.color
				if a.shape != b.shape: return a.shape < b.shape
				return a.count < b.count
			"shape":
				if a.shape != b.shape: return a.shape < b.shape
				if a.color != b.color: return a.color < b.color
				return a.count < b.count
			"count":
				if a.count != b.count: return a.count < b.count
				if a.color != b.color: return a.color < b.color
				return a.shape < b.shape
			"shading":
				if a.shading != b.shading: return a.shading < b.shading
				if a.color != b.color: return a.color < b.color
				return a.shape < b.shape
		return a.uid < b.uid
	)

func save_run() -> void:
	var d := {
		"seed_str": seed_str,
		"deck_id": deck_id,
		"stake_idx": stake_idx,
		"ante": ante,
		"round_num": round_num,
		"blind_idx": blind_idx,
		"phase": phase,
		"endless_mode": endless_mode,
		"money": money,
		"base_hands": base_hands,
		"base_discards": base_discards,
		"hands_left": hands_left,
		"discards_left": discards_left,
		"base_board_size": base_board_size,
		"board_size": board_size,
		"joker_slots": joker_slots,
		"consumable_slots": consumable_slots,
		"round_score": round_score,
		"blind_target": blind_target,
		"best_hand_score": best_hand_score,
		"total_sets_played": total_sets_played,
		"total_money_earned": total_money_earned,
		"_next_uid": _next_uid,
		"full_deck": full_deck.map(func(c): return c.to_dict()),
		"draw_pile": draw_pile.map(func(c): return c.uid),
		"board": board.map(func(c): return c.uid),
		"discard_pile": discard_pile.map(func(c): return c.uid),
		"jokers": jokers,
		"consumables": consumables,
		"vouchers": vouchers,
		"active_tags": active_tags,
		"hand_levels": hand_levels,
		"hand_plays": hand_plays,
		"played_hand_types_this_round": played_hand_types_this_round,
		"first_hand_type_this_round": first_hand_type_this_round,
		"last_consumable_id": last_consumable_id,
		"last_played_hand_id": last_played_hand_id,
		"current_boss_id": current_boss_id,
		"boss_disabled": boss_disabled,
		"small_tag_id": small_tag_id,
		"big_tag_id": big_tag_id,
		"shop_items": shop_items,
		"locked_shop_item": locked_shop_item,
		"shop_voucher_id": shop_voucher_id,
		"shop_packs": shop_packs,
		"reroll_cost": reroll_cost,
		"pending_cashout": pending_cashout,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()

func has_saved_run() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func load_run() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed

	seed_str = str(d.get("seed_str", "SETLATRO"))
	rng = RandomNumberGenerator.new()
	rng.seed = seed_str.hash()
	deck_id = str(d.get("deck_id", "red"))
	stake_idx = int(d.get("stake_idx", 0))
	ante = int(d.get("ante", 1))
	round_num = int(d.get("round_num", 0))
	blind_idx = int(d.get("blind_idx", 0))
	phase = str(d.get("phase", "blind_select"))
	endless_mode = bool(d.get("endless_mode", false))
	money = int(d.get("money", 4))
	base_hands = int(d.get("base_hands", 4))
	base_discards = int(d.get("base_discards", 3))
	hands_left = int(d.get("hands_left", 4))
	discards_left = int(d.get("discards_left", 3))
	base_board_size = int(d.get("base_board_size", 12))
	board_size = int(d.get("board_size", 12))
	joker_slots = int(d.get("joker_slots", 5))
	consumable_slots = int(d.get("consumable_slots", 2))
	round_score = float(d.get("round_score", 0.0))
	blind_target = float(d.get("blind_target", 300.0))
	best_hand_score = float(d.get("best_hand_score", 0.0))
	total_sets_played = int(d.get("total_sets_played", 0))
	total_money_earned = int(d.get("total_money_earned", 0))
	_next_uid = int(d.get("_next_uid", 100))

	full_deck.clear()
	var uid_map: Dictionary = {}
	for cd in d.get("full_deck", []):
		var cm := CardModel.from_dict(cd)
		full_deck.append(cm)
		uid_map[cm.uid] = cm

	draw_pile.clear()
	for uid in d.get("draw_pile", []):
		if uid_map.has(int(uid)): draw_pile.append(uid_map[int(uid)])
	board.clear()
	for uid in d.get("board", []):
		if uid_map.has(int(uid)): board.append(uid_map[int(uid)])
	discard_pile.clear()
	for uid in d.get("discard_pile", []):
		if uid_map.has(int(uid)): discard_pile.append(uid_map[int(uid)])

	jokers.clear()
	for j in d.get("jokers", []): jokers.append(j)
	consumables.clear()
	for c in d.get("consumables", []): consumables.append(c)
	vouchers.clear()
	for v in d.get("vouchers", []): vouchers.append(str(v))
	active_tags.clear()
	for t in d.get("active_tags", []): active_tags.append(str(t))
	hand_levels = d.get("hand_levels", {})
	hand_plays = d.get("hand_plays", {})
	played_hand_types_this_round.clear()
	for p in d.get("played_hand_types_this_round", []): played_hand_types_this_round.append(str(p))
	first_hand_type_this_round = str(d.get("first_hand_type_this_round", ""))
	last_consumable_id = str(d.get("last_consumable_id", ""))
	last_played_hand_id = str(d.get("last_played_hand_id", ""))
	current_boss_id = str(d.get("current_boss_id", "the_hook"))
	boss_disabled = bool(d.get("boss_disabled", false))
	small_tag_id = str(d.get("small_tag_id", "economy"))
	big_tag_id = str(d.get("big_tag_id", "charm"))
	shop_items.clear()
	for si in d.get("shop_items", []): shop_items.append(si)
	locked_shop_item = d.get("locked_shop_item", {})
	shop_voucher_id = str(d.get("shop_voucher_id", ""))
	shop_packs.clear()
	for sp in d.get("shop_packs", []): shop_packs.append(sp)
	reroll_cost = int(d.get("reroll_cost", 5))
	pending_cashout = d.get("pending_cashout", {})
	if phase == "pack":
		phase = "shop"
	return true

static func load_profile() -> Dictionary:
	if FileAccess.file_exists(PROFILE_PATH):
		var f := FileAccess.open(PROFILE_PATH, FileAccess.READ)
		if f:
			var p = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(p) == TYPE_DICTIONARY:
				if not p.has("deck_wins"):
					p["deck_wins"] = {}
				return p
	return {"deck_wins": {}, "best_score": 0.0, "best_ante": 1}

static func record_deck_stake_win(prof: Dictionary, p_deck_id: String, p_stake_idx: int) -> void:
	var dw: Dictionary = prof.get("deck_wins", {})
	var arr: Array = dw.get(p_deck_id, [])
	var sid := str(GameData.get_stake_def(p_stake_idx)["id"])
	if not arr.has(sid):
		arr.append(sid)
		dw[p_deck_id] = arr
		prof["deck_wins"] = dw

static func is_deck_stake_won(prof: Dictionary, p_deck_id: String, p_stake_idx: int) -> bool:
	var dw: Dictionary = prof.get("deck_wins", {})
	var arr: Array = dw.get(p_deck_id, [])
	var sid := str(GameData.get_stake_def(p_stake_idx)["id"])
	return arr.has(sid) or arr.has(p_stake_idx)

static func get_total_deck_stake_wins(prof: Dictionary) -> int:
	var dw: Dictionary = prof.get("deck_wins", {})
	var tot := 0
	for k in dw.keys():
		var arr: Array = dw[k]
		tot += arr.size()
	return tot

static func save_profile(prof: Dictionary) -> void:
	var f := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(prof))
		f.close()
