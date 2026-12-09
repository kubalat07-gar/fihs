extends Node

# Autoload: kazde tlacitko ve hre (Button, CheckButton, TextureButton...) pri
# stisku zahraje zvuk kliknuti. Funguje i pro tlacitka vytvorena kodem a v pauze.
# Kdyz tlacitko zvuk mit nema, dej mu meta "no_click" = true.

const CLICK = preload("res://assets/sounds/ui/click.mp3")

var player: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.stream = CLICK
	player.max_polyphony = 4
	add_child(player)
	get_tree().node_added.connect(_on_node_added)

func _on_node_added(node: Node) -> void:
	if node is BaseButton and !node.pressed.is_connected(_on_button_pressed):
		node.pressed.connect(_on_button_pressed.bind(node))

func _on_button_pressed(button: BaseButton) -> void:
	if is_instance_valid(button) and button.get_meta("no_click", false):
		return
	play()

func play() -> void:
	player.play()
