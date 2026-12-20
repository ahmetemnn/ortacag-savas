extends Node
## godot --headless araclar/sancak_test.tscn
## OC-0028 regresyonu: görüş alanının dışında, kamera düzlemine yakın birliğin sancağı
## devasa ekran koordinatına düşer ve çokgen üçgenlemesi başarısız olur. Hud bu sancağı atlamalı.

var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func sancak_cokgeni(e: Vector2, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([e + Vector2(-w * 0.5, 0), e + Vector2(w * 0.5, 0), e + Vector2(w * 0.5, h), e + Vector2(0, h * 1.25), e + Vector2(-w * 0.5, h)])

func _ready() -> void:
	var ekran := Vector2(1280, 720)
	var w := 123.0
	var h := 88.6
	# hücum planı 0'da yakalanan gerçek değerler
	var kotu := Vector2(13826412.0, -561445.4)
	denetle(Geometry2D.triangulate_polygon(sancak_cokgeni(kotu, w, h)).is_empty(), "Hata koşulu yeniden üretilemedi (çokgen üçgenlenebiliyor)")
	denetle(not Hud.sancak_ekranda(kotu, w, h, ekran), "Devasa koordinatlı sancak atlanmadı")
	denetle(not Hud.sancak_ekranda(Vector2(NAN, 10), w, h, ekran), "NaN koordinat atlanmadı")
	denetle(not Hud.sancak_ekranda(Vector2(INF, 10), w, h, ekran), "Sonsuz koordinat atlanmadı")
	denetle(not Hud.sancak_ekranda(Vector2(-w * 1.5, 300), w, h, ekran), "Tamamen soldaki sancak atlanmadı")
	denetle(not Hud.sancak_ekranda(Vector2(600, ekran.y + h * 2.5), w, h, ekran), "Tamamen alttaki sancak atlanmadı")
	# Görünen (tamamen ya da kısmen) sancaklar korunmalı ve üçgenlenebilmeli
	for e in [ekran * 0.5, Vector2(5, 5), Vector2(-w * 0.4, 200), Vector2(ekran.x + w * 0.4, 400), Vector2(640, -h * 1.5), Vector2(640, ekran.y + h)]:
		denetle(Hud.sancak_ekranda(e, w, h, ekran), "Görünür sancak atlandı: %s" % [e])
		denetle(not Geometry2D.triangulate_polygon(sancak_cokgeni(e, w, h)).is_empty(), "Görünür sancak üçgenlenemedi: %s" % [e])
	# Gerçek kamera: önünde ama neredeyse 90° yanda kalan nokta
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.global_position = Vector3.ZERO
	await get_tree().process_frame
	var p := Vector3(4000.0, -160.0, -kam.near * 1.01)  # yakın düzlemin hemen önü, ekranın çok dışı
	denetle(not kam.is_position_behind(p), "Deneme noktası kameranın arkasında kaldı")
	var e := kam.unproject_position(p)
	denetle(e.length() > 1.0e5, "Kenardaki nokta devasa koordinata düşmedi: %s" % [e])
	denetle(Geometry2D.triangulate_polygon(sancak_cokgeni(e, w, h)).is_empty(), "Kamera kenarı hatayı üretmedi: %s" % [e])
	denetle(not Hud.sancak_ekranda(e, w, h, get_viewport().get_visible_rect().size), "Kamera kenarındaki sancak atlanmadı")
	var orta := kam.unproject_position(Vector3(0, 0, -20))
	denetle(Hud.sancak_ekranda(orta, w, h, get_viewport().get_visible_rect().size), "Kamera önündeki sancak atlandı")
	print("SANCAK %d/%d" % [sayi - hata, sayi])
	get_tree().quit(0 if hata == 0 else 1)
