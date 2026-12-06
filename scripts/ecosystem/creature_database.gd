class_name CreatureDatabase
extends RefCounted

## Central catalog for SwordStrike's 20 Open-World Creatures (+ 2 Town Critters),
## 22 Species-Specific Materials, 8 Craftable Equipment/Upgrades,
## Habitat Biome Definitions, and Beastmaster Hunting Quests.

const TOWN_EXCLUSION_RADIUS: float = 28.0

const RARITY_COLORS := {
	"Common": Color(0.80, 0.82, 0.85),
	"Uncommon": Color(0.32, 0.88, 0.48),
	"Dangerous": Color(0.95, 0.56, 0.22),
	"Rare": Color(0.35, 0.72, 0.98),
	"Elite": Color(0.78, 0.42, 0.98),
	"Legendary": Color(1.0, 0.80, 0.24)
}

const MATERIALS := {
	"rabbit_fur": {"name": "Rabbit Fur", "rarity": "Common", "price": 2, "shape": "fur", "color": Color(0.76, 0.68, 0.58), "desc": "Soft wild rabbit pelt used for light linings."},
	"squirrel_tail": {"name": "Squirrel Tail", "rarity": "Common", "price": 2, "shape": "tail", "color": Color(0.68, 0.36, 0.16), "desc": "Bushy russet tail prized for fletching and trim."},
	"hedgehog_spines": {"name": "Hedgehog Spines", "rarity": "Common", "price": 3, "shape": "horn", "color": Color(0.36, 0.28, 0.22), "desc": "Rigid barbed quills useful for studded reinforcement."},
	"fox_pelt": {"name": "Fox Pelt", "rarity": "Uncommon", "price": 5, "shape": "fur", "color": Color(0.84, 0.36, 0.14), "desc": "Thick crimson-orange fur from agile forest foxes."},
	"deer_hide": {"name": "Deer Hide", "rarity": "Uncommon", "price": 5, "shape": "fur", "color": Color(0.62, 0.44, 0.26), "desc": "Supple hide ideal for durable leather armor."},
	"deer_antlers": {"name": "Deer Antlers", "rarity": "Rare", "price": 9, "shape": "horn", "color": Color(0.80, 0.72, 0.56), "desc": "Forked bone antlers carved into hunter clasps."},
	"boar_tusk": {"name": "Boar Tusk", "rarity": "Uncommon", "price": 6, "shape": "fang", "color": Color(0.88, 0.84, 0.72), "desc": "Dense curved ivory tusk from aggressive forest boars."},
	"wolf_pelt": {"name": "Wolf Pelt", "rarity": "Uncommon", "price": 8, "shape": "fur", "color": Color(0.42, 0.44, 0.48), "desc": "Coarse silver-grey coat forged into cold-weather armor."},
	"goat_horn": {"name": "Mountain Goat Horn", "rarity": "Uncommon", "price": 8, "shape": "horn", "color": Color(0.30, 0.28, 0.26), "desc": "Ridged highland horn tough enough for weapon hilts."},
	"bear_claw": {"name": "Bear Claw", "rarity": "Rare", "price": 14, "shape": "claw", "color": Color(0.24, 0.20, 0.18), "desc": "Razor-curved talon of a woodland black bear."},
	"elk_antler": {"name": "Elk Antler", "rarity": "Rare", "price": 13, "shape": "horn", "color": Color(0.68, 0.58, 0.42), "desc": "Broad palmate rack antler brimming with strength."},
	"troll_hide": {"name": "Troll Hide", "rarity": "Elite", "price": 20, "shape": "scale", "color": Color(0.32, 0.38, 0.30), "desc": "Nigh-impenetrable mossy hide stripped from a cave troll."},
	"crocodile_scale": {"name": "Crocodile Scale", "rarity": "Rare", "price": 16, "shape": "scale", "color": Color(0.24, 0.38, 0.22), "desc": "Heavy ribbed osteoderm plates from marshland waters."},
	"frost_wolf_fang": {"name": "Frost Wolf Fang", "rarity": "Rare", "price": 18, "shape": "fang", "color": Color(0.66, 0.88, 0.98), "desc": "Sub-zero crystalline canine fang retaining chill."},
	"eagle_feather": {"name": "Eagle Feather", "rarity": "Rare", "price": 14, "shape": "feather", "color": Color(0.58, 0.42, 0.26), "desc": "Light aerodynamic pinion from a mountain giant eagle."},
	"spider_silk": {"name": "Spider Silk", "rarity": "Rare", "price": 19, "shape": "silk", "color": Color(0.88, 0.90, 0.94), "desc": "Tensile woven cavern thread stronger than hemp."},
	"venom_gland": {"name": "Venom Gland", "rarity": "Rare", "price": 20, "shape": "essence", "color": Color(0.34, 0.86, 0.28), "desc": "Concentrated toxin sac harvested from serpents or spiders."},
	"dire_wolf_fang": {"name": "Dire Wolf Fang", "rarity": "Elite", "price": 26, "shape": "fang", "color": Color(0.76, 0.72, 0.68), "desc": "Massive serrated alpha fang capable of piercing steel."},
	"ironhide_horn": {"name": "Ironhide Horn", "rarity": "Elite", "price": 28, "shape": "horn", "color": Color(0.38, 0.40, 0.44), "desc": "Metallic mineral-infused horn of an Ironhide Rhino."},
	"spirit_stag_essence": {"name": "Spirit Stag Essence", "rarity": "Legendary", "price": 38, "shape": "essence", "color": Color(0.26, 0.92, 0.96), "desc": "Radiant ethereal core distilled from an Ancient Spirit Stag."},
	"wyvern_scale": {"name": "Wyvern Scale", "rarity": "Legendary", "price": 42, "shape": "scale", "color": Color(0.64, 0.18, 0.16), "desc": "Heat-forged draconic armor scale from the Ancient Wyvern."},
	"wyvern_claw": {"name": "Wyvern Claw", "rarity": "Legendary", "price": 45, "shape": "claw", "color": Color(0.18, 0.14, 0.16), "desc": "Obsidian apex talon pulsing with ember heat."}
}

