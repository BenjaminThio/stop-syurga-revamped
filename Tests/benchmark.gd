extends Node2D
## Measures the techniques this game chose between. Run it in a window:
##
## godot --path . --disable-vsync res://Tests/benchmark.tscn
##
## Every line shows the average time of one frame. A 60 Hz screen allows 16.7 ms.

const TEXTURE: Texture2D = preload("res://Sprites/spider.png")
const FRAMES: int = 240
const LINE: String = "The quick brown fox jumps over the lazy dog, again and again and again, until it is bored."
const FONT: FontFile = preload("res://Fonts/DTM-Mono.otf")

var _items: Array[RID] = []
var _sprites: Array[Sprite2D] = []
var _speeds: PackedVector2Array = []
var _positions: PackedVector2Array = []
var _multimesh: MultiMesh


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await _settle(30)
	print("One moving picture per object, moved from a script every frame:")
	for count: int in [50, 200, 1000, 5000]:
		_scatter(count)
		var nodes: float = await _measure(_make_sprites, _move_sprites, _free_sprites)
		var server: float = await _measure(_make_items, _move_items, _free_items)
		var multimesh: float = await _measure(_make_multimesh, _move_multimesh, _free_children)
		print("  %5d objects   Sprite2D %6.2f ms   RenderingServer %6.2f ms   MultiMesh %6.2f ms" % [count, nodes, server, multimesh])
	print("Typing a line of %d letters, slowest and average cost of a letter:" % LINE.length())
	_time_letters("one new Label per letter shown so far (old)", _old_letter)
	_time_letters("visible_characters + 1 (new)", _new_letter)
	get_tree().quit()


func _scatter(count: int) -> void:
	_speeds.clear()
	_positions.clear()
	for i: int in count:
		_positions.append(Vector2(randf() * 1152.0, randf() * 648.0))
		_speeds.append(Vector2.from_angle(randf() * TAU) * 100.0)


func _measure(create: Callable, move: Callable, destroy: Callable) -> float:
	create.call()
	await _settle(20)
	var start: int = Time.get_ticks_usec()
	for frame: int in FRAMES:
		move.call(get_process_delta_time())
		await get_tree().process_frame
	var result: float = (Time.get_ticks_usec() - start) / 1000.0 / FRAMES
	destroy.call()
	await _settle(5)
	return result


func _settle(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame


func _make_sprites() -> void:
	for i: int in _positions.size():
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = TEXTURE
		add_child(sprite)
		_sprites.append(sprite)


func _move_sprites(delta: float) -> void:
	for i: int in _sprites.size():
		_positions[i] += _speeds[i] * delta
		_sprites[i].position = _positions[i]


func _free_sprites() -> void:
	_free_children()
	_sprites.clear()


func _make_items() -> void:
	for i: int in _positions.size():
		var item: RID = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(item, get_canvas_item())
		RenderingServer.canvas_item_add_texture_rect(item, Rect2(-TEXTURE.get_size() / 2.0, TEXTURE.get_size()), TEXTURE.get_rid())
		_items.append(item)


func _move_items(delta: float) -> void:
	for i: int in _items.size():
		_positions[i] += _speeds[i] * delta
		RenderingServer.canvas_item_set_transform(_items[i], Transform2D(0.0, _positions[i]))


func _free_items() -> void:
	for item: RID in _items:
		RenderingServer.free_rid(item)
	_items.clear()


func _make_multimesh() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = TEXTURE.get_size()
	_multimesh = MultiMesh.new()
	_multimesh.mesh = quad
	_multimesh.instance_count = _positions.size()
	var instance: MultiMeshInstance2D = MultiMeshInstance2D.new()
	instance.multimesh = _multimesh
	instance.texture = TEXTURE
	add_child(instance)


func _move_multimesh(delta: float) -> void:
	for i: int in _positions.size():
		_positions[i] += _speeds[i] * delta
		_multimesh.set_instance_transform_2d(i, Transform2D(0.0, _positions[i]))


func _free_children() -> void:
	for child: Node in get_children():
		child.queue_free()


func _time_letters(title: String, show_letter: Callable) -> void:
	var slowest: int = 0
	var total: int = 0
	for index: int in LINE.length():
		var start: int = Time.get_ticks_usec()
		show_letter.call(index)
		var time: int = Time.get_ticks_usec() - start
		slowest = maxi(slowest, time)
		total += time
	print("  %-45s slowest %5.2f ms   average %6.3f ms" % [title, slowest / 1000.0, total / 1000.0 / LINE.length()])


## What version 2 did: throw everything away and build one Label for every letter up to here.
func _old_letter(index: int) -> void:
	for child: Node in get_children():
		child.free()
	for i: int in index + 1:
		var label: Label = Label.new()
		label.add_theme_font_override(&"font", FONT)
		label.text = LINE[i]
		label.position.x = i * 15.0
		add_child(label)
		label.get_minimum_size()


func _new_letter(index: int) -> void:
	if index == 0:
		for child: Node in get_children():
			child.free()
		var label: Label = Label.new()
		label.add_theme_font_override(&"font", FONT)
		label.text = LINE
		label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		add_child(label)
	(get_child(0) as Label).visible_characters = index + 1
