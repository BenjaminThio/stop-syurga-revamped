class_name LeaderboardPanel
extends Control
## The online ranking, opened with "Leaderboard" in the main menu.
##
## Up and down scroll, accept loads everything again and cancel closes. Mouse and fingers can scroll
## and use the buttons. The next page is loaded when the end of the list comes near.

signal closed

enum View { LOADING, LIST, EMPTY, FAILED }

const MESSAGES: Dictionary[LasmaAnswer.Problem, StringName] = {
	LasmaAnswer.Problem.NO_CONNECTION: &"LEADERBOARD_NO_CONNECTION",
	LasmaAnswer.Problem.WRONG_KEY: &"LEADERBOARD_WRONG_KEY",
	LasmaAnswer.Problem.CLOSED: &"LEADERBOARD_CLOSED",
	LasmaAnswer.Problem.NOT_FOUND: &"LEADERBOARD_NOT_FOUND",
	LasmaAnswer.Problem.TOO_MANY_REQUESTS: &"LEADERBOARD_TOO_MANY",
	LasmaAnswer.Problem.SERVER_ERROR: &"LEADERBOARD_SERVER_ERROR",
}
## Widest size of the frame, and what stays free beside the touch controls.
const FRAME_WIDTH: float = 800.0
const FRAME_GAP: float = 8.0
## The title is smaller in a frame that is narrower than this.
const NARROW: float = 640.0
const TITLE_SIZE: int = 32
const NARROW_TITLE_SIZE: int = 22
## One press of a key scrolls one line. After a moment the list keeps moving.
const HOLD_DELAY: float = 0.25
const HOLD_SPEED: float = 1200.0
const SMOOTHING: float = 18.0
## Pixels before the end of the list at which the next page is loaded.
const LOAD_AHEAD: float = 300.0
## A record that is just being sent should already be in the list. But nobody waits longer for it.
const PATIENCE: int = 2000

var _view: View = View.LOADING
## Answers to an older question are ignored.
var _question: int = 0
var _next_cursor: String = ""
var _is_loading_more: bool = false
var _is_waiting_for_record: bool = false
## A new record has been sent, but the player is reading the older list.
var _is_outdated: bool = false
var _has_failed_to_load_more: bool = false

var _is_scrolling: bool = false
var _scroll_position: float = 0.0
var _scroll_target: float = 0.0
var _held_time: float = 0.0
## In milliseconds since the start. Before this time the server does not answer.
var _retry_at: int = 0

@onready var _backdrop: ColorRect = %Backdrop
@onready var _frame: PanelContainer = %Frame
@onready var _title: Label = %Title
@onready var _refresh_button: Button = %Refresh
@onready var _scroll: ScrollContainer = %Scroll
@onready var _list: LeaderboardList = %List
@onready var _more_button: Button = %More
@onready var _message: VBoxContainer = %Message
@onready var _heart: Control = %Heart
@onready var _message_text: LocalizedLabel = %MessageText
@onready var _retry_button: Button = %Retry
@onready var _your_rank: YourRankBar = %YourRank
@onready var _hint: LocalizedLabel = %Hint
@onready var _entrance: Entrance = %Entrance


func _ready() -> void:
	set_process(false)
	set_process_unhandled_input(false)
	Touch.active_changed.connect(_fit)
	Touch.screen_fit.changed.connect(_fit)
	Leaderboard.submission_finished.connect(_on_submission_finished)


func _process(delta: float) -> void:
	_scroll_with_keys(delta)
	if _retry_at > 0:
		_count_down()
	var may_load_more: bool = not (_next_cursor.is_empty() or _is_loading_more or _has_failed_to_load_more)
	if _view == View.LIST and may_load_more and _is_near_end():
		_load_more()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cancel"):
		get_viewport().set_input_as_handled()
		_close()
	elif event.is_action_pressed(&"accept"):
		get_viewport().set_input_as_handled()
		_on_accept()
	elif event.is_action_pressed(&"up"):
		get_viewport().set_input_as_handled()
		_step(-1)
	elif event.is_action_pressed(&"down"):
		get_viewport().set_input_as_handled()
		_step(1)