const SPECIES_ORDER := [
	"wild_rabbit", "squirrel", "hedgehog", "red_fox",
	"wild_deer", "wild_boar", "grey_wolf", "mountain_goat",
	"black_bear", "giant_elk", "cave_troll", "marsh_crocodile",
	"frost_wolf", "giant_eagle", "giant_cave_spider", "venom_serpent",
	"dire_wolf", "ironhide_rhino", "ancient_spirit_stag", "ancient_wyvern"
]

const SPECIES := {
	"wild_rabbit": {
		"id": "wild_rabbit", "name": "Wild Rabbit", "level": 1, "rarity": "Common",
		"category": "Small", "habitat": "Forest", "behavior": "Peaceful • Grazes & Flees",
		"behavior_mode": "FLEE", "hp": 15, "damage": 0, "speed": 5.2, "detect_range": 9.5, "attack_range": 0.0,
		"xp": 5, "min_coins": 2, "max_coins": 4, "scale": 1.0,
		"prey_targets": [], "predator_flee": ["red_fox", "grey_wolf", "frost_wolf", "dire_wolf", "giant_eagle"],
		"drops": [
			{"mat": "rabbit_fur", "min": 1, "max": 2, "chance": 0.95}
		]
	},
	"squirrel": {
		"id": "squirrel", "name": "Squirrel", "level": 1, "rarity": "Common",
		"category": "Small", "habitat": "Forest", "behavior": "Peaceful • Forages & Scurries",
		"behavior_mode": "FLEE", "hp": 12, "damage": 0, "speed": 5.6, "detect_range": 8.5, "attack_range": 0.0,
		"xp": 5, "min_coins": 2, "max_coins": 4, "scale": 1.0,
		"prey_targets": [], "predator_flee": ["red_fox", "grey_wolf", "giant_eagle"],
		"drops": [
			{"mat": "squirrel_tail", "min": 1, "max": 1, "chance": 0.92}
		]
	},
	"hedgehog": {
		"id": "hedgehog", "name": "Hedgehog", "level": 2, "rarity": "Common",
		"category": "Small", "habitat": "Forest", "behavior": "Defensive • Quilled Counter",
		"behavior_mode": "DEFENSIVE", "hp": 22, "damage": 3, "speed": 2.7, "detect_range": 6.5, "attack_range": 1.2,
		"xp": 7, "min_coins": 3, "max_coins": 6, "scale": 1.0,
		"prey_targets": [], "predator_flee": ["black_bear", "grey_wolf"],
		"drops": [
			{"mat": "hedgehog_spines", "min": 1, "max": 2, "chance": 0.92}
		]
	},
	"red_fox": {
		"id": "red_fox", "name": "Red Fox", "level": 3, "rarity": "Uncommon",
		"category": "Small", "habitat": "Forest", "behavior": "Opportunist • Hunts Small Prey",
		"behavior_mode": "HUNTER_DEFENSIVE", "hp": 36, "damage": 6, "speed": 4.9, "detect_range": 11.0, "attack_range": 1.4,
		"xp": 11, "min_coins": 5, "max_coins": 8, "scale": 1.0,
		"prey_targets": ["wild_rabbit", "squirrel"], "predator_flee": ["grey_wolf", "black_bear", "giant_eagle"],
		"drops": [
			{"mat": "fox_pelt", "min": 1, "max": 1, "chance": 0.90},
			{"mat": "rabbit_fur", "min": 1, "max": 1, "chance": 0.25}
		]
	},
	"wild_deer": {
		"id": "wild_deer", "name": "Wild Deer", "level": 3, "rarity": "Uncommon",
		"category": "Medium", "habitat": "Forest", "behavior": "Herbivore • Herd Grazer & Flees",
		"behavior_mode": "FLEE", "hp": 45, "damage": 0, "speed": 5.8, "detect_range": 12.5, "attack_range": 0.0,
		"xp": 12, "min_coins": 6, "max_coins": 8, "scale": 1.0,
		"prey_targets": [], "predator_flee": ["grey_wolf", "frost_wolf", "dire_wolf", "black_bear"],
		"drops": [
			{"mat": "deer_hide", "min": 1, "max": 2, "chance": 0.92},
			{"mat": "deer_antlers", "min": 1, "max": 1, "chance": 0.42}
		]
	},
	"wild_boar": {
		"id": "wild_boar", "name": "Wild Boar", "level": 4, "rarity": "Uncommon",
		"category": "Medium", "habitat": "Forest", "behavior": "Territorial • Tusks & Charge",
		"behavior_mode": "TERRITORIAL", "hp": 65, "damage": 9, "speed": 4.5, "detect_range": 8.5, "attack_range": 1.65,
		"xp": 16, "min_coins": 8, "max_coins": 12, "scale": 1.0,
		"prey_targets": [], "predator_flee": [],
		"drops": [
			{"mat": "boar_tusk", "min": 1, "max": 2, "chance": 0.92},
			{"mat": "deer_hide", "min": 1, "max": 1, "chance": 0.35}
		]
	},
	"grey_wolf": {
		"id": "grey_wolf", "name": "Grey Wolf", "level": 5, "rarity": "Dangerous",
		"category": "Medium", "habitat": "Forest", "behavior": "Pack Predator • Hunts Rabbits & Deer",
		"behavior_mode": "PREDATOR", "hp": 80, "damage": 12, "speed": 5.2, "detect_range": 12.0, "attack_range": 1.65,
		"xp": 22, "min_coins": 11, "max_coins": 16, "scale": 1.0,
		"prey_targets": ["wild_rabbit", "wild_deer"], "predator_flee": [],
		"drops": [
			{"mat": "wolf_pelt", "min": 1, "max": 2, "chance": 0.92}
		]
	},
	"mountain_goat": {
		"id": "mountain_goat", "name": "Mountain Goat", "level": 5, "rarity": "Uncommon",
		"category": "Medium", "habitat": "Mountains", "behavior": "Defensive • Ridge Grazer",
		"behavior_mode": "DEFENSIVE", "hp": 72, "damage": 10, "speed": 4.6, "detect_range": 8.0, "attack_range": 1.55,
		"xp": 18, "min_coins": 10, "max_coins": 15, "scale": 1.0,
		"prey_targets": [], "predator_flee": ["frost_wolf", "giant_eagle"],
		"drops": [
			{"mat": "goat_horn", "min": 1, "max": 2, "chance": 0.90}
		]
	},
	"black_bear": {
		"id": "black_bear", "name": "Black Bear", "level": 8, "rarity": "Dangerous",
		"category": "Large", "habitat": "Forest", "behavior": "Territorial Apex • Forages & Hunts",
		"behavior_mode": "TERRITORIAL_HUNTER", "hp": 145, "damage": 18, "speed": 4.2, "detect_range": 10.5, "attack_range": 2.0,
		"xp": 34, "min_coins": 18, "max_coins": 26, "scale": 1.0,
		"prey_targets": ["wild_boar", "wild_deer", "red_fox"], "predator_flee": [],
		"drops": [
			{"mat": "bear_claw", "min": 1, "max": 2, "chance": 0.92},
			{"mat": "wolf_pelt", "min": 1, "max": 1, "chance": 0.38}
		]
	},
	"giant_elk": {
		"id": "giant_elk", "name": "Giant Elk", "level": 7, "rarity": "Rare",
		"category": "Large", "habitat": "Forest", "behavior": "Noble Defensive • Sweeping Antlers",
		"behavior_mode": "DEFENSIVE", "hp": 130, "damage": 15, "speed": 5.0, "detect_range": 9.5, "attack_range": 2.0,
		"xp": 28, "min_coins": 14, "max_coins": 18, "scale": 1.0,
		"prey_targets": [], "predator_flee": ["dire_wolf"],
		"drops": [
			{"mat": "elk_antler", "min": 1, "max": 2, "chance": 0.95},
			{"mat": "deer_hide", "min": 1, "max": 2, "chance": 0.65}
		]
	},
	"cave_troll": {
		"id": "cave_troll", "name": "Cave Troll", "level": 12, "rarity": "Elite",
		"category": "Large", "habitat": "Caves", "behavior": "Hostile Guardian • Heavy Club Slam",
		"behavior_mode": "HOSTILE", "hp": 240, "damage": 24, "speed": 3.3, "detect_range": 11.5, "attack_range": 2.35,
		"xp": 55, "min_coins": 26, "max_coins": 35, "scale": 1.0,
		"prey_targets": [], "predator_flee": [],
		"drops": [
			{"mat": "troll_hide", "min": 1, "max": 2, "chance": 0.95},
			{"mat": "ironhide_horn", "min": 1, "max": 1, "chance": 0.25}
		]
	},
	"marsh_crocodile": {
		"id": "marsh_crocodile", "name": "Marsh Crocodile", "level": 10, "rarity": "Dangerous",
		"category": "Large", "habitat": "Swamp & Rivers", "behavior": "Riverbank Ambush • Jaw Lunge",
		"behavior_mode": "AMBUSH_WATER", "hp": 180, "damage": 20, "speed": 3.8, "detect_range": 9.0, "attack_range": 2.05,
		"xp": 44, "min_coins": 20, "max_coins": 30, "scale": 1.0,
		"prey_targets": ["wild_deer", "wild_rabbit"], "predator_flee": [],
		"drops": [
			{"mat": "crocodile_scale", "min": 1, "max": 2, "chance": 0.95}
		]
	},
	"frost_wolf": {
		"id": "frost_wolf", "name": "Frost Wolf", "level": 11, "rarity": "Rare",
		"category": "Predator", "habitat": "Mountains", "behavior": "Apex Predator • Hunts Goats & Prey",
		"behavior_mode": "PREDATOR", "hp": 195, "damage": 22, "speed": 5.5, "detect_range": 13.5, "attack_range": 1.85,
		"xp": 48, "min_coins": 22, "max_coins": 32, "scale": 1.0,
		"prey_targets": ["mountain_goat", "wild_rabbit"], "predator_flee": [],
		"drops": [
			{"mat": "frost_wolf_fang", "min": 1, "max": 2, "chance": 0.92},
			{"mat": "wolf_pelt", "min": 1, "max": 1, "chance": 0.55}
		]
	},
	"giant_eagle": {
		"id": "giant_eagle", "name": "Giant Eagle", "level": 9, "rarity": "Rare",
		"category": "Predator", "habitat": "Mountains", "behavior": "Aerial Predator • Swoops Prey",
		"behavior_mode": "AERIAL_PREDATOR", "hp": 150, "damage": 17, "speed": 5.8, "detect_range": 15.0, "attack_range": 2.0,
		"xp": 38, "min_coins": 19, "max_coins": 28, "scale": 1.0,
		"prey_targets": ["wild_rabbit", "squirrel", "red_fox", "mountain_goat"], "predator_flee": [],
		"drops": [
			{"mat": "eagle_feather", "min": 1, "max": 3, "chance": 0.95}
		]
	},
	"giant_cave_spider": {
		"id": "giant_cave_spider", "name": "Giant Cave Spider", "level": 13, "rarity": "Dangerous",
		"category": "Predator", "habitat": "Caves", "behavior": "Hostile Stalker • Venomous Bite",
		"behavior_mode": "HOSTILE", "hp": 220, "damage": 25, "speed": 4.4, "detect_range": 11.5, "attack_range": 2.0,
		"xp": 62, "min_coins": 35, "max_coins": 48, "scale": 1.0,
		"prey_targets": [], "predator_flee": [],
		"drops": [
			{"mat": "spider_silk", "min": 1, "max": 2, "chance": 0.95},
			{"mat": "venom_gland", "min": 1, "max": 1, "chance": 0.48}
		]
	},
	"venom_serpent": {
		"id": "venom_serpent", "name": "Venom Serpent", "level": 12, "rarity": "Rare",
		"category": "Predator", "habitat": "Swamp & Rivers", "behavior": "Marsh Ambush • Venom Strike",
		"behavior_mode": "AMBUSH_WATER", "hp": 190, "damage": 23, "speed": 4.5, "detect_range": 10.0, "attack_range": 1.9,
		"xp": 54, "min_coins": 24, "max_coins": 35, "scale": 1.0,
		"prey_targets": ["wild_rabbit"], "predator_flee": [],
		"drops": [
			{"mat": "venom_gland", "min": 1, "max": 2, "chance": 0.92},
			{"mat": "crocodile_scale", "min": 1, "max": 1, "chance": 0.35}
		]
	},
	"dire_wolf": {
		"id": "dire_wolf", "name": "Dire Wolf", "level": 15, "rarity": "Elite",
		"category": "Legendary", "habitat": "Rare Wilderness", "behavior": "Alpha Predator • Relentless Pursuit",
		"behavior_mode": "PREDATOR", "hp": 290, "damage": 30, "speed": 5.7, "detect_range": 15.0, "attack_range": 2.1,
		"xp": 85, "min_coins": 42, "max_coins": 56, "scale": 1.0,
		"prey_targets": ["wild_deer", "giant_elk"], "predator_flee": [],
		"drops": [
			{"mat": "dire_wolf_fang", "min": 1, "max": 2, "chance": 0.95},
			{"mat": "wolf_pelt", "min": 2, "max": 2, "chance": 0.80}
		]
	},
	"ironhide_rhino": {
		"id": "ironhide_rhino", "name": "Ironhide Rhino", "level": 16, "rarity": "Elite",
		"category": "Legendary", "habitat": "Mountains", "behavior": "Armored Brute • Heavy Horn Charge",
		"behavior_mode": "TERRITORIAL", "hp": 340, "damage": 32, "speed": 3.9, "detect_range": 11.0, "attack_range": 2.3,
		"xp": 95, "min_coins": 46, "max_coins": 60, "scale": 1.0,
		"prey_targets": [], "predator_flee": [],
		"drops": [
			{"mat": "ironhide_horn", "min": 1, "max": 2, "chance": 0.95},
			{"mat": "troll_hide", "min": 1, "max": 1, "chance": 0.50}
		]
	},
	"ancient_spirit_stag": {
		"id": "ancient_spirit_stag", "name": "Ancient Spirit Stag", "level": 18, "rarity": "Legendary",
		"category": "Legendary", "habitat": "Rare Wilderness", "behavior": "Sacred Guardian • Ethereal Surge",
		"behavior_mode": "DEFENSIVE", "hp": 420, "damage": 34, "speed": 5.2, "detect_range": 14.0, "attack_range": 2.4,
		"xp": 135, "min_coins": 62, "max_coins": 84, "scale": 1.0,
		"prey_targets": [], "predator_flee": [],
		"drops": [
			{"mat": "spirit_stag_essence", "min": 1, "max": 2, "chance": 1.0},
			{"mat": "elk_antler", "min": 2, "max": 2, "chance": 0.75}
		]
	},
	"ancient_wyvern": {
		"id": "ancient_wyvern", "name": "Ancient Wyvern", "level": 20, "rarity": "Legendary",
		"category": "Legendary", "habitat": "Rare Wilderness", "behavior": "Legendary Apex • Winged Inferno",
		"behavior_mode": "HOSTILE", "hp": 560, "damage": 40, "speed": 5.0, "detect_range": 18.0, "attack_range": 2.8,
		"xp": 200, "min_coins": 80, "max_coins": 100, "scale": 1.0,
		"prey_targets": [], "predator_flee": [],
		"drops": [
			{"mat": "wyvern_scale", "min": 2, "max": 2, "chance": 1.0},
			{"mat": "wyvern_claw", "min": 1, "max": 2, "chance": 0.85}
		]
	}
}

