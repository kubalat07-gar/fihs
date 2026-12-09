extends RefCounted

# Sdileny obsah Options (hlasitost, fullscreen) - pouziva pauzovaci menu i hlavni menu.
# Okno kolem (tmave pozadi + panel) dela UiHelpers._modal.

# Postavi VBox s nastavenim. on_back se zavola po kliknuti na Back
# (nastaveni se pred tim ulozi).
static func build(on_back: Callable) -> VBoxContainer:
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size = Vector2(260, 0)
	box.add_child(UiHelpers._title("OPTIONS"))

	var volLabel = Label.new()
	volLabel.text = "Volume"
	box.add_child(volLabel)
	var vol = HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = Save.settings.volume
	vol.custom_minimum_size = Vector2(220, 24)
	vol.value_changed.connect(func(v):
		Save.settings.volume = v
		Save.apply_settings())
	box.add_child(vol)

	var full = CheckButton.new()
	full.text = "Fullscreen"
	full.button_pressed = Save.settings.fullscreen
	full.toggled.connect(func(on):
		Save.settings.fullscreen = on
		Save.apply_settings())
	box.add_child(full)

	var back = Button.new()
	back.text = "Back"
	back.pressed.connect(func():
		Save.save_settings()
		on_back.call())
	box.add_child(back)
	return box
