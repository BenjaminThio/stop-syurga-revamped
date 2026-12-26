class_name AttackCatalog
extends RefCounted
## All attacks in the order of the story. To add one, write a [BattleAttack] and add a line here:
## the story and the single attack menu both read this list.

const BONE_CURVE: PackedScene = preload("res://Instances/Attacks/bone_curve.tscn")
const LEGS: PackedScene = preload("res://Instances/Attacks/legs.tscn")
const COLORED_BONES: PackedScene = preload("res://Instances/Attacks/colored_bones.tscn")

const WIDE: Rect2 = Rect2(440.0, 336.0, 272.0, 192.0)
const SHIELD: Rect2 = Rect2(528.0, 272.0, 96.0, 96.0)
const TALL: Rect2 = Rect2(440.0, 240.0, 272.0, 278.0)
const DISCO: Rect2 = Rect2(464.0, 336.0, 224.0, 192.0)

static var _specs: Array[AttackSpec] = []


static func count() -> int:
	return _all().size()


static func at(index: int) -> AttackSpec:
	return _all()[index]


static func title(index: int) -> String:
	return at(index).title


static func soul_color(index: int) -> Color:
	return Soul.COLORS[at(index).soul_form]


static func _all() -> Array[AttackSpec]:
	if _specs.is_empty():
		_specs = _create_all()
	return _specs


static func _create_all() -> Array[AttackSpec]:
	return [
		AttackSpec.new("BONE_CURVE", WIDE, Soul.Form.INTEGRITY, 1.0,
				func() -> BattleAttack: return AnimatedAttack.new(BONE_CURVE, true)),
		AttackSpec.new("RANDOM_NORMAL_SPEAR", SHIELD, Soul.Form.KINDNESS, 1.0,
				func() -> BattleAttack: return RandomSpearsAttack.new(50, 0)),
		AttackSpec.new("RANDOM_YELLOW_SPEAR", SHIELD, Soul.Form.KINDNESS, 1.0,
				func() -> BattleAttack: return RandomSpearsAttack.new(0, 20)),
		AttackSpec.new("METTATON_LEG", TALL, Soul.Form.JUSTICE, 1.0,
				func() -> BattleAttack: return AnimatedAttack.new(LEGS, false)),
		AttackSpec.new("REWINDABLE_METTATON_LEG", TALL, Soul.Form.JUSTICE, 1.0,
				func() -> BattleAttack: return AnimatedAttack.new(LEGS, false, true)),
		AttackSpec.new("RANDOM_SPIDER", WIDE, Soul.Form.PERSEVERANCE, 0.0,
				func() -> BattleAttack: return RandomSpidersAttack.new()),
		AttackSpec.new("DISCO_BALL_WHITE_LIGHT_AND_BLUE", DISCO, Soul.Form.JUSTICE, 0.0,
				func() -> BattleAttack: return DiscoAttack.new(300.0, false)),
		AttackSpec.new("REWINDABLE_FALLING_BLOCK_AND_BOMB", Rect2(504.0, 336.0, 144.0, 192.0), Soul.Form.JUSTICE, 0.0,
				func() -> BattleAttack: return FallingAttack.new(7, 10.0, 8.0, FallingAttack.blocks_and_bombs, Tween.TRANS_SINE)),
		AttackSpec.new("FALLING_BARRIER_AND_BOMB", Rect2(536.0, 336.0, 80.0, 192.0), Soul.Form.JUSTICE, 0.0,
				func() -> BattleAttack: return FallingAttack.new(15, 24.0, 0.0, FallingAttack.bomb_and_barrier, Tween.TRANS_LINEAR)),
		AttackSpec.new("BOOMERANG_CROISSANT", WIDE, Soul.Form.PERSEVERANCE, 0.0,
				func() -> BattleAttack: return CroissantAttack.new()),
		AttackSpec.new("SPIDER_GAP", WIDE, Soul.Form.PERSEVERANCE, 0.0,
				func() -> BattleAttack: return SpiderGapAttack.new()),
		AttackSpec.new("BONE_LIGHT_BLUE_AND_ORANGE", Rect2(384.0, 336.0, 384.0, 192.0), Soul.Form.INTEGRITY, 1.0,
				func() -> BattleAttack: return AnimatedAttack.new(COLORED_BONES, true)),
		AttackSpec.new("FIREBALL", Rect2(432.0, 240.0, 288.0, 288.0), Soul.Form.DETERMINATION, 0.0,
				func() -> BattleAttack: return FireHandAttack.new()),
		AttackSpec.new("FLYING_SPEAR", Rect2(448.0, 256.0, 256.0, 272.0), Soul.Form.DETERMINATION, 0.0,
				func() -> BattleAttack: return WhiteSpearsAttack.new()),
		AttackSpec.new("RANDOM_NORMAL_AND_YELLOW_SPEAR", SHIELD, Soul.Form.KINDNESS, 1.0,
				func() -> BattleAttack: return RandomSpearsAttack.new(50, 20)),
		AttackSpec.new("FAST_NORMAL_AND_YELLOW_SPEAR", SHIELD, Soul.Form.KINDNESS, 0.0,
				func() -> BattleAttack: return SpearPatternAttack.new(SpearPatternAttack.fast_volleys())),
		AttackSpec.new("OMNIDIRECTIONAL_NORMAL_AND_OPPOSITE_YELLOW_SPEAR", SHIELD, Soul.Form.KINDNESS, 0.0,
				func() -> BattleAttack: return SpearPatternAttack.new(SpearPatternAttack.all_around())),
		AttackSpec.new("DISCO_BALL_WHITE_AND_LIGHT_BLUE_AND_ORANGE", DISCO, Soul.Form.JUSTICE, 0.0,
				func() -> BattleAttack: return DiscoAttack.new(200.0, true)),
		AttackSpec.new("RISING_SPEAR", Rect2(533.0, 424.0, 86.0, 105.0), Soul.Form.DETERMINATION, 0.0,
				func() -> BattleAttack: return RisingSpearsAttack.new()),
		AttackSpec.new("SPEAR_SWIRL", Rect2(192.0, 192.0, 768.0, 337.0), Soul.Form.DETERMINATION, 0.0,
				func() -> BattleAttack: return SwirlAttack.new()),
	]