# Only animals permitted inside Town
const TOWN_CRITTERS := {
	"town_chicken": {"id": "town_chicken", "name": "Town Chicken", "level": 1, "speed": 1.9},
	"town_mouse": {"id": "town_mouse", "name": "Town Mouse", "level": 1, "speed": 2.8}
}

const CRAFT_RECIPES := [
	{
		"id": "leather_armor", "name": "Hardened Leather Armor", "slot": "armor",
		"min_level": 1, "coin_cost": 10,
		"ingredients": {"rabbit_fur": 2, "deer_hide": 1},
		"bonus_hp": 35, "bonus_def": 4, "bonus_atk": 0, "bonus_spd": 0.0,
		"desc": "+35 Max HP, +4 Defense. Reinforced woodland traveler hide."
	},
	{
		"id": "swift_boots", "name": "Windstrider Hunter Boots", "slot": "boots",
		"min_level": 2, "coin_cost": 22,
		"ingredients": {"fox_pelt": 1, "eagle_feather": 2},
		"bonus_hp": 10, "bonus_def": 5, "bonus_atk": 0, "bonus_spd": 1.2,
		"desc": "+1.2 Move Speed, +5 Defense, +10 HP. Featherlight silent sprint."
	},
	{
		"id": "wolf_armor", "name": "Wolfscale Brigandine", "slot": "armor",
		"min_level": 3, "coin_cost": 28,
		"ingredients": {"wolf_pelt": 2, "boar_tusk": 2},
		"bonus_hp": 65, "bonus_def": 8, "bonus_atk": 0, "bonus_spd": 0.0,
		"desc": "+65 Max HP, +8 Defense. Savage fur-lined tusk plates."
	},
	{
		"id": "hunting_talisman", "name": "Apex Hunter Talisman", "slot": "accessory",
		"min_level": 4, "coin_cost": 40,
		"ingredients": {"goat_horn": 2, "spider_silk": 1, "venom_gland": 1},
		"bonus_hp": 20, "bonus_def": 3, "bonus_atk": 6, "bonus_spd": 0.3,
		"desc": "+6 Attack Damage, +3 Defense, +20 HP. Sharpens strikes & drop luck."
	},
	{
		"id": "fang_blade_edge", "name": "Frostfang Edge Upgrade", "slot": "accessory",
		"min_level": 5, "coin_cost": 52,
		"ingredients": {"frost_wolf_fang": 2, "elk_antler": 1},
		"bonus_hp": 0, "bonus_def": 0, "bonus_atk": 12, "bonus_spd": 0.4,
		"desc": "+12 Attack Damage, +0.4 Speed. Crystalline wolf-fang whetstone."
	},
	{
		"id": "bear_protection_gear", "name": "Bearguard Heavy Gear", "slot": "armor",
		"min_level": 6, "coin_cost": 65,
		"ingredients": {"bear_claw": 2, "crocodile_scale": 2, "troll_hide": 1},
		"bonus_hp": 115, "bonus_def": 14, "bonus_atk": 2, "bonus_spd": 0.0,
		"desc": "+115 Max HP, +14 Defense, +2 ATK. Heavy plated hide."
	},
	{
		"id": "spirit_mantle", "name": "Ancient Spirit Cloak", "slot": "armor",
		"min_level": 8, "coin_cost": 95,
		"ingredients": {"spirit_stag_essence": 1, "dire_wolf_fang": 2},
		"bonus_hp": 165, "bonus_def": 18, "bonus_atk": 6, "bonus_spd": 0.5,
		"desc": "+165 Max HP, +18 Defense, +6 ATK. Ethereal guardian vestment."
	},
	{
		"id": "wyvern_slayer_blade", "name": "Wyvernforged Warblade", "slot": "accessory",
		"min_level": 10, "coin_cost": 140,
		"ingredients": {"wyvern_scale": 2, "wyvern_claw": 1, "ironhide_horn": 1},
		"bonus_hp": 40, "bonus_def": 8, "bonus_atk": 24, "bonus_spd": 0.6,
		"desc": "+24 Attack Damage, +8 Defense, +40 HP. Apex draconic weapon bond."
	}
]

