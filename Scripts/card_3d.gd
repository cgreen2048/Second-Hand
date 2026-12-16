class_name Card3D
extends InteractiveElement3D

const EFFECT_ROW_SPACING = 0.04
const FACE_DOWN_PITCH = PI / 2.0

@onready var card_death: Sprite3D = $CardDeath

var definition_id : String
var display_name : String
var base_attack: int = 0
var base_block: int = 0
# Outgoing left/right modifiers, separate from special abilities and received stats.
var adjacency_effects: Vector2i = Vector2i.ZERO
var adjacency_stat_modifier: Vector2i = Vector2i.ZERO
var attack: int:
	get:
		return maxi(0, base_attack + adjacency_stat_modifier.x)
	set(value):
		base_attack = maxi(0, value)
var block: int:
	get:
		return maxi(0, base_block + adjacency_stat_modifier.y)
	set(value):
		base_block = maxi(0, value)
var card_type = null
# Effect type -> magnitude. Each card owns its own mutable collection.
var special_effects: Dictionary[Definitions.SpecialEffects, Variant] = {}
var falter_turns_remaining: int = 0

var card_slot : CardSlot3D = null
var index: int:
	get:
		return card_slot.index if card_slot != null else -1
var player_number : int = 0

var movement_tween : Tween
var stored_position: Vector3:
	set(value):
		stored_position = value
		animate_to_position(value)

@onready var attack_value_label : Label3D = $AttackValue
@onready var block_value_label : Label3D = $BlockValue
@onready var faltered_status_icon: Sprite3D = $Faltered
@onready var special_effects_list: Node3D = $SpecialEffectsList

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	update_card_labels()
	update_special_effect_indicators()

func update_special_effect_indicators() -> void:
	var effects := Definitions.SpecialEffects
	var styles := Definitions.EFFECT_STYLES
	var start_turn_change: Vector2i = special_effects.get(effects.START_TURN, Vector2i.ZERO)
	var bonus_actions: int = special_effects.get(effects.BONUS, 0)
	var rows := {
		&"StartTurn": [special_effects.has(effects.START_TURN),
			"Start Turn", styles[effects.START_TURN][1]],
		&"AdjacencyEffects": [adjacency_effects != Vector2i.ZERO,
			"Adj. Cards", Definitions.ADJACENCY_EFFECT_COLOR],
		&"Bonus": [special_effects.has(effects.BONUS), "Bonus", styles[effects.BONUS][1]],
		&"Retaliation": [special_effects.has(effects.RETALIATION), "Retaliation", styles[effects.RETALIATION][1]],
		&"Deathtouch": [special_effects.has(effects.DEATHTOUCH), "Deathtouch", styles[effects.DEATHTOUCH][1]],
		&"Piercing": [special_effects.has(effects.PIERCING), "Piercing", styles[effects.PIERCING][1]],
		&"Falter": [special_effects.has(effects.FALTER), "Falter", styles[effects.FALTER][1]],
	}
	var offset := 0.0
	for row: Node3D in special_effects_list.get_children():
		var effect_row: Array = rows[row.name]
		row.visible = effect_row[0]
		if row.visible:
			var label: Label3D = row.get_node("Label")
			label.text = effect_row[1]
			label.modulate = Color.html(effect_row[2])
			match row.name:
				&"StartTurn":
					_layout_effect_modifiers(row, label, start_turn_change)
				&"AdjacencyEffects":
					_layout_effect_modifiers(row, label, adjacency_effects)
				&"Bonus":
					var value: Label3D = row.get_node("Value")
					value.text = ": %+d" % bonus_actions
					value.position.x = label.position.x + _stat_label_width(label)
			row.position.y = offset
			offset -= EFFECT_ROW_SPACING


func _layout_effect_modifiers(row: Node3D, label: Label3D, change: Vector2i) -> void:
	var prefix: Label3D = row.get_node("Prefix")
	var attack_modifier: Label3D = row.get_node("AttackModifier")
	var slash: Label3D = row.get_node("Slash")
	var block_modifier: Label3D = row.get_node("BlockModifier")
	attack_modifier.text = "%+d" % change.x
	attack_modifier.modulate = attack_value_label.modulate
	block_modifier.text = "%+d" % change.y
	block_modifier.modulate = block_value_label.modulate
	var left_edge := label.position.x + _stat_label_width(label)
	for part: Label3D in [prefix, attack_modifier, slash, block_modifier]:
		part.position.x = left_edge
		left_edge += _stat_label_width(part)


func update_card_labels() -> void:
	attack_value_label.text = str(attack)
	block_value_label.text = str(block)
	$CardName.text = str(display_name)
	faltered_status_icon.visible = falter_turns_remaining > 0


func _stat_label_width(label: Label3D) -> float:
	var font := label.font if label.font != null else ThemeDB.fallback_font
	return font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size


#func set_face_down(enabled: bool) -> void:
	#face_down = enabled
	#$CardBack.visible = face_down
	#$KnightCard.visible = not face_down
	#$AttackValue.visible = not face_down
	#$BlockValue.visible = not face_down
	#$SpecialEffectsList.visible = not face_down
	#update_card_labels()


func apply_falter() -> void:
	# Existing Falter cannot be refreshed or stacked.
	if falter_turns_remaining == 0:
		falter_turns_remaining = 2
		update_card_labels()


func setup(id : String, owner : int):
	var definition = Definitions.CARDS[id]

	definition_id = id
	display_name = definition["display_name"]
	$CardFront.texture = definition["texture"]
	attack = definition["attack"]
	block = definition["block"]
	adjacency_effects = definition.get("adjacency_effects", Vector2i.ZERO)
	adjacency_stat_modifier = Vector2i.ZERO
	card_type = definition["card_type"]
	special_effects.assign(definition.get("special_effects", {}))
	falter_turns_remaining = 0
	player_number = owner
	if is_node_ready():
		update_card_labels()
		update_special_effect_indicators()


func take_damage(amount: float) -> bool:
	amount *= get_incoming_damage_multiplier()
	return amount > 0 and amount >= block

func get_incoming_damage_multiplier() -> float:
	return 1.5 if falter_turns_remaining > 0 else 1.0

func get_remaining_piercing_damage(amount: float) -> float:
	var damage_left: float = maxf(0.0, amount - block / get_incoming_damage_multiplier())
	# Fractional absorption must not turn a whole HP result into an extra point.
	return roundf(damage_left) if is_equal_approx(damage_left, roundf(damage_left)) else damage_left

func get_definition_id():
	return definition_id

func get_base_attack():
	return base_attack

func get_base_block():
	return base_block

func animate_to_position(target: Vector3) -> void:
	if movement_tween and movement_tween.is_valid():
		movement_tween.kill()

	movement_tween = create_tween()
	movement_tween.tween_property(self, "global_position", target, 0.2)
