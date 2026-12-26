## Lite hvitt uthus i hagen vest for kårboligen, slik flyfotoene viser. Mål og plassering er anslått fra skråfoto.
class_name Uthus
extends Gardsbygg


func _init() -> void:
	senter = Vector2(-10.5, 24.5)
	vridning = -30.0
	lengde = 2.6
	bredde = 2.2
	gesims = 2.1
	mone = 3.0
	takutstikk = 0.25
	gulv_over_terreng = 0.1
	murhoyde_min = 0.15
	dekkmargin = [0.5, 0.5, 0.5, 0.5]


func _detaljer() -> void:
	_port("x+", 0, 0, 0.8, 1.9, _panel)
	_vindu("z+", 0, 0.9, 0.6, 0.6, 2, 2)
