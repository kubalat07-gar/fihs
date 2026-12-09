extends Button

# Tlacitko Options v hlavnim menu - otevre okno s nastavenim (hlasitost, fullscreen)

const OPTIONS_PANEL = preload("res://scripts/ui/options_panel.gd")

var optionsMenu: Control

func _ready() -> void:
	pressed.connect(_open)

func _open() -> void:
	_close()
	optionsMenu = UiHelpers._modal(OPTIONS_PANEL.build(_close))
	get_tree().current_scene.add_child(optionsMenu)

# Zavre okno s nastavenim
func _close() -> void:
	if optionsMenu:
		optionsMenu.queue_free()
		optionsMenu = null

# ESC zavre okno s nastavenim
func _unhandled_input(event: InputEvent) -> void:
	if optionsMenu and event.is_action_pressed("escape") and !event.is_echo():
		get_viewport().set_input_as_handled()
		Save.save_settings()
		_close()
