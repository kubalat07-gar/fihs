extends Node

# Autoload "Quests": stav questu jako pole true/false (index = cislo questu).
# Uklada se do savu.

var quests: Array[bool]

# Questy snehulaka: nejdriv vylovit salu, pak klobouk
# (indexy v quests, main_menu ma quests = 10)
const SCARF_STARTED = 4
const SCARF_DONE = 5
const HAT_STARTED = 6
const HAT_DONE = 7
const CARROT_PICKED = 8   # sebral jsi mrkev (nos), co snehulakovi spadla pri utek (boost: 50% sance na 2x ryby, 1.5x cena)
const QUEST_ITEM_CHANCE = 0.35   # sance, ze pri chytani zabere quest item misto ryby

# [quest item (data v Items), index "zacal", index "hotovo"]
const QUEST_ITEMS = [
	[Items.SCARF, SCARF_STARTED, SCARF_DONE],
	[Items.HAT, HAT_STARTED, HAT_DONE],
]

# Bezpecne cteni/zapis (pri spusteni levelu primo z editoru je quests prazdne)
func _hasQuest(i: int) -> bool:
	return i < quests.size() and quests[i]

func _setQuest(i: int, value: bool = true) -> void:
	while quests.size() <= i:
		quests.append(false)
	quests[i] = value

# Quest item, ktery jde ted vylovit ({} = zadny)
func _fishableQuestItem() -> Dictionary:
	for q in QUEST_ITEMS:
		if _hasQuest(q[1]) and !_hasQuest(q[2]) and !Inventory._hasItem(q[0]["name"]):
			return q[0]
	return {}
