extends Area2D

# Oblast pohybliveho pruhu v minihre.
# Pruh vjede do listy -> ukaze se. Vyjede z listy: kdyz byl zaseknuty, jen se
# schova (a zacne znovu), kdyz ne -> ryba utekla a minihra konci.

@onready var fishingFish = get_parent()
@onready var fishing = fishingFish.get_parent()

func _on_bar_area_entered(area: Area2D) -> void:
	if area.name == self.name:
		fishingFish.visible = true
		fishingFish.caught = false


func _on_bar_area_exited(_area: Area2D) -> void:
	if fishingFish.caught:
		fishingFish.visible = false
	else:
		fishing._end()
