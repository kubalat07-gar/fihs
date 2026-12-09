extends Control

# Nakup v obchode: nejdriv menu kategorii (Rod / Hook / Bait), po kliknuti
# na kategorii seznam itemu z Items.SHOP_ITEMS tohoto typu, kazdy s tlacitkem BUY.
# ESC (pres player_shopping.gd -> _back()) v kategorii = zpet na volbu kategorie.
# Cele UI se sklada v kodu, stred okna je v bode (0, 0) tohoto nodu.
# Label, ikona, krabice a radek s minci jsou v UiHelpers.

const BTN_TEX = preload("res://assets/sprites/ui/textButtonSprite.png")
const BTN_GREY_TEX = preload("res://assets/sprites/ui/textButtonSprite_grey.png")
const BUY_SOUND = preload("res://assets/sounds/ui/ni.mp3")

# Kategorie: typ itemu, nadpis, ikona na tlacitku
const CATEGORIES = [
	{"type" = Items.Type.ROD, "name" = "ROD", "icon" = "res://assets/sprites/items/rods/rod1.png"},
	{"type" = Items.Type.HOOK, "name" = "HOOK", "icon" = "res://assets/sprites/items/hooks/hook1.png"},
	{"type" = Items.Type.BAIT, "name" = "BAIT", "icon" = "res://assets/sprites/items/baits/bait1.png"},
]

const PANEL_SIZE = Vector2(1000, 560)

var panel: NinePatchRect
var title: Label
var money_label: Label
var message: Label
var back_button: Button
var content: Control      # obsah aktualni obrazovky (kategorie nebo itemy)
var category = -1         # -1 = volba kategorie, jinak index do CATEGORIES
var audio: AudioStreamPlayer
var msg_timer := 0.0


func _ready() -> void:
	z_index = 4096
	panel = UiHelpers._box(PANEL_SIZE)
	panel.position = -PANEL_SIZE / 2.0
	add_child(panel)

	title = _centeredLabel("BUY", 40)
	title.position = Vector2(0, 18)
	title.size = Vector2(PANEL_SIZE.x, 50)
	panel.add_child(title)

	# penize hrace vpravo nahore: cislo + mince
	var money_row = UiHelpers._coinRow("", 26, 30)
	money_row.alignment = BoxContainer.ALIGNMENT_END
	money_row.position = Vector2(PANEL_SIZE.x - 260, 22)
	money_row.size = Vector2(230, 40)
	panel.add_child(money_row)
	money_label = money_row.get_child(0)

	back_button = _textButton("BACK", 24)
	# svisle na stejne ose jako nadpis (y 18 + 50/2) a penize
	back_button.position = Vector2(24, 18 + (50 - 38) / 2.0)
	back_button.pressed.connect(_back)
	panel.add_child(back_button)

	message = _centeredLabel("", 24)
	message.position = Vector2(0, PANEL_SIZE.y - 50)
	message.size = Vector2(PANEL_SIZE.x, 36)
	panel.add_child(message)

	audio = AudioStreamPlayer.new()
	audio.stream = BUY_SOUND
	add_child(audio)

	_showCategories()


func _process(delta: float) -> void:
	if msg_timer > 0.0:
		msg_timer -= delta
		if msg_timer <= 0.0:
			message.text = ""


# Volano z player_shopping.gd po otevreni (a po nakupu): obnovi penize a ceny
func _show() -> void:
	money_label.text = str(Inventory._money())
	if category >= 0:
		_showItems(category)


# ESC / tlacitko BACK. Vrati true, kdyz se jen vratilo na volbu kategorie
# (false = uz jsme na volbe kategorie, obchod ma okno zavrit).
func _back() -> bool:
	if category >= 0:
		_showCategories()
		return true
	# tlacitko BACK na volbe kategorie = zavrit okno nakupu
	var shop = get_parent()
	if shop and shop.has_method("_closeWindow"):
		shop._closeWindow()
	return false


# --- obrazovka 1: volba kategorie ---

func _showCategories() -> void:
	category = -1
	title.text = "BUY"
	_clearContent()
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in CATEGORIES.size():
		var c = CATEGORIES[i]
		var btn = _boxButton(Vector2(260, 320))
		btn.pressed.connect(_showItems.bind(i))
		var box = VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 20)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(box)
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.add_child(UiHelpers._icon(c["icon"], 140))
		box.add_child(_centeredLabel(c["name"], 36))
		box.add_child(_centeredLabel(str(_itemsOf(c["type"]).size()) + " items", 18))
		row.add_child(btn)


