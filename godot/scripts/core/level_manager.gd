extends Node

## Global LevelManager autoload — manages EXP, level-ups, attribute point allocation,
## and combines AgentProfile (.tres) base attributes with allocated points.

signal exp_changed(exp: int, required: int)
signal leveled_up(new_level: int)
signal stats_allocated(stat_key: String, new_value: int)

func get_level() -> int:
	return Global.level

func get_exp() -> int:
	return Global.exp_points

func get_required_exp(lvl: int = -1) -> int:
	return Global.get_required_exp(Global.level if lvl < 0 else lvl)

func get_points_available() -> int:
	return Global.get_stat_points_available()

func get_points_spent() -> int:
	return Global.get_stat_points_spent()

func get_stat_alloc(key: String) -> int:
	return Global.get_stat(key)

func spend_point(key: String) -> bool:
	var ok := Global.spend_stat_point(key)
	if ok:
		stats_allocated.emit(key, Global.get_stat(key))
	return ok

func reset_points() -> bool:
	var ok := Global.reset_stat_points()
	if ok:
		stats_allocated.emit("reset", 0)
	return ok

func get_effective_stats(agent_id: String = "active") -> Dictionary:
	var prof := CharacterManager.get_agent_profile(agent_id)
	var vit := get_stat_alloc("vit")
	var atk := get_stat_alloc("atk")
	var crit := get_stat_alloc("crit")
	var def := get_stat_alloc("def")
	var s_atk := get_stat_alloc("strike_atk")
	var d_atk := get_stat_alloc("disrupt_atk")
	var s_res := get_stat_alloc("strike_res")
	var d_res := get_stat_alloc("disrupt_res")

	var b_hp := prof.base_hp if prof else 100
	var b_crit := prof.base_crit if prof else 0.05
	var b_def := prof.base_def if prof else 0.0
	var b_s_atk := prof.base_strike_atk if prof else 0.0
	var b_d_atk := prof.base_disrupt_atk if prof else 0.0
	var b_s_res := prof.base_strike_res if prof else 0.0
	var b_d_res := prof.base_disrupt_res if prof else 0.0

	var mod_b: Dictionary = ModService.get_combat_bonuses()
	var agent_hp_delta: int = (prof.base_hp - 100) if prof else 0
	var base_atk_bonus: float = float((prof.base_atk - 10) if prof else 0) * 0.03

	return {
		"max_hp": maxi(20, Global.max_hp + agent_hp_delta + int(mod_b.get("max_hp", 0))),
		"dmg_mult": maxf(0.5, 1.0 + base_atk_bonus + float(atk) * 0.03 + float(mod_b.get("dmg_mult", 0.0))),
		"crit_chance": clampf(b_crit + float(crit) * 0.01 + float(mod_b.get("crit_chance", 0.0)), 0.0, 0.85),
		"def_mult": clampf(1.0 - (b_def + float(def) * 0.02 + float(mod_b.get("def", 0.0))), 0.25, 1.0),
		"strike_atk_mult": 1.0 + b_s_atk + float(s_atk) * 0.05 + float(mod_b.get("strike_atk", 0.0)),
		"disrupt_atk_mult": 1.0 + b_d_atk + float(d_atk) * 0.05 + float(mod_b.get("disrupt_atk", 0.0)),
		"strike_res_mult": clampf(1.0 - (b_s_res + float(s_res) * 0.04 + float(mod_b.get("strike_res", 0.0))), 0.25, 1.0),
		"disrupt_res_mult": clampf(1.0 - (b_d_res + float(d_res) * 0.04 + float(mod_b.get("disrupt_res", 0.0))), 0.25, 1.0),
	}
