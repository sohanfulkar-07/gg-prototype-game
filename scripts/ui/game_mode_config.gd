class_name GameModeConfig
extends RefCounted

## Centralized Game Mode Registry for the SwordStrike Cinematic Game Hub.
## Adding or activating future modes only requires adding or flipping a mode entry here;
## the Left Mode Selection Panel and Center/Right Showcase rebuild dynamically from this config.


static func get_registered_modes() -> Array[Dictionary]:
	return [
		{
			"id": "adventure",
			"title": "ADVENTURE MODE",
			"subtitle": "STORY CAMPAIGN • VALENOR REALM",
			"description": "Explore the world, fight enemies and complete your journey.",
			"long_description": "Venture from the fortified Town hub across corrupted forests, ancient ruins, deep dungeons, and the Dark Fortress to rescue your brother and conquer the realm.",
			"badge": "AVAILABLE",
			"status_label": "AVAILABLE • STORY RPG CAMPAIGN",
			"artwork_key": "adventure",
			"accent_color": Color(0.92, 0.72, 0.28),
			"glow_color": Color(0.88, 0.28, 0.20, 0.55),
			"is_locked": false,
			"is_available": true,
			"action_type": "adventure",
			"scene_destination": "res://scenes/town/town.tscn",
			"cta_label": "ENTER ADVENTURE",
			"highlights": [
				"Main SwordStrike Fantasy RPG Campaign (Missions 1–4 + Boss)",
				"Town Shops for Weapons, Healing Potions & Combat Skills",
				"Preserves Save Data, Equipment & Level Progression"
			]
		},
		{
			"id": "zombie",
			"title": "ZOMBIE MODE",
			"subtitle": "LAST HOPE: WASTELAND SNIPER & CAMP DEFENSE",
			"description": "Defend the desert outpost with sniper precision, explosive barrels, and sword combat.",
			"long_description": "Inspired by desert sniper-defense warfare: hold the Wasteland Overlook with a 4x tactical scope, detonate canyon fuel barrels, call Airstrike & Shock Bolt cards, and defend the Camp Barricade against Shamblers, Sprinters, Hazmat Brutes, and Mutant Colossi.",
			"badge": "PLAYABLE",
			"status_label": "AVAILABLE • WASTELAND SNIPER & SURVIVAL",
			"artwork_key": "zombie",
			"accent_color": Color(0.94, 0.62, 0.24),
			"glow_color": Color(0.85, 0.42, 0.14, 0.52),
			"is_locked": false,
			"is_available": true,
			"action_type": "scene",
			"scene_destination": "res://scenes/modes/zombie_mode_landing.tscn",
			"cta_label": "ENTER ZOMBIE MODE",
			"highlights": [
				"Tactical 4x Sniper Scope with Headshot Crits & Slow-Mo Kill-Shot Cam",
				"Explosive Fuel Barrels, Shock Bolt, Airstrike Barrage & Medkit Cards",
				"Hybrid Sniper Overlook + SwordStrike Melee Camp Defense Waves"
			]
		},
		{
			"id": "future_01",
			"title": "FUTURE MODE 01",
			"subtitle": "SEALED REALM • LOCKED",
			"description": "NEW GAME MODE IN DEVELOPMENT",
			"long_description": "Sealed behind obsidian rune gates. This future mode slot is pre-wired for one-step activation in a subsequent update without modifying the Hub layout.",
			"badge": "COMING SOON",
			"status_label": "COMING SOON • NEW GAME MODE IN DEVELOPMENT",
			"artwork_key": "future_01",
			"accent_color": Color(0.66, 0.44, 0.92),
			"glow_color": Color(0.55, 0.30, 0.85, 0.40),
			"is_locked": true,
			"is_available": false,
			"action_type": "locked",
			"scene_destination": "",
			"cta_label": "",
			"highlights": [
				"Status: LOCKED — Coming Soon",
				"New Game Mode Currently in Development",
				"Expandable Config Slot Ready for Future Activation"
			]
		},
		{
			"id": "future_02",
			"title": "FUTURE MODE 02",
			"subtitle": "FROST CITADEL • LOCKED",
			"description": "FUTURE CONTENT",
			"long_description": "Distant celestial peaks beyond Valenor await a future SwordStrike expansion. Locked and muted until future content activation in GameModeConfig.",
			"badge": "COMING SOON",
			"status_label": "COMING SOON • FUTURE CONTENT",
			"artwork_key": "future_02",
			"accent_color": Color(0.38, 0.72, 0.95),
			"glow_color": Color(0.28, 0.60, 0.90, 0.40),
			"is_locked": true,
			"is_available": false,
			"action_type": "locked",
			"scene_destination": "",
			"cta_label": "",
			"highlights": [
				"Status: LOCKED — Coming Soon",
				"Planned Future Content Expansion",
				"Pre-Configured Modular Hub Slot"
			]
		}
	]


static func get_mode_by_id(mode_id: String) -> Dictionary:
	for mode in get_registered_modes():
		if mode.get("id", "") == mode_id:
			return mode
	return {}
