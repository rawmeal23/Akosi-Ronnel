extends Control
# Clickable pixel-art button. Swaps to the hovered texture (a bit bigger) on mouse over.

signal pressed

const HOVER_SCALE := 1.15

var normal_tex: Texture2D
var hover_tex: Texture2D
var base_size := Vector2.ZERO
var rect: TextureRect

func setup(normal: Texture2D, hover: Texture2D, display_size: Vector2) -> void:
	normal_tex = normal
	hover_tex = hover
	base_size = display_size
	size = display_size
	custom_minimum_size = display_size
	pivot_offset = display_size / 2.0
	mouse_filter = Control.MOUSE_FILTER_STOP

	rect = TextureRect.new()
	rect.texture = normal_tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = display_size
	add_child(rect)

	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)

func _resize_rect(target: Vector2) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(rect, "size", target, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(rect, "position", -(target - base_size) / 2.0, 0.1)

func _on_enter() -> void:
	rect.texture = hover_tex
	_resize_rect(base_size * HOVER_SCALE)

func _on_exit() -> void:
	rect.texture = normal_tex
	_resize_rect(base_size)

func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(0.92, 0.92), 0.05)
		tw.tween_property(self, "scale", Vector2.ONE, 0.08)
		pressed.emit()
