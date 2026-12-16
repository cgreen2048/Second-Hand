class_name Definitions
extends RefCounted

const PLAYER_ONE = 1
const PLAYER_TWO = 2

const COLLISION_MASK_CARD = 1
const COLLISION_MASK_CARD_SLOT = 2
const COLLISION_MASK_PILE = 4
const COLLISION_MASK_INTERACTIVE = COLLISION_MASK_CARD | COLLISION_MASK_CARD_SLOT | COLLISION_MASK_PILE

enum CardType {
	BOARD,
	SPELL
}

enum SpecialEffects {
	START_TURN,
	FALTER,
	DEATHTOUCH,
	RETALIATION,
	PIERCING,
	BONUS,
}

const EFFECT_STYLES := {
	SpecialEffects.START_TURN: ["start_turn", "#FFB333", ""],
	SpecialEffects.FALTER: ["falter", "#FFB333", "Puts blocker in Faltered status"],
	SpecialEffects.DEATHTOUCH: ["deathtouch", "#D5A2FF", "Kills anything that it attacks"],
	SpecialEffects.RETALIATION: ["retaliation", "#bec4ca", "When [color=#79EBCB]blocking[/color], \ntakes its killer down with it"],
	SpecialEffects.PIERCING: ["piercing", "#FF7795", "The defender must block any \nleftover [color=#FF9B63]attack damage[/color] or take HP damage"],
	SpecialEffects.BONUS: ["bonus", "#4EA847", ""],
}

const ADJACENCY_EFFECT_COLOR := "#F4F2ED"
const ADJACENCY_EFFECT_LABEL := "[img=16x16]res://Assets/UI/effect_adjacency.png[/img] [b][color=" + ADJACENCY_EFFECT_COLOR + "]Adjacent Cards[/color][/b]"

static func format_effect(effect: SpecialEffects, label: String) -> String:
	var style: Array = EFFECT_STYLES[effect]
	return "[img=16x16]res://Assets/UI/effect_%s.png[/img] [b][color=%s]%s[/color][/b]: %s" % [style[0], style[1], label, "" if label == "Faltered" else style[2]]