func open() -> void:
	_fit()
	show()
	set_process(true)
	set_process_unhandled_input(true)
	Controls.way_back = _close
	# A record that could not be sent after the battle gets another chance.
	Leaderboard.submit_pending()
	_load()


func _close() -> void:
	_question += 1
	Controls.way_back = Callable()
	set_process(false)
	set_process_unhandled_input(false)
	Audio.play(&"squeak")
	hide()
	_clear()
	closed.emit()


func _load() -> void:
	_question += 1
	var question: int = _question
	_clear()
	_show_view(View.LOADING, &"LEADERBOARD_LOADING")
	await _wait_for_record()
	if question != _question:
		return
	var answer: LasmaAnswer = await Leaderboard.client.fetch()
	if question != _question:
		return
	if not answer.is_ok():
		_show_problem(answer)
	elif answer.entries.is_empty():
		_show_view(View.EMPTY, &"LEADERBOARD_EMPTY")
	else:
		_show_view(View.LIST)
		_append(answer)
		_entrance.play()


func _wait_for_record() -> void:
	var end: int = Time.get_ticks_msec() + PATIENCE
	_is_waiting_for_record = true
	while Leaderboard.is_submitting and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	_is_waiting_for_record = false


func _load_more() -> void:
	var question: int = _question
	_is_loading_more = true
	_has_failed_to_load_more = false
	_refresh_more_button()
	var answer: LasmaAnswer = await Leaderboard.client.fetch(_next_cursor)
	if question != _question:
		return
	_is_loading_more = false
	if answer.is_ok():
		_append(answer)
	else:
		_has_failed_to_load_more = true
		_wait_with_retry(answer.retry_after)
		_refresh_more_button()


func _append(answer: LasmaAnswer) -> void:
	_next_cursor = answer.next_cursor
	_list.append(answer.entries)
	_refresh_more_button()
	_refresh_own_line()


func _clear() -> void:
	_next_cursor = ""
	_is_loading_more = false
	_has_failed_to_load_more = false
	_retry_at = 0
	_is_outdated = false
	_is_scrolling = false
	_scroll.scroll_vertical = 0
	_list.clear()


func _show_view(view: View, message: StringName = &"", values: Dictionary = {}) -> void:
	_view = view
	_scroll.visible = view == View.LIST
	_message.visible = view != View.LIST
	_heart.visible = view == View.LOADING
	_retry_button.visible = view == View.FAILED
	_refresh_button.disabled = view == View.LOADING
	if not message.is_empty():
		_message_text.show_text(message, values)
	_refresh_own_line()


func _show_problem(answer: LasmaAnswer) -> void:
	_show_view(View.FAILED, MESSAGES[answer.problem], {"seconds": answer.retry_after})
	_wait_with_retry(answer.retry_after)


func _wait_with_retry(seconds: int) -> void:
	_retry_at = Time.get_ticks_msec() + seconds * 1000 if seconds > 0 else 0
	_retry_button.disabled = _retry_at > 0


func _count_down() -> void:
	var seconds: int = _seconds_to_wait()
	if seconds <= 0:
		_wait_with_retry(0)
	if _view == View.FAILED:
		_message_text.show_text(&"LEADERBOARD_TOO_MANY", {"seconds": seconds})
	else:
		_refresh_more_button()


func _seconds_to_wait() -> int:
	return maxi(ceili((_retry_at - Time.get_ticks_msec()) / 1000.0), 0)


