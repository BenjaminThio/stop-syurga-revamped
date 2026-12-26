class_name LeaderboardRow
extends PanelContainer
## One line of the ranking: place, name and EXP.

## Theme type of the badge and colour of the name. Everybody else gets the last ones.
const BADGES: Array[StringName] = [&"GoldBadge", &"SilverBadge", &"BronzeBadge", &"PlainBadge"]
const NAME_COLORS: PackedColorArray = [Color(1.0, 0.85, 0.35), Color(0.85, 0.89, 0.93), Color(0.93, 0.65, 0.42), Color.WHITE]
const MEDALS: int = 3
const RANK_COLOR: Color = Color(0.65, 0.65, 0.65)
const OWN_COLOR: Color = Color.YELLOW
## In a narrower line the name needs the place of the word "YOU".
const WIDTH_FOR_YOU: float = 560.0

var _entry: LeaderboardEntry
var _is_marked: bool = false

@onready var _badge: PanelContainer = %Badge
@onready var _rank: Label = %Rank
@onready var _name: Label = %Name
@onready var _you: Label = %You
@onready var _score: Label = %Score


func _ready() -> void:
	resized.connect(_refresh_mark)


func show_entry(entry: LeaderboardEntry, is_own: bool) -> void:
	if entry == _entry and is_own == _is_marked:
		return
	_entry = entry
	show_player("#%d" % entry.rank, entry.rank, entry.name, entry.score, is_own)
	_is_marked = is_own
	_refresh_mark()


## [param rank_text] can also be something like "50+". [param rank] only decides about the medal.
func show_player(rank_text: String, rank: int, player_name: String, score: int, is_own: bool) -> void:
	var medal: int = rank - 1 if rank >= 1 and rank <= MEDALS else MEDALS
	theme_type_variation = &"OwnRow" if is_own else &"Row"
	_badge.theme_type_variation = BADGES[medal]
	_rank.text = rank_text
	_rank.add_theme_color_override(&"font_color", Color.BLACK if medal < MEDALS else OWN_COLOR if is_own else RANK_COLOR)
	_name.text = player_name
	_name.add_theme_color_override(&"font_color", OWN_COLOR if is_own else NAME_COLORS[medal])
	_score.text = LeaderboardEntry.format_number(score)


func _refresh_mark() -> void:
	_you.visible = _is_marked and size.x >= WIDTH_FOR_YOU
