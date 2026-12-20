extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	var olustur := Kampanya.son_yuva() == -1 and not Kampanya.kayit_var(3)
	if olustur:
		Kampanya.yuva = 3
		Kampanya.yeni_oyun("tuccar", 2, true)
	var menu := preload("res://sahneler/ana_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	var egitim := false
	var son := 0.0
	for b in menu._icerik.get_children():
		if b.text.begins_with("Eğitim"):
			egitim = not b.disabled
		var r: Rect2 = b.get_global_rect()
		denetle(r.position.y >= son and r.end.y <= get_viewport().get_visible_rect().size.y - menu._u * 0.55, b.text)
		son = r.end.y
	denetle(egitim, "Eğitim menüsü")
	if olustur:
		Kampanya.kayit_sil(3)
	print("MENÜ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