func _refresh_more_button() -> void:
	_more_button.visible = not _next_cursor.is_empty()
	_more_button.disabled = _is_loading_more or _retry_at > 0
	if _is_loading_more:
		_more_button.text = "LEADERBOARD_LOADING"
	elif _retry_at > 0:
		_more_button.text = "%s (%d)" % [Lang.text(&"LEADERBOARD_RETRY"), _seconds_to_wait()]
	else:
		_more_button.text = "LEADERBOARD_RETRY" if _has_failed_to_load_more else "LEADERBOARD_LOAD_MORE"
	if not _more_button.visible:
		# A finger may be dragging the list by this button. It would never hear that the finger is lifted,
		# but setting the position also ends the drag.
		_scroll.scroll_vertical = _scroll.scroll_vertical


func _refresh_own_line() -> void:
	var own: LeaderboardEntry = _list.find(Leaderboard.record.leaderboard_player_id)
	_your_rank.refresh(own, _list.count(), _view in [View.LIST, View.EMPTY] and _next_cursor.is_empty(), _is_outdated)


func _on_accept() -> void:
	if _has_failed_to_load_more and _is_near_end():
		if _retry_at == 0:
			Audio.play(&"select")
			_load_more()
	elif _view != View.LOADING and not (_view == View.FAILED and _retry_button.disabled):
		Audio.play(&"select")
		_load()


## The own line has changed on the server. Somebody who is already reading further down keeps the
## place, and only the line at the bottom changes.
func _on_submission_finished() -> void:
	if not visible or _is_waiting_for_record:
		return
	var is_reading: bool = _view == View.LIST and (_is_scrolling or _scroll.scroll_vertical > 0)
	var is_sent: bool = Leaderboard.problem == LasmaAnswer.Problem.NONE
	if is_sent and not is_reading:
		_load()
		return
	_is_outdated = _is_outdated or is_sent
	_refresh_own_line()


func _is_near_end() -> bool:
	return _scroll.scroll_vertical >= _scroll_end() - LOAD_AHEAD


func _scroll_end() -> float:
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	return maxf(bar.max_value - bar.page, 0.0)


func _step(direction: int) -> void:
	if _view != View.LIST:
		return
	if not _is_scrolling:
		_is_scrolling = true
		_scroll_position = _scroll.scroll_vertical
		_scroll_target = _scroll_position
	_scroll_target += direction * LeaderboardList.ROW_STEP


func _scroll_with_keys(delta: float) -> void:
	if not _is_scrolling:
		return
	if _scroll.scroll_vertical != roundi(_scroll_position):
		# The mouse wheel or a finger has taken over.
		_is_scrolling = false
		return
	var direction: float = Input.get_axis(&"up", &"down")
	_held_time = _held_time + delta if not is_zero_approx(direction) else 0.0
	if _held_time > HOLD_DELAY:
		_scroll_target += direction * HOLD_SPEED * delta
	_scroll_target = clampf(_scroll_target, 0.0, _scroll_end())
	_scroll_position = lerpf(_scroll_position, _scroll_target, 1.0 - exp(-SMOOTHING * delta))
	if absf(_scroll_target - _scroll_position) < 0.5:
		_scroll_position = _scroll_target
		_is_scrolling = not is_zero_approx(direction)
	_scroll.scroll_vertical = roundi(_scroll_position)


## The touch controls would cover the sides on a phone that is not much wider than the picture.
func _fit() -> void:
	_backdrop.position = Touch.area.position
	_backdrop.size = Touch.area.size
	var side: float = maxf((ScreenFit.GAME_SIZE.x - FRAME_WIDTH) / 2.0, Touch.covered_side() + FRAME_GAP)
	_frame.position.x = side
	_frame.size.x = ScreenFit.GAME_SIZE.x - side * 2.0
	_title.add_theme_font_size_override(&"font_size", NARROW_TITLE_SIZE if _frame.size.x < NARROW else TITLE_SIZE)
	_hint.show_text(&"LEADERBOARD_HINT", {"accept": Controls.describe(&"accept"), "cancel": Controls.describe(&"cancel")})
