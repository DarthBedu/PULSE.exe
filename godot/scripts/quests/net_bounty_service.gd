extends RefCounted
class_name NetBountyService

## Repeatable Overworld Guild Contracts supporting the ~2-hour Level 10 Chapter 2 loop.
## Stored in Global.p2["net_bounties"]. Claiming awards EXP + Tokens and resets progress
## so players can keep hunting virus packs while exploring all 4 Net maps.

const CONTRACTS: Array[Dictionary] = [
	{
		"id": "bounty_b1",
		"zone": "net_b1_undercroft",
		"title": "B1 Undercroft Sweep",
		"desc": "Purge 2 virus packs in B1 Undercroft",
		"target": 2,
		"exp": 280,
		"tokens": 70
	},
	{
		"id": "bounty_fw",
		"zone": "quarantine_firewall",
		"title": "Firewall Perimeter Sweep",
		"desc": "Purge 2 virus packs in Quarantine Firewall",
		"target": 2,
		"exp": 340,
		"tokens": 90
	},
	{
		"id": "bounty_dmz",
		"zone": "net_dmz",
		"title": "DMZ Breach Sweep",
		"desc": "Purge 2 virus packs in No Man's Land (DMZ)",
		"target": 2,
		"exp": 360,
		"tokens": 95,
		"material": "echo_core",
		"mat_count": 2
	},
	{
		"id": "bounty_undernet",
		"zone": "net_undernet_alley",
		"title": "Undernet Alley Hunt",
		"desc": "Purge 2 virus packs in Undernet Alley",
		"target": 2,
		"exp": 420,
		"tokens": 115,
		"material": "void_prism",
		"mat_count": 2
	},
	{
		"id": "bounty_arch",
		"zone": "old_net_archive",
		"title": "Archive Deep Sweep",
		"desc": "Purge 2 virus packs in Old Net Archive",
		"target": 2,
		"exp": 400,
		"tokens": 110
	}
]

static func _get_store() -> Dictionary:
	if not Global.p2.has("net_bounties") or not (Global.p2["net_bounties"] is Dictionary):
		Global.p2["net_bounties"] = {}
	return Global.p2["net_bounties"] as Dictionary

static func get_contracts() -> Array[Dictionary]:
	var store: Dictionary = _get_store()
	var out: Array[Dictionary] = []
	for c in CONTRACTS:
		var cid: String = str(c["id"])
		var cur: int = int(store.get(cid, 0))
		var cap: int = int(c["target"])
		var row: Dictionary = c.duplicate(true)
		row["progress"] = mini(cur, cap)
		row["ready"] = cur >= cap
		out.append(row)
	return out

static func record_zone_win(zone_id: String) -> void:
	if zone_id == "":
		return
	var store: Dictionary = _get_store()
	var changed: bool = false
	for c in CONTRACTS:
		if str(c["zone"]) == zone_id:
			var cid: String = str(c["id"])
			var cap: int = int(c["target"])
			var cur: int = int(store.get(cid, 0))
			if cur < cap:
				store[cid] = cur + 1
				changed = true
				if cur + 1 >= cap:
					UIManager.show_toast("★ Bounty Ready: %s! Claim in QUESTS → BOUNTIES" % str(c["title"]))
	if changed:
		SaveManager.save_game()

static func claim_contract(contract_id: String) -> Dictionary:
	var store: Dictionary = _get_store()
	for c in CONTRACTS:
		if str(c["id"]) != contract_id:
			continue
		var cap: int = int(c["target"])
		var cur: int = int(store.get(contract_id, 0))
		if cur < cap:
			return {"ok": false}
		store[contract_id] = 0
		var xp: int = int(c["exp"])
		var tk: int = int(c["tokens"])
		Global.add_exp(xp)
		InventoryManager.add_tokens(tk, "Bounty: " + str(c["title"]))
		var mat_id: String = str(c.get("material", ""))
		var mat_cnt: int = int(c.get("mat_count", 0))
		var mat_msg: String = ""
		if mat_id != "" and mat_cnt > 0:
			PromptUpgradeService.add_material(mat_id, mat_cnt)
			mat_msg = " & +%d %s" % [mat_cnt, PromptUpgradeService.get_material_name(mat_id)]
		SaveManager.save_game()
		SoundManager.play_victory()
		UIManager.show_toast("★ Claimed %s: +%d EXP, +%d Tk%s!" % [str(c["title"]), xp, tk, mat_msg])
		return {"ok": true, "exp": xp, "tokens": tk, "title": str(c["title"]), "material": mat_id, "mat_count": mat_cnt}
	return {"ok": false}
