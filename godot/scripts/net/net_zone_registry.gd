extends RefCounted
class_name NetZoneRegistry

## Static registry mapping Net node_ids (including sub-floors not on the node map)
## to their zone script, display title, and floor badge.

const ZONES: Dictionary = {
	"net_2_0_home": {
		"script": "res://scripts/net/zones/net_2_0_home.gd",
		"title": "NET 2.0 // HOME BASE",
		"floor_label": "1F",
		"district": "net_2_0"
	},
	"net_b1_undercroft": {
		"script": "res://scripts/net/zones/net_b1_undercroft.gd",
		"title": "B1 // UNDERCROFT",
		"floor_label": "B1",
		"district": "net_2_0"
	},
	"net_undernet_alley": {
		"script": "res://scripts/net/zones/net_undernet_alley.gd",
		"title": "NET 2.0 // UNDERNET ALLEY",
		"floor_label": "ALLEY",
		"district": "undercroft"
	},
	"quarantine_firewall": {
		"script": "res://scripts/net/zones/net_quarantine_gate.gd",
		"title": "QUARANTINE FIREWALL",
		"floor_label": "GATE",
		"district": "quarantine"
	},
	"net_dmz": {
		"script": "res://scripts/net/zones/net_dmz.gd",
		"title": "NO MAN'S LAND // DMZ",
		"floor_label": "DMZ",
		"district": "quarantine"
	},
	"old_net_archive": {
		"script": "res://scripts/net/zones/old_net_archive.gd",
		"title": "OLD NET // ARCHIVE 01",
		"floor_label": "1F",
		"district": "old_net"
	}
}

static func get_zone(node_id: String) -> Dictionary:
	return (ZONES.get(node_id, {}) as Dictionary).duplicate(true)
