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

## Kalesiz krallık yıkılır, köyleri dağılır, sonra yurdunda yeniden doğar.
func _denge() -> void:
	var D := K.DunyaDengesi
	if K.IcSavas.var_mi():
		K.IcSavas._kapat(K.IcSavas.ana())
	var ilk: String = D.kaleler(3)[0]["ad"]
	for y in D.kaleler(3):
		y["krallik"] = 0
		y["sahip"] = "Sen" if y["ad"] == ilk else K.IcSavas.hukumdar(0)
	var oyuncunun: Array = K.yerlesimler.filter(func(y): return y["sahip"] == "Sen").map(func(y): return y["ad"])
	D.gunluk()
	denetle(K.yasiyor(3) and K.denge["kalesiz"].has(3), "kalesiz krallığa süre tanınır")
	K.denge["kalesiz"][3] = K.gun() - D.KALESIZ_SURE
	D.gunluk()
	denetle(not K.yasiyor(3) and K.yerlesimler.all(func(y): return K.yer_krallik(y) != 3), "yıkılır, köyleri dağılır")
	denetle(K.ordular.all(func(o): return o["krallik"] != 3), "lordları başka krallığa geçer")
	denetle(D.yeniden_dog(3) and K.yasiyor(3) and D.kaleler(3).size() >= 1, "eski başkentinde yeniden doğar")
	denetle(K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 3).size() >= 10, "eski lordları döner")
	denetle(oyuncunun.all(func(a): return K.yerlesim_bul(a)["sahip"] == "Sen"), "oyuncunun toprağına dokunulmaz")
	var adlar: Array = K.ordular.filter(func(o): return o["tur"] == "lord").map(func(o): return o["ad"])
	denetle(adlar.size() == 104 and adlar.all(func(a): return adlar.count(a) == 1), "lordlar yinelenmez")
	var giden: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 5 and int(o["lord_no"]) > 3)[0]
	K.ordular.erase(giden)
	D._lord_yerleri()
	denetle(K.ordular.filter(func(o): return o["tur"] == "lord").size() == 104, "boşalan lord yeri dolar")
	denetle(D.dogrula({"kalesiz": {99: 1, 2: "x"}, "yikildi": 4}) == {"kalesiz": {}, "yikildi": {}}, "bozuk denge kaydı")

func _inceleme() -> void:
	var D := K.DunyaDengesi
	# Vasal oyuncunun köyü kendi sancağında kalır
	K.yeni_oyun("lord", 3, false)
	seed(3)
	var koy: Dictionary = K.yerlesimler.filter(func(y): return y["sahip"] == "Sen")[0]
	for y in D.kaleler(3):
		y["krallik"] = 0
		y["sahip"] = K.IcSavas.hukumdar(0)
	K.kisisel_dusman = [3]
	K.denge = {"kalesiz": {3: K.gun() - D.KALESIZ_SURE}, "yikildi": {}}
	D._kalesizler()
	denetle(K.statu == "kral" and koy["krallik"] == K.OYUNCU_K, "vasalın köyü kendisinde kalır")
	denetle(K.denge["yikildi"].has(3) and not K.kisisel_dusman.has(3), "yıkılış günü yazılır, eski husumet biter")
	# Esir hükümdar ve başka yerde taht alan lord
	var kral: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord" and o["ad"] == K.LORDLAR[3][0])[0]
	kral["esir"] = true
	var tolun: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord" and o["ad"] == K.lord_adi(3, 4))[0]
	tolun["krallik"] = 4
	K.IcSavas.durum()["hukumdar"][4] = tolun["ad"]
	denetle(D.yeniden_dog(3), "doğuş")
	for k in [3, 4]:
		var h: String = K.IcSavas.hukumdar(k)
		denetle(K.ordular.any(func(o): return o["tur"] == "lord" and o["ad"] == h and o["krallik"] == k and not o.get("esir", false)), "hükümdar kendi krallığında (%d)" % k)
		denetle(K.yerlesimler.all(func(y): return K.yer_krallik(y) != k or y["sahip"] == "Sen" or K.ordular.any(func(o): return o["ad"] == y["sahip"] and o["krallik"] == k)), "toprak sahibi aynı safta (%d)" % k)
	denetle(K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 3 and o["lord_no"] == 0).size() == 1, "tek hükümdar numarası")
	# Süren kuşatma silinmez
	for y in D.kaleler(3):
		y["krallik"] = 0
	K._krallik_yikildi(3)
	var sehir: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "sehir" and K.bolge(y["konum"].x, y["konum"].y) == 3)[0]
	K.kusatma = {"yer": sehir["ad"]}
	denetle(not D.yeniden_dog(3) and K.kusatma["yer"] == sehir["ad"], "kuşatılan yurtta doğuş bekler")
	K.kusatma = {}
	# Eski kayıt: yıkılış günü yok, köy ve ordu sınırın dışında
	K.denge = {}
	var kiyi: Dictionary = K.yerlesim_bul("Fiskeby")
	kiyi["konum"] = Vector2(-223.2, -118.2)
	var o: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord")[0]
	o["konum"] = Vector2(-224, -117)
	var id: int = o["id"]
	K.kaydet()
	denetle(K.yukle(YUVA) and K.denge["yikildi"].has(3), "eski kayıtta yıkılış günü tamamlanır")
	var p: Vector2 = K.yerlesim_bul("Fiskeby")["konum"]
	var yol: PackedVector2Array = K.yol_bul(K.oyuncu()["konum"], p)
	denetle(K.gecilir_mi(p) and K.gecilir_mi(K.ordu_bul(id)["konum"]) and yol[-1].distance_to(p) < 1.0, "sınır dışındakiler içeri alınır, köye varılır")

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
	_denge()
	K.kaydet()
	var once: int = K.ordular.size()
	denetle(K.yukle(YUVA) and K.ordular.size() == once, "uzun oyun kaydı açılır")
	_inceleme()
	K.kayit_sil(YUVA)
	print("DÜNYA SİMÜLASYONU · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)
