class_name UiHelpers
extends RefCounted

# Sdilene pomocne funkce pro UI (inventar, obchod, menu).
# Pouziti: UiHelpers._setPrice(...), UiHelpers._label(...) atd.

const FONT = preload("res://assets/fonts/Pixelon.ttf")
const MENU_THEME = preload("res://assets/themes/menu_theme.tres")   # piskova tlacitka a panel
const PANEL_TEX = preload("res://assets/sprites/ui/buttonBackgroundIdkSprite.png")
const TITLE_COLOR = Color(0.31, 0.15, 0.08)   # hneda barva nadpisu menu


# ---------------------------------------------------------------------------
# Stavebni kostky UI

# Label s pismem Pixelon
static func _label(text: String, font_size: int) -> Label:
	var l = Label.new()
	l.text = text
	var ls = LabelSettings.new()
	ls.font = FONT
	ls.font_size = font_size
	l.label_settings = ls
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# Nadpis menu (OPTIONS, PAUSED, LOAD GAME...)
static func _title(text: String) -> Label:
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.label_settings = LabelSettings.new()
	l.label_settings.font = FONT
	l.label_settings.font_color = TITLE_COLOR
	return l

# Ctvercova ikona velikosti s (obrazek se vejde dovnitr)
static func _icon(path: String, s: float) -> TextureRect:
	var t = TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(s, s)
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

# Hneda krabice (ramecek z buttonBackgroundIdkSprite)
static func _box(s: Vector2) -> NinePatchRect:
	var n = NinePatchRect.new()
	n.texture = PANEL_TEX
	n.patch_margin_left = 6
	n.patch_margin_top = 6
	n.patch_margin_right = 6
	n.patch_margin_bottom = 6
	n.custom_minimum_size = s
	n.size = s
	return n

# Svisly scrollbar ve stylu hry: draha = hneda krabice, jezdec = piskove tlacitko
const SCROLL_BAR_W = 20.0
static func _styleScroll(scroll: ScrollContainer) -> void:
	var bar = scroll.get_v_scroll_bar()
	var track = _texStyle(PANEL_TEX, 6)
	track.content_margin_left = SCROLL_BAR_W / 2.0
	track.content_margin_right = SCROLL_BAR_W / 2.0
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	bar.add_theme_stylebox_override("grabber", _texStyle(load("res://assets/sprites/ui/menuButtonNormal.png"), 4, 2))
	bar.add_theme_stylebox_override("grabber_highlight", _texStyle(load("res://assets/sprites/ui/menuButtonHover.png"), 4, 2))
	bar.add_theme_stylebox_override("grabber_pressed", _texStyle(load("res://assets/sprites/ui/menuButtonPressed.png"), 4, 2))
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

# StyleBoxTexture z obrazku s okrajem m (expand_margin zuzi jezdce v draze)
static func _texStyle(tex: Texture2D, m: float, inset: float = 0.0) -> StyleBoxTexture:
	var sb = StyleBoxTexture.new()
	sb.texture = tex
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		sb.set_texture_margin(side, m)
	if inset > 0.0:
		sb.set_expand_margin(SIDE_LEFT, -inset)
		sb.set_expand_margin(SIDE_RIGHT, -inset)
	return sb

# Radek "cislo + mince" (misto "$"); prvni dite je Label s cislem
static func _coinRow(text: String, font_size: int, coin_size: float) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l = _label(text, font_size)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	var coin = _icon(Items.COIN, coin_size)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coin)
	return row

# Okno pres celou obrazovku: tmave pozadi (blokuje klikani na tlacitka pod nim)
# a uprostred piskovy panel s obsahem content. Vrati pozadi (to se pak maze).
static func _modal(content: Control) -> ColorRect:
	var bg = ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.theme = MENU_THEME
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)
	var panel = PanelContainer.new()
	center.add_child(panel)
	var margin = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)
	margin.add_child(content)
	return bg


# ---------------------------------------------------------------------------
# Ikony itemu ve slotech

# Velikost ikony ryby v inventari. Modifiery bez "size" maji normalni velikost.
const FISH_SIZE = 0.75
# Vlastni velikost ikony pro konkretni sprity (podle "ref")
const ICON_SCALE_BY_REF = {
	"res://assets/sprites/items/baits/bait1.png": 0.6,   # chleba
}

static func _iconScale(item: Dictionary) -> float:
	var ref = item.get("ref", "")
	if ICON_SCALE_BY_REF.has(ref):
		return ICON_SCALE_BY_REF[ref]
	if item.get("type", -1) != Items.Type.FISH:
		return 1.0
	var mod = item.get("mod", "Normal")
	for m in Inventory.MODIFIERS:
		if m["name"] == mod:
			return m.get("size", FISH_SIZE)
	return FISH_SIZE

# Nastavi velikost ikony (zvetsuje/zmensuje se od stredu slotu) a efekt modifieru
static func _applyIconScale(vis: Control, item: Dictionary) -> void:
	vis.pivot_offset = vis.size / 2
	vis.scale = Vector2.ONE * _iconScale(item)
	ModEffects._apply(vis, item)


# ---------------------------------------------------------------------------
# Ceny a mince

# Velikost ceny ve slotu (pismo a mince), at se vejde do slotu 64x64
const PRICE_FONT = 12
const PRICE_COIN = 11
const PRICE_POS = Vector2(4, 2)   # odsazeni ceny od leveho horniho rohu slotu

