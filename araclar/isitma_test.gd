extends Node
## Hazırlık sahnesi her karede en fazla bir yeni asker modeli kurmalı.
func _ready() -> void:
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = "egitim"
	var ana := preload("res://sahneler/ana.tscn").instantiate()
	add_child(ana)
	var once := 0
	var tepe := 0
	var kare := 0
	while is_instance_valid(ana._isitma) and kare < 180:
		var toplam := 0
		for n in ana._isitma.get_children():
			if n is AskerGorsel:
				toplam += 1
		tepe = maxi(tepe, toplam - once)
		once = toplam
		kare += 1
		await get_tree().process_frame
	await get_tree().process_frame
	var ok := once == 5 and tepe == 1 and ana._isitma == null and Savasci.hepsi.size() == 2
	print("ISITMA model=%d kare=%d tek_karede=%d savaşçı=%d" % [once, kare, tepe, Savasci.hepsi.size()])
	ana.free()
	get_tree().quit(0 if ok else 1)
