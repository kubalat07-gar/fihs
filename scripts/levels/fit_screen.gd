extends Node

# Roztahne rodicovsky Control (scena navrzena pro zakladni rozliseni projektu,
# 1152x648) pres cele okno. Pri jinem pomeru stran okna (stretch aspect = expand)
# by jinak napravo / dole zustal cerny pruh. Roztahuje se cela scena najednou,
# takze pozadi, postavy i tlacitka k sobe dal sedi.

var base = Vector2(
	ProjectSettings.get_setting("display/window/size/viewport_width", 1152),
	ProjectSettings.get_setting("display/window/size/viewport_height", 648))


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var p = get_parent() as Control
	if p == null:
		return
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.position = Vector2.ZERO
	p.size = base
	p.scale = get_viewport().get_visible_rect().size / base
