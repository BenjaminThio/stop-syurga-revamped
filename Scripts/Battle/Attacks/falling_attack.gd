class_name FallingAttack
extends BattleAttack
## Rows of blocks, bombs or barriers fall through the box. Can be rewound like a video tape.

const BLOCK: PackedScene = preload("res://Instances/Projectiles/block.tscn")
const BOMB: PackedScene = preload("res://Instances/Projectiles/bomb.tscn")
const BARRIER: PackedScene = preload("res://Instances/Projectiles/barrier.tscn")
const SIZES: Dictionary[PackedScene, Vector2] = {
	BLOCK: Vector2(38.0, 38.0),
	BOMB: Vector2(38.0, 47.0),
	BARRIER: Vector2(34.0, 37.0),
}
const PIECE_GAP: float = 4.0
const ROW_GAP: float = 300.0
const ROW_HEIGHT: float = 46.5
const SCREEN_HEIGHT: float = 648.0

var _row_count: int
var _fall_time: float
## 0 means that it is not rewound.
var _rewind_time: float
var _make_row: Callable
var _transition: Tween.TransitionType


## [param make_row] returns the scenes of one row, from left to right.
func _init(row_count: int, fall_time: float, rewind_time: float, make_row: Callable, transition: Tween.TransitionType) -> void:
	_row_count = row_count
	_fall_time = fall_time
	_rewind_time = rewind_time
	_make_row = make_row
	_transition = transition


## Four pieces with at least one block and at least one bomb.
static func blocks_and_bombs() -> Array[PackedScene]:
	var row: Array[PackedScene] = [BLOCK, BOMB]
	for i: int in 2:
		row.append(BLOCK if randf() < 0.5 else BOMB)
	row.shuffle()
	return row


static func bomb_and_barrier() -> Array[PackedScene]:
	var row: Array[PackedScene] = [BOMB, BARRIER]
	row.shuffle()
	return row


func _perform() -> void:
	var rows: Node2D = _build_rows()
	var is_rewound: bool = _rewind_time > 0.0
	var top: float = ROW_GAP - (ROW_HEIGHT + ROW_GAP) * _row_count
	rows.position.y = top
	add_child(rows)
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(_transition)
	tween.tween_property(rows, ^"position:y", SCREEN_HEIGHT / 1.5 if is_rewound else SCREEN_HEIGHT, _fall_time)
	if is_rewound:
		box.recorder.show_play()
		tween.tween_callback(box.recorder.show_rewind)
		tween.tween_property(rows, ^"position:y", top, _rewind_time)
	await tween.finished


func _exit_tree() -> void:
	super()
	box.recorder.turn_off()


func _build_rows() -> Node2D:
	var rows: Node2D = Node2D.new()
	for row_index: int in _row_count:
		var row: Array[PackedScene] = _make_row.call()
		var total_width: float = PIECE_GAP * (row.size() - 1)
		for scene: PackedScene in row:
			total_width += SIZES[scene].x
		var x: float = box.center().x - total_width / 2.0
		for scene: PackedScene in row:
			var piece: HitBox = scene.instantiate()
			piece.position = Vector2(x, row_index * (ROW_HEIGHT + ROW_GAP)) + SIZES[scene] / 2.0
			rows.add_child(piece)
			x += SIZES[scene].x + PIECE_GAP
	return rows