# --- obrazovka 2: itemy v kategorii ---

func _showItems(i: int) -> void:
	category = i
	var c = CATEGORIES[i]
	title.text = c["name"] + "S"
	money_label.text = str(Inventory._money())
	_clearContent()
	var list = _itemsOf(c["type"])

	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UiHelpers._styleScroll(scroll)
	content.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 24)
	center.add_child(grid)

	if list.is_empty():
		center.add_child(UiHelpers._label("Nothing to buy here.", 26))
	for item in list:
		grid.add_child(_itemCard(item))


func _itemCard(item: Dictionary) -> Control:
	var card = UiHelpers._box(Vector2(220, 380))
	var box = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)

	box.add_child(UiHelpers._icon(item["ref"], 96))
	box.add_child(_centeredLabel(item["name"], 24))
	var info = _centeredLabel(Inventory._getRarity(item) + Inventory._statsText(item), 14)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(190, 0)
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(info)
	var owned = _owned(item)
	if owned > 0:
		box.add_child(_centeredLabel("Owned: " + str(owned), 14))
	var price_row = UiHelpers._coinRow(str(item["buyprice"]), 26, 26)
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(price_row)

	var affordable = item["buyprice"] <= Inventory._money()
	var buy = _textButton("BUY", 26, not affordable)
	buy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	buy.pressed.connect(_buy.bind(item))
	box.add_child(buy)
	return card


func _buy(item: Dictionary) -> void:
	if not Inventory._spendMoney(item["buyprice"]):
		_flash("Not enough money!")
		return
	# kopie, at se amount ve SHOP_ITEMS nemeni
	Inventory._getItem(item.duplicate())
	audio.play()
	_flash("Bought " + item["name"] + "!")
	_show()


func _flash(text: String) -> void:
	message.text = text
	msg_timer = 2.0


# --- pomocne funkce ---

func _itemsOf(t: int) -> Array:
	return Items.SHOP_ITEMS.filter(func(it): return it["type"] == t)


func _owned(item: Dictionary) -> int:
	for it in Inventory.inv:
		if it["name"] == item["name"]:
			return it["amount"]
	return 0


func _clearContent() -> void:
	if content:
		content.queue_free()
	content = Control.new()
	content.position = Vector2(30, 80)
	content.size = PANEL_SIZE - Vector2(60, 140)
	panel.add_child(content)


func _centeredLabel(text: String, font_size: int) -> Label:
	var l = UiHelpers._label(text, font_size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


# Nastavi tlacitku pozadi normal: pri najeti mysi svetlejsi (hoverLight),
# pri stisku tmavsi, bez ramecku focusu
func _styleButton(b: Button, normal: StyleBoxTexture, hoverLight: float) -> void:
	var hover = normal.duplicate()
	hover.modulate_color = Color(hoverLight, hoverLight, hoverLight)
	var pressed = normal.duplicate()
	pressed.modulate_color = Color(0.85, 0.85, 0.85)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


# Velke tlacitko kategorie: hneda krabice
func _boxButton(s: Vector2) -> Button:
	var b = Button.new()
	b.custom_minimum_size = s
	var normal = StyleBoxTexture.new()
	normal.texture = UiHelpers.PANEL_TEX
	normal.texture_margin_left = 6
	normal.texture_margin_top = 6
	normal.texture_margin_right = 6
	normal.texture_margin_bottom = 6
	_styleButton(b, normal, 1.25)
	return b


# Tlacitko s textem na textButtonSprite (sedy = nejde koupit)
func _textButton(text: String, font_size: int, grey := false) -> Button:
	var tex: Texture2D = BTN_GREY_TEX   # sedy sprite je uz oriznuty
	if not grey:
		tex = AtlasTexture.new()
		tex.atlas = BTN_TEX
		tex.region = Rect2(97, 22, 273, 68)
	# sprite jako pozadi tlacitka (StyleBoxTexture vyplni cele tlacitko,
	# takze text na nem sedi presne uprostred)
	var b = Button.new()
	var normal = StyleBoxTexture.new()
	normal.texture = tex
	normal.content_margin_left = 0
	normal.content_margin_right = 0
	normal.content_margin_top = 0
	normal.content_margin_bottom = 0
	_styleButton(b, normal, 1.15)
	b.add_theme_stylebox_override("disabled", normal)
	b.custom_minimum_size = Vector2(150, 38)
	b.size = b.custom_minimum_size
	var l = _centeredLabel(text, font_size)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return b
