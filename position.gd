extends Node

# Autoload "Position": pamatuje si, kde se ma hrac objevit po zmene sceny
# (pos) a ze ktere sceny naposledy odesel (returnScene).


# pozice, na kterou player.gd v _ready() postavi hrace
var pos := Vector2(0, 0)
# scena, ze ktere hrac naposledy odesel pres transport (Home/Sleep se do ni vraci)
var returnScene := ""

# Scena, kam se vratit (returnScene, a kdyz zadna neni, tak fallback)
func returnOr(fallback: String) -> String:
	return returnScene if returnScene != "" else fallback
