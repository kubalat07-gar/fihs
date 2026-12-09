extends Button

# Tlacitko nova hra v hlavnim menu. Data itemu a ryb jsou v scripts/data/items.gd.

@export var end = "res://scenes/levels/level_test.tscn"

@export var quests: int

func _ready() -> void:
	# nova hra = cisty inventar, akvarko i questy
	Inventory.inv = Items.START_INV.duplicate(true)
	Inventory.money = 0
	Inventory.boosts = Inventory._makeBoosts()
	Quests.quests.resize(quests)
	Quests.quests.fill(false)

func _on_pressed() -> void:
	# nova hra = novy save
	Save.save_game()
	get_tree().change_scene_to_file(end)
