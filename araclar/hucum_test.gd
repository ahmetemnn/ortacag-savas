extends Node
## godot --headless --fixed-fps 60 araclar/hucum_test.tscn -- --plan=2
func _ready() -> void:
	seed(2101)
	var ana := preload("res://sahneler/ana.tscn").instantiate()
	add_child(ana)
	var s := Savas.ornek
	s.mevzi_onayla()
	var kare := 0
	var temas := false
	var saglam := true
	while kare < 2400 and not s.bitti():
		await get_tree().physics_frame
		kare += 1
		if kare == 200:
			s.emir_ver(Birlik.Emir.SALDIR)
		if kare % 20 == 0:
			for a in Savasci.hepsi:
				temas = temas or a.can < a.azami_can
				saglam = saglam and a.govde.global_position.is_finite() and a.savrulma.is_finite()
				saglam = saglam and a.dayaniklilik >= 0.0 and a.dayaniklilik <= Savasci.AZAMI_DAYANIKLILIK
				saglam = saglam and a.karsi_firsat >= 0.0 and a.karsi_firsat <= 1.1
				if a.kalkan_azami > 0.0:
					saglam = saglam and a.kalkan == (a.kalkan_can > 0.0)
	print("HÜCUM plan=", s.dusman_plani, " kare=", kare, " temas=", temas, " sağlam=", saglam, " kalan=", s.muttefik_canli + s.dusman_canli)
	get_tree().quit(0 if temas and saglam and not s.geri_sayimda() else 1)