const HUNT_QUESTS := [
	{
		"id": "q_wolf_pack", "title": "Forest Wolf Cull",
		"desc": "Hunt 3 Grey Wolves prowling the outer Forest perimeter.",
		"type": "kill", "target_id": "grey_wolf", "required": 3,
		"reward_coins": 25, "reward_xp": 60, "reward_mat": "deer_hide", "reward_qty": 2
	},
	{
		"id": "q_pelt_supply", "title": "Trapper's Pelt Order",
		"desc": "Bring 3 Fox Pelts to outfit the southern watch.",
		"type": "collect", "target_id": "fox_pelt", "required": 3,
		"reward_coins": 30, "reward_xp": 55, "reward_mat": "boar_tusk", "reward_qty": 2
	},
	{
		"id": "q_swamp_threat", "title": "Eastern River Stalkers",
		"desc": "Defeat 2 Marsh Crocodiles along the eastern riverbanks.",
		"type": "kill", "target_id": "marsh_crocodile", "required": 2,
		"reward_coins": 55, "reward_xp": 110, "reward_mat": "venom_gland", "reward_qty": 1
	},
	{
		"id": "q_rare_stalker", "title": "Peak Alpha Hunt",
		"desc": "Track and defeat 1 Dire Wolf in the Rare Wilderness.",
		"type": "kill", "target_id": "dire_wolf", "required": 1,
		"reward_coins": 85, "reward_xp": 180, "reward_mat": "ironhide_horn", "reward_qty": 1
	},
	{
		"id": "q_legend_wyvern", "title": "Legend of the Outer Peak",
		"desc": "Slay the Ancient Wyvern roosting in the outer peaks.",
		"type": "kill", "target_id": "ancient_wyvern", "required": 1,
		"reward_coins": 160, "reward_xp": 350, "reward_mat": "spirit_stag_essence", "reward_qty": 1
	}
]

