extends Control

# Obchod: volba Buy / Sell (ShopChoice) otevre okno nakupu nebo prodeje.
# ESC v okne = zpet na volbu, ESC na volbe = odchod ze shopu (do end na pozici pos).


@export var end := "res://"
@export var pos: Vector2
@onready var choice = get_node("../ShopChoice")
@onready var invScene = preload("res://scenes/inventory/inventory_sell.tscn")
@onready var invSceneBuy = preload("res://scenes/inventory/shop_buy_menu.tscn")
var inv   # otevrene okno nakupu / prodeje
# 0 = volba Buy/Sell, 1 = prodej, 2 = nakup
var shopLocation = 0

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("escape"):
		if shopLocation == 0:
			Position.pos = pos
			get_tree().change_scene_to_file(end)
		elif shopLocation == 2 and inv._back():
			pass  # v nakupu: ESC z kategorie = zpet na volbu kategorie
		else:
			_closeWindow()


# Zavre okno nakupu / prodeje a vrati volbu Buy / Sell
func _closeWindow() -> void:
	if shopLocation == 0:
		return
	shopLocation = 0
	inv.queue_free()
	choice.visible = true


# Tlacitko Buy = otevre okno nakupu
func _on_buy_pressed() -> void:
	_openWindow(invSceneBuy, 2)


# Tlacitko Sell = otevre okno prodeje
func _on_sell_pressed() -> void:
	_openWindow(invScene, 1)


# Otevre okno nakupu / prodeje a schova volbu Buy / Sell
func _openWindow(scene: PackedScene, location: int) -> void:
	shopLocation = location
	inv = scene.instantiate()
	add_child(inv)
	inv._show()
	choice.visible = false
