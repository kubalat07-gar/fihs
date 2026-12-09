extends Control

# Okno inventare (a okno prodeje v obchode): naplni sloty v GridContainer
# itemy z Inventory.inv. Volne sloty dostanou Items.EMPTY.
# Kdyz je itemu vic nez slotu, pridaji se dalsi radky slotu a okno jde
# posouvat koleckem mysi (GridContainer se pri startu zabali do ScrollContaineru).

var slots = []
var items
var grid: GridContainer
var scroll: ScrollContainer
var slot_scene: PackedScene
var base_count = 0
var equip_slots = {}   # typ itemu (Items.Type) -> slot ve sloupci vybavenych veci
var money_label: Label

# Zvetseni slotu (ramecku) - ikona itemu zustava v puvodni velikosti, jen se vycentruje
@export var slot_scale: float = 1.0
const BASE_SLOT = 64.0
# Mezera mezi mrizkou a scrollbarem (v prodeji je scrollbar az za okrajem panelu)
@export var bar_gap: float = 4.0
# Pravy okraj krabice s penezi = pravy okraj mrizky + money_pad
@export var money_pad: float = 28.0
var grid_right = 0.0

func _ready() -> void:
	grid = get_node("GridContainer")
	slots = grid.get_children()
	base_count = slots.size()
	items = Inventory.inv
	z_index = 4096
	slot_scene = load(slots[slots.size() - 1].scene_file_path)
	for slot in slots:
		_setupSlot(slot)
	_makeScroll()
	_makeMoney()
	# pole pro vybaveny prut / hook / bait vlevo (jen v inventari, ne v obchode)
	if has_node("Equip"):
		var names = {Items.Type.ROD: "RodSlot", Items.Type.HOOK: "HookSlot", Items.Type.BAIT: "BaitSlot"}
		for t in names:
			var sl = get_node("Equip/VBox/" + names[t])
			_setupSlot(sl)
			equip_slots[t] = sl


# Velikost slotu + kolecko mysi musi projit az do ScrollContaineru
func _setupSlot(slot: Control) -> void:
	if slot_scale != 1.0:
		var s = roundf(BASE_SLOT * slot_scale)
		slot.custom_minimum_size = Vector2(s, s)
		slot.size = Vector2(s, s)
		var vis = slot.get_node("ItemVis")
		var off = (s - vis.size.x) / 2.0
		vis.position = Vector2(off, off)
	_passMouse(slot)


func _passMouse(n: Node) -> void:
	if n is Control and n.mouse_filter == Control.MOUSE_FILTER_STOP:
		n.mouse_filter = Control.MOUSE_FILTER_PASS
	for c in n.get_children():
		_passMouse(c)


# Zabali GridContainer do ScrollContaineru velkeho jako puvodni mrizka
func _makeScroll() -> void:
	var cols = grid.columns
	var s = slots[0].custom_minimum_size
	var hsep = grid.get_theme_constant("h_separation")
	var vsep = grid.get_theme_constant("v_separation")
	var rows = ceili(base_count / float(cols))
	var view = Vector2(cols * s.x + (cols - 1) * hsep, rows * s.y + (rows - 1) * vsep)

	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(scroll)
	move_child(scroll, grid.get_index())
	UiHelpers._styleScroll(scroll)
	var bar_w = UiHelpers.SCROLL_BAR_W + bar_gap
	grid_right = grid.offset_left + view.x
	scroll.anchor_left = grid.anchor_left
	scroll.anchor_top = grid.anchor_top
	scroll.anchor_right = grid.anchor_left
	scroll.anchor_bottom = grid.anchor_top
	scroll.offset_left = grid.offset_left
	scroll.offset_top = grid.offset_top
	scroll.offset_right = grid.offset_left + view.x + bar_w
	scroll.offset_bottom = grid.offset_top + view.y
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.reparent(scroll, false)


# Penize hrace (cislo + mince) v hnedem ramecku nad mrizkou slotu vpravo.
# Penize nejsou item, proto se neukazuji ve slotech.
func _makeMoney() -> void:
	var w = 170.0
	var h = 44.0
	var box = UiHelpers._box(Vector2(w, h))
	box.name = "Money"
	add_child(box)
	box.anchor_left = scroll.anchor_left
	box.anchor_top = scroll.anchor_top
	box.anchor_right = scroll.anchor_left
	box.anchor_bottom = scroll.anchor_top
	box.offset_right = grid_right + money_pad
	box.offset_left = box.offset_right - w
	box.offset_bottom = scroll.offset_top - 32
	box.offset_top = box.offset_bottom - h
	var row = UiHelpers._coinRow("", 26, 28)
	row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	money_label = row.get_child(0)


# Prida cele radky slotu, aby se veslo n veci (nikdy min nez puvodni pocet)
func _ensureSlots(n: int) -> void:
	var cols = grid.columns
	var total = maxi(base_count, ceili(n / float(cols)) * cols)
	while slots.size() < total:
		var sl = slot_scene.instantiate()
		grid.add_child(sl)
		_setupSlot(sl)
		slots.append(sl)


# Prekresli vsechny sloty podle aktualniho inventare
func _show() -> void:
	if money_label:
		money_label.text = str(Inventory._money())
	# panel se staty hrace vpravo (jen v inventari, ne v obchode)
	if has_node("Stats/Label"):
		get_node("Stats/Label").text = Inventory._playerStatsText()
	# vybavene veci jsou ve vlastnich polich vlevo, v mrizce se neukazuji
	var shown = items
	if equip_slots.size() > 0:
		var eq = []
		for t in equip_slots:
			var e = Inventory._getEquipped(t)
			var sl = equip_slots[t]
			sl.item = e if e.has("name") else Items.EMPTY
			sl._update()
			sl.price.visible = false
			if e.has("name"):
				eq.append(e)
		shown = items.filter(func(it): return not eq.any(func(e): return is_same(e, it)))
	_ensureSlots(shown.size())
	for i in slots.size():
		slots[i].item = shown[i] if i < shown.size() else Items.EMPTY
		slots[i]._update()
