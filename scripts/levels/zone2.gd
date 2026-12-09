extends Node2D

# Zona 2 - zatim jen snih a napis "To be continued..." s tlacitkem zpatky.

@export var end := "res://scenes/levels/level_test.tscn"
# kam se hrac vrati (na cestu po snehulakovi, kousek pred transportem)
@export var returnPos := Vector2(1228, 363)
# snehove dlazdice z tileSet.png (6,0 = snih, 7,0 = snih s vzorem)
const SNOW = Vector2i(6, 0)
const SNOW_VARIANT = Vector2i(7, 0)
const SIZE = Vector2i(24, 14)   # kolik dlazdic od stredu na kazdou stranu

@onready var ground: TileMapLayer = $Ground
@onready var back: Button = $UI/Back

func _ready() -> void:
	var rd = RandomNumberGenerator.new()
	rd.seed = 2
	for x in range(-SIZE.x, SIZE.x):
		for y in range(-SIZE.y, SIZE.y):
			ground.set_cell(Vector2i(x, y), 0, SNOW_VARIANT if rd.randf() < 0.12 else SNOW)
	back.pressed.connect(_back)

func _back() -> void:
	Position.pos = returnPos
	get_tree().change_scene_to_file(end)
