class_name YourRankBar
extends VBoxContainer
## The line of this player below the ranking. It stays visible while the others are scrolled.

@onready var _status: LocalizedLabel = %Status
@onready var _row: LeaderboardRow = %OwnRow
@onready var _hint: Label = %NotPlayed


## [param own] is null if the line of the player is not among the [param loaded] first ones.
## [param is_outdated] means that a new record has been sent since they were loaded.
func refresh(own: LeaderboardEntry, loaded: int, is_complete: bool, is_outdated: bool) -> void:
	var record: LeaderboardRecord = Leaderboard.record
	var has_played: bool = record.highest_exp > 0
	_row.visible = has_played
	_hint.visible = not has_played
	_status.visible = has_played and record.is_pending()
	if not has_played:
		return
	_status.show_text(&"LEADERBOARD_SENDING" if Leaderboard.is_submitting else &"LEADERBOARD_NOT_SENT")
	if is_outdated:
		_row.show_player("#%d" % record.last_rank, record.last_rank, record.player_name, record.highest_exp, true)
		return
	if own != null:
		_row.show_player("#%d" % own.rank, own.rank, own.name, record.highest_exp, true)
		return
	_row.show_player(_guess_rank(record, loaded, is_complete), 0, record.player_name, record.highest_exp, true)


## The server tells the place of a player only after a submission. It may have changed since then,
## but it is certainly behind everybody who has been loaded.
func _guess_rank(record: LeaderboardRecord, loaded: int, is_complete: bool) -> String:
	if is_complete or record.leaderboard_player_id.is_empty():
		return "-"
	return "#%d" % record.last_rank if record.last_rank > loaded else "%d+" % loaded
