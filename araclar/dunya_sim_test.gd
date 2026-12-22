extends Node
## 0.82: kısa oyuncusuz dünya koşusu tutarlı kalır; ordular haritadan çıkmaz.
const YUVA := 902084
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	denetle(not K.gecilir_mi(Vector2(-223, -118)) and not K.gecilir_mi(Vector2(0, 170)), "haritanın dışı geçilmez")
	var s := Node.new()
	s.set_script(preload("res://araclar/dunya_sim.gd"))
	s.set_meta("sinama", true)
	add_child(s)
	await s.kur(82)
	await s.ilerlet(40, 0.5)
	denetle(s.hatalar.is_empty(), "40 gün tutarlı: %s" % s.hatalar)
	denetle(K.gun() >= 40 and s.fetih < 60, "fetih temposu (%d)" % s.fetih)
	denetle(K.ordular.filter(func(o): return o["tur"] == "lord").size() == 104, "104 lord yerinde")
	denetle(K.gunluk.size() <= 150, "günlük sınırlı")
	K.kaydet()
	var once: int = K.ordular.size()
	denetle(K.yukle(YUVA) and K.ordular.size() == once, "uzun oyun kaydı açılır")
	K.kayit_sil(YUVA)
	print("DÜNYA SİMÜLASYONU · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)
