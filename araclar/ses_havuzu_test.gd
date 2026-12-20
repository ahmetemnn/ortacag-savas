extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	Ses._telefon = true
	Ses._havuz_boy = 2
	Ses._konumlu_cal("toynak", Vector3.ZERO, 0, 1, 1000)
	Ses._konumlu_cal("toynak", Vector3.ZERO, 0, 1, 1139)
	denetle(Ses._son_calis.toynak == 1000 and Ses._siradaki == 1, "Tekrar engeli")
	Ses._konumlu_cal("celik", Vector3.ZERO, 0, 1, 1100)
	denetle(Ses._siradaki == 0 and Ses._havuz[1].stream != null, "Çelik önceliği")
	Ses._konumlu_cal("toynak", Vector3.ZERO, 0, 1, 1140)
	denetle(Ses._son_calis.toynak == 1140 and is_equal_approx(Ses._havuz[0].volume_db, -16.0), "Dolu havuz")
	print("SES HAVUZU · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
