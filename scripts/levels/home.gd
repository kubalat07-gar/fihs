extends Control

# Home zona (funguje jako shop): klikaci postel = spani, klikaci akvarko = menu akvarka.
# ESC = odchod zpatky do levelu, ze ktereho jsi prisel (Position.returnScene).

const DEFAULT_RETURN := "res://scenes/levels/level_test.tscn"
@export var sleepScene := "res://scenes/levels/sleep.tscn"
@onready var aquariumMenu = preload("res://scenes/inventory/inventory_add.tscn")
@onready var bed: BaseButton = get_node("Bed")
@onready var aquarium: BaseButton = get_node("Aquarium")
var openAq   # otevrene menu akvarka (nebo null)


func _ready() -> void:
	bed.pressed.connect(_on_bed_pressed)
	aquarium.pressed.connect(_on_aquarium_pressed)
	# lehke rozsviceni pri najeti mysi, at je videt, ze se na to da kliknout
	for b in [bed, aquarium]:
		b.mouse_entered.connect(func(): b.modulate = Color(1.3, 1.3, 1.3))
		b.mouse_exited.connect(func(): b.modulate = Color(1, 1, 1))


func _process(_delta: float) -> void:
	# quit_inventory = R nebo ESC: kdyz je akvarko otevrene, jen ho zavre
	if is_instance_valid(openAq):
		if Input.is_action_just_pressed("quit_inventory"):
			_close_aquarium()
	elif Input.is_action_just_pressed("escape"):
		_leave()


func _on_bed_pressed() -> void:
	get_tree().change_scene_to_file(sleepScene)


func _on_aquarium_pressed() -> void:
	if is_instance_valid(openAq):
		return
	openAq = aquariumMenu.instantiate()
	add_child(openAq)
	openAq._show()
	_set_clickable(false)


func _close_aquarium() -> void:
	openAq.queue_free()
	openAq = null
	_set_clickable(true)


func _set_clickable(on: bool) -> void:
	for b in [bed, aquarium]:
		b.disabled = !on
		b.modulate = Color(1, 1, 1)


func _leave() -> void:
	get_tree().change_scene_to_file(Position.returnOr(DEFAULT_RETURN))
