extends Button

# Tlacitko Load game (hlavni menu i pauzovaci menu): otevre seznam savu,
# kliknuti na save ho nacte a prepne na scenu end. X = smazani savu.

# scena, do ktere se po nacteni savu prejde
@export var end: String

var savesMenu: Control
# kam se seznam savu prida (napr. CanvasLayer pauzovaciho menu); null = aktualni scena
var menuParent: Node = null

# Load game -> otevre menu se seznamem savu
func _on_pressed() -> void:
	_openSavesMenu()

func _openSavesMenu() -> void:
	_closeSavesMenu()

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_child(UiHelpers._title("LOAD GAME"))

	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 260)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UiHelpers._styleScroll(scroll)
	box.add_child(scroll)

	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	var saves = Save.list_saves()
	if saves.is_empty():
		var none = Label.new()
		none.text = "Zadne savy"
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(none)
	# saves jsou od nejnovejsiho, cislo savu = poradi od nejstarsiho
	for i in saves.size():
		var s = saves[i]
		var row = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(row)

		var b = Button.new()
		b.text = "Save %d  -  %s" % [saves.size() - i, s["label"]]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_loadSave.bind(s["path"]))
		row.add_child(b)

		# mazani: prvni klik se zepta, druhy klik smaze
		var del = Button.new()
		del.text = "X"
		del.tooltip_text = "Smazat save"
		del.custom_minimum_size = Vector2(70, 0)
		del.pressed.connect(_deletePressed.bind(del, s["path"]))
		row.add_child(del)

	var back = Button.new()
	back.text = "Back"
	back.pressed.connect(_closeSavesMenu)
	box.add_child(back)

	savesMenu = UiHelpers._modal(box)
	(menuParent if menuParent else get_tree().current_scene).add_child(savesMenu)

# Zavre seznam savu
func _closeSavesMenu() -> void:
	if savesMenu:
		savesMenu.queue_free()
		savesMenu = null

func _deletePressed(del: Button, path: String) -> void:
	if del.text != "Smazat?":
		del.text = "Smazat?"
		return
	Save.delete_save(path)
	# znovu postavit seznam (call_deferred, at se nemaze tlacitko behem sveho signalu)
	_openSavesMenu.call_deferred()

# Nacte save a prenese data do Inventory a Quests
func _loadSave(path: String) -> void:
	if Save.load_from(path):
		Inventory.inv = Save.data.inventory   # stare cesty k obrazkum uz opravil Save.load_from
		Inventory._loadMoney(Save.data.money)   # + presune penize ze stareho savu (item) do money
		Quests.quests = Save.data.quests
		Inventory._loadBoosts(Save.data.boosts)
		Inventory._giveCarrot()   # stare savy se sebranou mrkvi
		get_tree().paused = false   # kdyz se nacita z pauzovaciho menu
		get_tree().change_scene_to_file(end)
