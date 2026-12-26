class_name LeaderboardList
extends Control
## All loaded players inside of a [ScrollContainer], drawn with only a few rows.
##
## A row with its labels takes about two milliseconds to create, so a page of 50 would stop the
## picture. Instead there are only as many rows as fit on the screen. One that leaves at the top comes
## back at the bottom with the next player. So 5000 players are as fast as 10.

const ROW: PackedScene = preload("res://Instances/Menus/leaderboard_row.tscn")
const ROW_HEIGHT: float = 52.0
## From one row to the next.
const ROW_STEP: float = 56.0
## Enough for the usual size. Made in advance, while the screen is still closed.
const PREPARED_ROWS: int = 9

@export var scroll: ScrollContainer

var _entries: Array[LeaderboardEntry] = []
## Position in [member _entries] by id.
var _indices: Dictionary[String, int] = {}
var _rows: Array[LeaderboardRow] = []


func _ready() -> void:
	for i: int in PREPARED_ROWS:
		_add_row()
	scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: _arrange())
	scroll.resized.connect(_arrange)
	resized.connect(_arrange)


## Leaves out players that are already in the list: somebody who is overtaken while the list is being
## read would appear twice.
func append(entries: Array[LeaderboardEntry]) -> void:
	for entry: LeaderboardEntry in entries:
		if not _indices.has(entry.id):
			_indices[entry.id] = _entries.size()
			_entries.append(entry)
	_resize()


func clear() -> void:
	_entries.clear()
	_indices.clear()
	_resize()


func count() -> int:
	return _entries.size()


## Returns null if this player has not been loaded.
func find(id: String) -> LeaderboardEntry:
	return _entries[_indices[id]] if _indices.has(id) else null


func _add_row() -> void:
	var row: LeaderboardRow = ROW.instantiate()
	row.hide()
	add_child(row)
	_rows.append(row)


func _resize() -> void:
	custom_minimum_size.y = maxf(_entries.size() * ROW_STEP - (ROW_STEP - ROW_HEIGHT), 0.0)
	_arrange()


## Player number n always uses row number n modulo the number of rows, so while scrolling only the
## rows that come in have to change.
func _arrange() -> void:
	while _rows.size() < ceili(scroll.size.y / ROW_STEP) + 1:
		_add_row()
	var first: int = floori(scroll.scroll_vertical / ROW_STEP)
	for index: int in range(first, first + _rows.size()):
		var row: LeaderboardRow = _rows[index % _rows.size()]
		row.visible = index < _entries.size()
		if row.visible:
			row.position = Vector2(0.0, index * ROW_STEP)
			row.size = Vector2(size.x, ROW_HEIGHT)
			row.show_entry(_entries[index], Leaderboard.is_own(_entries[index]))