# Text ceny s ikonou mince ve slotu: label ukaze cislo a hned za nim se prida mince
static func _setPrice(label: Label, value: int) -> void:
	label.add_theme_font_size_override("font_size", PRICE_FONT)
	label.position = PRICE_POS
	label.size = Vector2.ZERO   # zmensi label na velikost textu
	label.text = str(value)
	var coin = label.get_node_or_null("Coin") as TextureRect
	if coin == null:
		coin = TextureRect.new()
		coin.name = "Coin"
		coin.texture = load(Items.COIN)
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_child(coin)
	var m = label.get_minimum_size()
	coin.size = Vector2(PRICE_COIN, PRICE_COIN)
	coin.position = Vector2(m.x + 1, (m.y - PRICE_COIN) / 2.0)

# Text do Labelu, kde se kazdy "$" vykresli jako ikona mince.
# Label si text necha (kvuli velikosti info okna v _fitInfo), ale je neviditelny;
# text s mincemi ukaze RichTextLabel "CoinText" pres nej.
static func _coinText(label: Label, text: String) -> void:
	label.text = text
	var rich = label.get_node_or_null("CoinText") as RichTextLabel
	if not text.contains("$"):
		label.self_modulate.a = 1.0
		if rich:
			rich.visible = false
		return
	var ls = label.label_settings
	var font_size = ls.font_size if ls else label.get_theme_font_size("font_size")
	if rich == null:
		rich = RichTextLabel.new()
		rich.name = "CoinText"
		rich.bbcode_enabled = true
		rich.scroll_active = false
		rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rich.autowrap_mode = label.autowrap_mode
		rich.add_theme_font_size_override("normal_font_size", font_size)
		if ls:
			if ls.font:
				rich.add_theme_font_override("normal_font", ls.font)
			rich.add_theme_color_override("default_color", ls.font_color)
			rich.add_theme_constant_override("line_separation", int(ls.line_spacing))
		label.add_child(rich)
		rich.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.self_modulate.a = 0.0   # schova jen text labelu, ne CoinText
	rich.visible = true
	var s = font_size
	rich.text = text.replace("[", "[lb]").replace("$", "[img=%dx%d]%s[/img]" % [s, s, Items.COIN])


# ---------------------------------------------------------------------------
# Info okno slotu (popis itemu pri najeti mysi)

const INFO_PAD = 6.0  # mezera pod textem v info okne

# Okno inventare (predek s metodou _show), ve kterem slot je
static func _findUI(node: Node) -> Node:
	var n = node.get_parent()
	while n and not n.has_method("_show"):
		n = n.get_parent()
	return n

# Info okno slotu presune do okna inventare (mimo ScrollContainer, ktery by ho
# u horni rady orizl) a umisti ho nad slot jako puvodne. Volat pred _fitInfo.
static func _placeInfo(info: Control, slot: Control) -> void:
	var root = _findUI(slot) as Control
	if root == null:
		return
	if not info.has_meta("rel"):
		info.set_meta("rel", Rect2(info.offset_left, info.offset_top, info.offset_right - info.offset_left, info.offset_bottom - info.offset_top))
	if info.get_parent() != root:
		info.reparent(root, false)
	var rel: Rect2 = info.get_meta("rel")
	var p = root.get_global_transform().affine_inverse() * slot.global_position
	info.offset_left = p.x + rel.position.x
	info.offset_right = p.x + rel.end.x
	info.offset_bottom = p.y + rel.end.y
	info.offset_top = info.offset_bottom - rel.size.y
	# kam okno dat, kdyz by nad slotem vyjelo z obrazovky (pod slot) - resi _fitInfo
	info.set_meta("below_y", p.y + slot.size.y - rel.end.y)

# Zvetsi info okno nahoru, aby se do nej vesel vsechen text
static func _fitInfo(info: Control) -> void:
	var title = info.get_child(0) as Control
	var lbl = info.get_child(1) as Label
	if not info.has_meta("base_h"):
		info.set_meta("base_h", info.offset_bottom - info.offset_top)
		# labely maji pozici v % okna - prepnout na pevnou pozici od horniho okraje,
		# aby se pri zvetseni okna neposouvaly
		var h0 = info.offset_bottom - info.offset_top
		for c in [title, lbl]:
			var top = c.anchor_top * h0 + c.offset_top
			var bottom = c.anchor_bottom * h0 + c.offset_bottom
			c.anchor_top = 0.0
			c.anchor_bottom = 0.0
			c.offset_top = top
			c.offset_bottom = bottom
	var base_h = info.get_meta("base_h")
	var ls = lbl.label_settings
	var font = ls.font if ls and ls.font else lbl.get_theme_font("font")
	var font_size = ls.font_size if ls else lbl.get_theme_font_size("font_size")
	var spacing = ls.line_spacing if ls else 0.0
	var lines = lbl.text.count("\n") + 1
	var text_h = lines * font.get_height(font_size) + (lines - 1) * spacing
	lbl.offset_bottom = lbl.offset_top + text_h
	info.offset_top = info.offset_bottom - maxf(base_h, lbl.offset_bottom + INFO_PAD)
	# info okno slotu v inventari by nahore vyjelo z obrazovky -> dat ho pod slot
	if info.has_meta("below_y") and info.get_global_transform_with_canvas().origin.y < 0.0:
		var h = info.offset_bottom - info.offset_top
		info.offset_bottom = info.get_meta("below_y") + h
		info.offset_top = info.get_meta("below_y")
