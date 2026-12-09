extends Node

# Autoload "Save": ukladani a nacitani hry (vic savu ve slozce user://saves/)
# a nastaveni hry (hlasitost, fullscreen) v user://settings.cfg.

# Kazdy save je samostatny soubor ve slozce user://saves/
const SAVE_DIR: String = "user://saves/"
# stary jediny save (z doby pred vic savy) - porad se ukaze v Load game
const LEGACY_PATH: String = "user://FishSave.json"

# Data, ktera se zapisuji do save souboru.
# test = kontrola, ze se save opravdu nacetl (true jen u platneho savu)
var data: Dictionary = {
	"test": false,
	"inventory": 0,
	"money": 0,
	"quests": 0,
	"boosts": 0
}

# Nastaveni hry (Options v pauzovacim menu) - samostatny soubor, ne v savech
const SETTINGS_PATH: String = "user://settings.cfg"
var settings: Dictionary = {
	"volume": 1.0,        # 0..1
	"fullscreen": true,
}

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	settings.fullscreen = DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN
	var cfg = ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for k in settings:
			settings[k] = cfg.get_value("settings", k, settings[k])
		apply_settings()

# Pouzije nastaveni na hru: hlasitost hlavni sbernice (bus 0) a rezim okna
func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(settings.volume, 0.0001)))
	AudioServer.set_bus_mute(0, settings.volume <= 0.0)
	var fs = DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN
	if settings.fullscreen and !fs:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif !settings.fullscreen and fs:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

# Zapise nastaveni do user://settings.cfg
func save_settings() -> void:
	var cfg = ConfigFile.new()
	for k in settings:
		cfg.set_value("settings", k, settings[k])
	cfg.save(SETTINGS_PATH)


# Vezme aktualni stav hry a ulozi ho jako NOVY save
func save_game() -> String:
	data.inventory = Inventory.inv
	data.money = Inventory.money
	data.quests = Quests.quests
	data.boosts = Inventory.boosts
	return _save()

# Zapise Save.data do noveho souboru save_<cas v ms>.sav, vrati cestu ("" = chyba)
func _save() -> String:
	data.test = true
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var path = SAVE_DIR + "save_%d.sav" % int(Time.get_unix_time_from_system() * 1000.0)
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Nepodarilo se ulozit: " + path)
		return ""
	file.store_var(data)
	file.close()
	return path

# Seznam vsech savu, nejnovejsi prvni: [{"path", "time" (unix), "label"}]
func list_saves() -> Array:
	var saves = []
	var dir = DirAccess.open(SAVE_DIR)
	if dir:
		for f in dir.get_files():
			if f.ends_with(".sav"):
				saves.append(_saveInfo(SAVE_DIR + f))
	if FileAccess.file_exists(LEGACY_PATH):
		saves.append(_saveInfo(LEGACY_PATH))
	saves.sort_custom(func(a, b): return a["time"] > b["time"])
	return saves

# Info o jednom savu pro seznam v Load game (cesta, cas, popisek s datem)
func _saveInfo(path: String) -> Dictionary:
	var t = FileAccess.get_modified_time(path)
	# modified time je v UTC, prevedeme na mistni cas
	var bias = Time.get_time_zone_from_system().get("bias", 0) * 60
	var label = Time.get_datetime_string_from_unix_time(t + bias, true)
	return {"path" = path, "time" = t, "label" = label}

# Nacte konkretni save do Save.data. Vrati true kdyz se povedlo.
func load_from(path: String) -> bool:
	data.test = false
	if not FileAccess.file_exists(path):
		return false
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var fileData = file.get_var()
	file.close()
	if typeof(fileData) != TYPE_DICTIONARY:
		return false
	# stary save bez "money" (penize mel jako item v inventari) -> 0, ne penize z minuleho savu
	data.money = 0
	# prevezmou se jen zname klice, stare cesty k obrazkum se prepisou na nove
	for i in fileData:
		if data.has(i):
			data[i] = _remapRefs(fileData[i])
	return data.test

