extends Node2D

# Prechod do jine sceny (end).
#   touch = false (trans.tscn): hrac musi zmacknout E (pres child Intereact, ten vola _do)
#   touch = true (transTouch.tscn): staci do nej vejit (Area2D). Hrac dojde mimo obrazovku,
#     objevi se na pozici pos a Home/Sleep se pak vraci do teto sceny.

@export var end := "ref"
@export var touch := false
@export var pos: Vector2
# Kratke zatmeni do cerna pri prechodu (zapina se v inspektoru u konkretni zony)
@export var blackFade := false
@export var fadeTime := 0.35
# Smer odchodu z obrazovky (touch). (0,0) = podle chuze hrace, jinak napr. (0,-1) = nahoru
@export var exitDirection := Vector2.ZERO

func _ready() -> void:
	get_node("deletets").queue_free()

func _do() -> void:
	if touch:
		Position.pos = pos
		Position.returnScene = get_tree().current_scene.scene_file_path
	if !blackFade:
		get_tree().change_scene_to_file(end)
		return
	# cerna vrstva je pod rootem, takze prezije zmenu sceny a pak zase zmizi
	var layer = CanvasLayer.new()
	layer.layer = 100
	var rect = ColorRect.new()
	rect.color = Color(0, 0, 0, 0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	var tree = get_tree()
	tree.root.add_child(layer)
	var target = end
	var tw = layer.create_tween()
	tw.tween_property(rect, "color:a", 1.0, fadeTime)
	tw.tween_callback(func(): tree.change_scene_to_file(target))
	tw.tween_interval(0.1)
	tw.tween_property(rect, "color:a", 0.0, fadeTime)
	tw.tween_callback(layer.queue_free)

func _on_area_2d_body_entered(body: Node2D) -> void:
	if touch and body.is_in_group("player"):
		if body.has_method("_walkOffScreen"):
			body._walkOffScreen(_do, exitDirection, get_node("Area2D").global_position)   # nejdriv dojde mimo obrazovku, pak zmena sceny
		else:
			_do()
