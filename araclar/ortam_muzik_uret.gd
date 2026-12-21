extends SceneTree
## Godot 4.8: godot --headless --script araclar/ortam_muzik_uret.gd
## Özgün sentezi çevrimdışı hazırla; oyun açılışında veya dokunma sırasında DSP yok.
const OM := preload("res://kod/oyun/ortam_muzik.gd")

func _initialize() -> void:
	var hata := false
	for tur in OM.TURLER_ORTAM:
		hata = OM.ortam(tur).save_to_wav("res://assets/ses/ortam_" + tur + ".wav") != OK or hata
	for tur in OM.TURLER_MUZIK:
		hata = OM.muzik(tur).save_to_wav("res://assets/ses/muzik_" + tur + ".wav") != OK or hata
	quit(1 if hata else 0)