const HABITAT_ZONES := {
	"Forest": {"center": Vector3(-58.0, 0.0, 56.0), "hint": "Woodland trails beyond West/South gates (~45–135m)"},
	"Mountains": {"center": Vector3(-115.0, 0.0, -95.0), "hint": "High alpine ridges in NW & SE peaks (~115–210m)"},
	"Swamp & Rivers": {"center": Vector3(85.0, 0.0, 52.0), "hint": "Eastern River valley beyond the Stone Bridge (X ≈ 85m)"},
	"Caves": {"center": Vector3(115.0, 0.0, -102.0), "hint": "Deep rock cavern outcrops in NE highlands (~145m)"},
	"Rare Wilderness": {"center": Vector3(-135.0, 0.0, 128.0), "hint": "Outer Wilderness sanctuaries (~165–205m)"}
}


static func get_species(species_id: String) -> Dictionary:
	return SPECIES.get(species_id, {})


static func get_material(mat_id: String) -> Dictionary:
	return MATERIALS.get(mat_id, {})


static func get_recipe(recipe_id: String) -> Dictionary:
	for r in CRAFT_RECIPES:
		if r["id"] == recipe_id:
			return r
	return {}


static func roll_coins(species_id: String) -> int:
	var sp := get_species(species_id)
	if sp.is_empty():
		return 0
	return randi_range(int(sp.get("min_coins", 2)), int(sp.get("max_coins", 4)))


static func roll_drops(species_id: String, extra_luck: float = 0.0) -> Array[Dictionary]:
	var sp := get_species(species_id)
	var out: Array[Dictionary] = []
	if sp.is_empty():
		return out
	var table: Array = sp.get("drops", [])
	for d in table:
		var chance := clampf(float(d.get("chance", 1.0)) + extra_luck, 0.0, 1.0)
		if randf() <= chance:
			var qty := randi_range(int(d.get("min", 1)), int(d.get("max", 1)))
			if qty > 0:
				out.append({"mat_id": str(d["mat"]), "qty": qty})
	# Ensure common-feel guarantee on rare chance miss so hunts feel rewarding
	if out.is_empty() and not table.is_empty():
		out.append({"mat_id": str(table[0]["mat"]), "qty": int(table[0].get("min", 1))})
	return out
