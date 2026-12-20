extends Node
## godot --headless araclar/animasyon_test.tscn
var hata := 0
var sayi := 0

func denetle(kosul: bool, ad: String) -> void:
	sayi += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	var kam := Camera3D.new()
	add_child(kam)
	kam.make_current()
	AskerGorsel.ortak_guncelle(get_viewport())
	denetle(AskerGorsel.lod_araligi(Vector3.FORWARD * 5, 1) == 1, "Yakın asker")
	denetle(AskerGorsel.lod_araligi(Vector3.FORWARD * 70, 1) == 6, "Uzak asker")
	denetle(AskerGorsel.lod_araligi(Vector3.BACK * 70, 1) == 8, "Kamera arkası")
	var mesafe := Vector3.FORWARD * 26
	var normal := AskerGorsel.lod_araligi(mesafe, 1)
	AskerGorsel._kalabalik = 200
	denetle(AskerGorsel.lod_araligi(mesafe, 1) > normal, "Kalabalık savaş")
	denetle(AskerGorsel.lod_araligi(Vector3.FORWARD * 5, 1) == 1, "Kalabalıkta yakın asker")
	AskerGorsel._telefon = true
	denetle(AskerGorsel.lod_araligi(Vector3.FORWARD * 7, 1) == 1, "Mobil yakın dövüş")
	denetle(AskerGorsel.lod_araligi(Vector3.FORWARD * 8, 1) == 2, "Mobil kalabalıkta orta mesafe")
	AskerGorsel._kalabalik = 119
	denetle(AskerGorsel.lod_araligi(Vector3.FORWARD * 8, 1) == 1, "Küçük savaşta tam hız")
	AskerGorsel._kalabalik = 200
	AskerGorsel._telefon = Ayarlar.telefon()
	var at := AtModeli.olustur(Color.WHITE)
	add_child(at)
	at.position = Vector3.BACK * 70
	at._bekleme = 0
	var once := AskerGorsel.ilerletme_sayaci
	for i in 8:
		at._process(1.0 / 60.0)
	denetle(AskerGorsel.ilerletme_sayaci == once + 1, "Uzak at")
	at.yakin_ses = true
	at._bekleme = 4
	for i in 3:
		at._process(1.0 / 60.0)
	denetle(AskerGorsel.ilerletme_sayaci == once + 4 and at._biriken == 0.0, "Oyuncunun atı ilk kareden itibaren güncellenir")
	at.free()
	print("ANİMASYON · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
