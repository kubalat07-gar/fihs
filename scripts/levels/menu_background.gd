extends TileMapLayer

# Pozadi hlavniho menu: roztahne dlazdice pres celou obrazovku, aby pri jinem
# pomeru stran okna (stretch aspect = expand) nezustal napravo / dole cerny pruh.

func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var used = get_used_rect()
	var tile = Vector2(tile_set.tile_size)
	var map_size = Vector2(used.size) * tile
	if map_size.x <= 0 or map_size.y <= 0:
		return
	var view = get_viewport().get_visible_rect().size
	scale = view / map_size
	position = -Vector2(used.position) * tile * scale
