extends Control

# Okno akvarka: kazdy slot ukazuje jeden druh ryby (boost) z Inventory.boosts.

var aquarium   # 14 slotu v akvarku, kazdy pro jeden druh ryby

func _ready() -> void:
	aquarium = get_node("Box/Aquarium").get_children()
	z_index = 4096


# Prekresli sloty akvarka
func _show() -> void:
	var boosts = Inventory.boosts
	for i in aquarium.size():
		aquarium[i].item = boosts[i] if i < boosts.size() else Items.EMPTY
		aquarium[i]._update()