# Smaze save soubor. Vrati true kdyz se povedlo.
func delete_save(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK


# ---------------------------------------------------------------------------
# Stare cesty k obrazkum ve starych savech -> nove sprity
# (puvodni placeholdery + vsechny cesty pred reorganizaci slozky assets).
# Poradi kontroly: 1. REF_REMAP (presna cesta), 2. FOLDER_REMAP (cela slozka),
# 3. SPRITES_PNG_MOVED (soubory z puvodni slozky SpritesPNG).

# Soubory, ktere se pri presunu prejmenovaly (presna shoda cesty)
const REF_REMAP: Dictionary = {
	"res://assets/items/PlaceholderBait.png": "res://assets/sprites/items/baits/bait1.png",
	"res://assets/items/PlaceholderBait2.png": "res://assets/sprites/items/baits/bait2.png",
	"res://assets/items/PlaceholderBait3.png": "res://assets/sprites/items/baits/bait3.png",
	"res://assets/items/PlaceholderHook.png": "res://assets/sprites/items/hooks/hook1.png",
	"res://assets/items/PlaceholderHook2.png": "res://assets/sprites/items/hooks/hook2.png",
	"res://assets/items/PlaceholderHook3.png": "res://assets/sprites/items/hooks/hook3.png",
	"res://assets/items/PlaceholderMoney.png": "res://assets/sprites/items/coinSprite.png",
	"res://assets/SpritesPNG/fishRod1Sprite.png": "res://assets/sprites/items/rods/rod1.png",
	"res://assets/SpritesPNG/fishRod2Sprite.png": "res://assets/sprites/items/rods/rod2.png",
	"res://assets/SpritesPNG/fishRod3Sprite.png": "res://assets/sprites/items/rods/rod3.png",
	"res://assets/SpritesPNG/fishRod4Sprite.png": "res://assets/sprites/items/rods/rod4.png",
	"res://assets/SpritesPNG/hackySprite1.png": "res://assets/sprites/items/hooks/hook1.png",
	"res://assets/SpritesPNG/hackySprite2.png": "res://assets/sprites/items/hooks/hook2.png",
	"res://assets/SpritesPNG/hackySprite3.png": "res://assets/sprites/items/hooks/hook3.png",
	"res://assets/SpritesPNG/hackySprite4.png": "res://assets/sprites/items/hooks/hook4.png",
	"res://assets/SpritesPNG/dialogeBackground.png": "res://assets/sprites/ui/dialogueBackground.png",
	"res://assets/SpritesPNG/cut/inventory_slot.png": "res://assets/sprites/ui/inventory_slot.png",
	"res://assets/inventory/bypass.png": "res://assets/sprites/ui/bypass.png",
	"res://assets/inventory/PlaceholderInfo.png": "res://assets/sprites/placeholders/inventory/PlaceholderInfo.png",
	"res://assets/bg/tileSet.png": "res://assets/sprites/world/tileSet.png",
	"res://assets/sprites/characters/npc/boySprite.png": "res://assets/sprites/characters/npc/shopkeeper/boySprite.png",
}

# Cele slozky, ktere se presunuly (jmena souboru zustala stejna)
const FOLDER_REMAP: Dictionary = {
	"res://assets/SpritesPNG/fish/": "res://assets/sprites/items/fish/",
	"res://assets/SpritesPNG/baits/": "res://assets/sprites/items/baits/",
	"res://assets/SpritesPNG/snowman/": "res://assets/sprites/characters/npc/snowman/",
	"res://assets/sprites/characters/snowman/": "res://assets/sprites/characters/npc/snowman/",
	"res://assets/text/": "res://assets/sprites/placeholders/dialogue/",
	"res://assets/characters/": "res://assets/sprites/placeholders/characters/",
	"res://assets/fishing/": "res://assets/sprites/placeholders/fishing/",
	"res://assets/items/": "res://assets/sprites/placeholders/items/",
}

# Soubory primo ve stare slozce SpritesPNG -> do ktere podslozky res://assets/sprites/ se presunuly
const SPRITES_PNG = "res://assets/SpritesPNG/"
const SPRITES_PNG_MOVED: Dictionary = {
	"characters/player/": ["WalkCycleSprites.png", "WalkCycleSpritesf.png", "playerFace.png"],
	"characters/npc/shopkeeper/": ["boySprite.png"],
	"items/": ["coinSprite.png"],
	"world/": ["backGroundHouseSprite.png", "backGroundSprite.png", "bedSprite.png", "chairSprite.png", "signSprite.png", "treeSprite.png", "treeVariants.png", "aquarko.png", "aquarkoInventorySprite.png"],
	"ui/": ["inventorySprite.png", "buttonBackgroundIdkSprite.png", "textButtonSprite.png", "textButtonSprite_grey.png"],
	"fishing/": ["fishingBarBGSprite.png", "QTERingSprite.png", "QTEHitterSprite1.png", "QTEHitterSprite2.png"],
}

# Stara cesta k obrazku -> nova (kdyz neni stara, vrati se beze zmeny)
func _remapRef(path: String) -> String:
	if REF_REMAP.has(path):
		return REF_REMAP[path]
	for old in FOLDER_REMAP:
		if path.begins_with(old):
			return FOLDER_REMAP[old] + path.substr(old.length())
	if path.begins_with(SPRITES_PNG):
		var file = path.substr(SPRITES_PNG.length())
		for folder in SPRITES_PNG_MOVED:
			if file in SPRITES_PNG_MOVED[folder]:
				return "res://assets/sprites/" + folder + file
	return path

# Stare jmeno itemu + jeho obrazek -> nove jmeno
const NAME_REMAP: Dictionary = {
	"Bait|res://assets/sprites/items/baits/bait1.png": "Bread",
	"Bait3|res://assets/sprites/items/baits/bait3.png": "Worm",
}

# Projde hodnotu ze savu (i vnorena pole a slovniky), prepise stare cesty
# k obrazkum (_remapRef) a stara jmena itemu (NAME_REMAP)
func _remapRefs(value):
	match typeof(value):
		TYPE_STRING:
			return _remapRef(value)
		TYPE_ARRAY:
			for j in value.size():
				value[j] = _remapRefs(value[j])
			return value
		TYPE_DICTIONARY:
			for k in value.keys():
				value[k] = _remapRefs(value[k])
			# prejmenovane itemy ve starych savech (podle jmena + obrazku)
			if value.has("name") and value.has("ref"):
				var key = str(value["name"]) + "|" + str(value["ref"])
				if NAME_REMAP.has(key):
					value["name"] = NAME_REMAP[key]
			return value
	return value