const CARDS = {
	"knight": {
		"display_name": "Knight",
		"texture": preload("res://textures/CardSprites/ComposedCards/Knight.png"),
		"adjacency_effects": Vector2i.ZERO,
		"attack": 4,
		"block": 3,
		"special_effects": {
			SpecialEffects.PIERCING: 1
		},
		"card_type": CardType.BOARD
	},
	"warden": {
		"display_name": "Warden",
		"texture": preload("res://textures/CardSprites/ComposedCards/Warden.png"),
		"adjacency_effects": Vector2i.ZERO,
		"attack": 1,
		"block": 5,
		"special_effects": {},
		"card_type": CardType.BOARD
	},
	"cave_bat": {
		"display_name": "Cave Bat",
		"texture": preload("res://textures/CardSprites/ComposedCards/medieval-bat.png"),
		"adjacency_effects": Vector2i.ZERO,
		"attack": 1,
		"block": 1,
		"special_effects": {
			SpecialEffects.FALTER: 1
		},
		"card_type": CardType.BOARD
	},
	"swordsman": {
		"display_name": "Swordsman",
		"texture": preload("res://textures/CardSprites/ComposedCards/medieval-swordsman.png"),
		"attack": 3,
		"block": 4,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {},
		"card_type": CardType.BOARD
	},
	"striker": {
		"display_name": "Striker",
		"texture": preload("res://textures/CardSprites/ComposedCards/Striker.png"),
		"attack": 5,
		"block": 2,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {},
		"card_type": CardType.BOARD
	},
	"skeleton": {
		"display_name": "Skeleton",
		"texture": preload("res://textures/CardSprites/ComposedCards/Skeleton.png"),
		"attack": 0,
		"block": 4,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.RETALIATION: 1, SpecialEffects.START_TURN: Vector2i(0, -1)},
		"card_type": CardType.BOARD
	},
	"archer": {
		"display_name": "Archer",
		"texture": preload("res://textures/CardSprites/ComposedCards/Archer.png"),
		"attack": 5,
		"block": 1,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.PIERCING: 1},
		"card_type": CardType.BOARD
	},
	"skeleton_archer": {
		"display_name": "Skeleton Archer",
		"texture": preload("res://textures/CardSprites/ComposedCards/SkeletonArcher.png"),
		"attack": 6,
		"block": 1,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.PIERCING: 1, SpecialEffects.START_TURN: Vector2i(-2, 0)},
		"card_type": CardType.BOARD
	},
	"ghost": {
		"display_name": "Ghost",
		"texture": preload("res://textures/CardSprites/ComposedCards/medieval-ghost.png"),
		"attack": 1,
		"block": 1,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.DEATHTOUCH: 1},
		"card_type": CardType.BOARD
	},
	"paladin": {
		"display_name": "Paladin",
		"texture": preload("res://textures/CardSprites/ComposedCards/Paladin.png"),
		"attack": 3,
		"block": 3,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.RETALIATION: 1},
		"card_type": CardType.BOARD
	},
	"elf_archer": {
		"display_name": "Elf Archer",
		"texture": preload("res://textures/CardSprites/ComposedCards/ElfArcher.png"),
		"attack": 2,
		"block": 2,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.FALTER: 1},
		"card_type": CardType.BOARD
	},
	# Scaling threats start weak and reward surviving multiple owner turns.
	"quickslasher": {
		"display_name": "Quickslasher",
		"texture": preload("res://textures/CardSprites/ComposedCards/Quickslasher.png"),
		"attack": 1,
		"block": 2,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.START_TURN: Vector2i(1, 0)},
		"card_type": CardType.BOARD
	},
	"golem": {
		"display_name": "Golem",
		"texture": preload("res://textures/CardSprites/ComposedCards/medieval-golem.png"),
		"attack": 0,
		"block": 3,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.START_TURN: Vector2i(0, 1)},
		"card_type": CardType.BOARD
	},
	"lightsmith": {
		"display_name": "Lightsmith",
		"texture": preload("res://textures/CardSprites/ComposedCards/Lightsmith.png"),
		"attack": 1,
		"block": 1,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.START_TURN: Vector2i(1, 1)},
		"card_type": CardType.BOARD
	},
	# Immediate power trades away longevity.
	"battle_orc": {
		"display_name": "Battle Orc",
		"texture": preload("res://textures/CardSprites/ComposedCards/Orc.png"),
		"attack": 6,
		"block": 1,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.START_TURN: Vector2i(-2, -1), SpecialEffects.FALTER: 1},
		"card_type": CardType.BOARD
	},
	"Cleaver": {
		"display_name": "Cleaver",
		"texture": preload("res://textures/CardSprites/ComposedCards/Cleaver.png"),
		"attack": 5,
		"block": 1,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.FALTER: 1, SpecialEffects.START_TURN: Vector2i(-1, 0)},
		"card_type": CardType.BOARD
	},
	# Extra actions require protecting a non-attacking, deteriorating support.
	"cat": {
		"display_name": "Cat :)",
		"texture": preload("res://textures/CardSprites/ComposedCards/Cat.png"),
		"attack": 0,
		"block": 0,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.BONUS: 1, SpecialEffects.DEATHTOUCH: 1},
		"card_type": CardType.BOARD
	},
	# Adjacency affects immediate friendly neighbors only.
	"sound_warrior": {
		"display_name": "Sound Warrior",
		"texture": preload("res://textures/CardSprites/ComposedCards/SoundWarrior.png"),
		"attack": 2,
		"block": 2,
		"adjacency_effects": Vector2i(1, 0),
		"special_effects": {},
		"card_type": CardType.BOARD
	},
	"shield_bearer": {
		"display_name": "Shield Bearer",
		"texture": preload("res://textures/CardSprites/ComposedCards/ShieldBearer.png"),
		"attack": 1,
		"block": 1,
		"adjacency_effects": Vector2i(0, 2),
		"special_effects": {},
		"card_type": CardType.BOARD
	},
	"battle_commander": {
		"display_name": "Battle Commander",
		"texture": preload("res://textures/CardSprites/ComposedCards/BattleCommander.png"),
		"attack": 2,
		"block": 2,
		"adjacency_effects": Vector2i(2, 1),
		"special_effects": {},
		"card_type": CardType.BOARD
	},
	"reckless_mutt": {
		"display_name": "Reckless Mutt",
		"texture": preload("res://textures/CardSprites/ComposedCards/medieval-wolf.png"),
		"attack": 3,
		"block": 3,
		"adjacency_effects": Vector2i(0, -1),
		"special_effects": {SpecialEffects.START_TURN: Vector2i(1, -1)},
		"card_type": CardType.BOARD
	},
	"spell_warden": {
		"display_name": "Spell Warden",
		"texture": preload("res://textures/CardSprites/ComposedCards/SpellWarden.png"),
		"attack": 0,
		"block": 2,
		"adjacency_effects": Vector2i(-1, 1),
		"special_effects": {SpecialEffects.BONUS: 1},
		"card_type": CardType.BOARD
	},
	"hammerer": {
		"display_name": "Hammerer",
		"texture": preload("res://textures/CardSprites/ComposedCards/Hammerer.png"),
		"attack": 5,
		"block": 4,
		"adjacency_effects": Vector2i.ZERO,
		"special_effects": {SpecialEffects.START_TURN: Vector2i(-1, -2)},
		"card_type": CardType.BOARD
	}
}


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
