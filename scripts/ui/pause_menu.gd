extends CanvasLayer

# Pauzovaci menu na ESC: Continue / Options / Load game / Quit.
# Hra je behem menu pauznuta (get_tree().paused), menu bezi dal (PROCESS_MODE_ALWAYS).

const LOAD_GAME_SCRIPT = preload("res://scripts/levels/load_game.gd")
const OPTIONS_PANEL = preload("res://scripts/ui/options_panel.gd")
const LOAD_TARGET = "res://scenes/levels/level_test.tscn"   # stejne jako Load game v hlavnim menu

var mainBox: VBoxContainer
var optionsBox: VBoxContainer
var loader: Button   # load_game.gd - otevira seznam savu

func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true

	# v panelu jsou pod sebou dve stranky, vzdy je videt jen jedna
	var stack = VBoxContainer.new()
	add_child(UiHelpers._modal(stack))

	# --- hlavni stranka ---
	mainBox = VBoxContainer.new()
	mainBox.add_theme_constant_override("separation", 8)
	mainBox.custom_minimum_size = Vector2(260, 0)
	stack.add_child(mainBox)
	mainBox.add_child(UiHelpers._title("PAUSED"))
	var cont = _button(mainBox, "Continue", close)
	_button(mainBox, "Options", _showOptions.bind(true))
	_button(mainBox, "Load game", _openLoad)
	_button(mainBox, "Quit", func(): get_tree().quit())

	# --- options ---
	optionsBox = OPTIONS_PANEL.build(_showOptions.bind(false))
	optionsBox.visible = false
	stack.add_child(optionsBox)

	# Load game = stejny seznam savu jako v hlavnim menu
	loader = LOAD_GAME_SCRIPT.new()
	loader.end = LOAD_TARGET
	loader.menuParent = self
	loader.visible = false
	add_child(loader)

	cont.grab_focus.call_deferred()

# Vytvori tlacitko s textem t, ktere zavola cb
func _button(parent: Control, t: String, cb: Callable) -> Button:
	var b = Button.new()
	b.text = t
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

# Prepne mezi hlavni strankou a Options (pri odchodu z Options ulozi nastaveni)
func _showOptions(on: bool) -> void:
	if !on:
		Save.save_settings()
	mainBox.visible = !on
	optionsBox.visible = on

func _openLoad() -> void:
	loader._openSavesMenu()

func _unhandled_input(event: InputEvent) -> void:
	# ESC = zpet do hry (odkudkoli z menu). Udalost se spotrebuje, takze
	# ji hrac nedostane a menu se hned znovu neotevre.
	if event.is_action_pressed("escape") and !event.is_echo():
		get_viewport().set_input_as_handled()
		close()

# Zavre menu a odpauzuje hru
func close() -> void:
	Save.save_settings()
	loader._closeSavesMenu()
	get_tree().paused = false
	queue_free()
