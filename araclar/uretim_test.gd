extends Node
## godot --headless res://araclar/uretim_test.tscn
## Üretim: reçeteler, kapasite sınırı, kesirli stok, bozuk değerler,
## stoğun korunması ve çok aşamalı zincirler.
const Uretim := preload("res://kod/kampanya/uretim.gd")
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_receteler()
	_temel_adet()
	_kesirli()
	_bozuk_degerler()
	_kapasite()
	_stok_korunur()
	_zincir()
	print("URETIM · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _receteler() -> void:
	var beklenen := {
		"dokuma": {"yun": 1},
		"demirci": {"demir": 1},
		"silahci": {"demir": 1, "alet": 1},
		"zirhci": {"demir": 1, "kumas": 1},
		"saraphane": {"uzum": 1},
		"bira": {"tahil": 1},
		"comlekci": {},
	}
	for tur in beklenen:
		denetle(Uretim.recete(tur) == beklenen[tur], "Reçete " + tur)
	for tur in ["", "bilinmeyen", "Dokuma", " dokuma"]:
		denetle(Uretim.recete(tur).is_empty(), "Bilinmeyen reçete boş: '%s'" % tur)
	# Dönen sözlük kopya.
	var r := Uretim.recete("silahci")
	r["demir"] = 99
	r["altin"] = 5
	denetle(Uretim.recete("silahci") == {"demir": 1, "alet": 1}, "Reçete kopyası tabloyu bozmaz")

func _temel_adet() -> void:
	denetle(Uretim.adet("dokuma", {"yun": 3}, 10) == 3, "dokuma yun 3")
	denetle(Uretim.adet("demirci", {"demir": 5}, 10) == 5, "demirci demir 5")
	denetle(Uretim.adet("silahci", {"demir": 5, "alet": 2}, 10) == 2, "silahci alet sınırlar")
	denetle(Uretim.adet("silahci", {"demir": 1, "alet": 7}, 10) == 1, "silahci demir sınırlar")
	denetle(Uretim.adet("zirhci", {"demir": 4, "kumas": 6}, 10) == 4, "zirhci demir sınırlar")
	denetle(Uretim.adet("saraphane", {"uzum": 2}, 10) == 2, "saraphane")
	denetle(Uretim.adet("bira", {"tahil": 8}, 10) == 8, "bira")
	denetle(Uretim.adet("comlekci", {}, 6) == 6, "comlekci girdisiz kapasite")
	denetle(Uretim.adet("comlekci", {"kil": "bozuk"}, 3) == 3, "comlekci ilgisiz anahtar yok sayılır")
	denetle(Uretim.adet("bilinmeyen", {"yun": 5}, 10) == 0, "Bilinmeyen tür sıfır")
	denetle(Uretim.adet("", {}, 10) == 0, "Boş tür sıfır")
	denetle(Uretim.adet("dokuma", {}, 10) == 0, "Eksik girdi sıfır")
	denetle(Uretim.adet("silahci", {"demir": 5}, 10) == 0, "Bir girdi eksik sıfır")
	denetle(Uretim.adet("zirhci", {"demir": 5, "kumas": 0}, 10) == 0, "Sıfır girdi sıfır")
	denetle(Uretim.adet("dokuma", {"yun": 5, "demir": -3, "x": null}, 10) == 5,
		"İlgisiz bozuk anahtar etkilemez")

func _kesirli() -> void:
	denetle(Uretim.adet("dokuma", {"yun": 2.9}, 10) == 2, "Kesirli aşağı yuvarlanır")
	denetle(Uretim.adet("dokuma", {"yun": 0.99}, 10) == 0, "Birden küçük sıfır")
	denetle(Uretim.adet("dokuma", {"yun": 3.0}, 10) == 3, "Tam float")
	denetle(Uretim.adet("silahci", {"demir": 4.5, "alet": 3.2}, 10) == 3, "İki kesirli girdi")
	denetle(Uretim.adet("zirhci", {"demir": 2.999999, "kumas": 9}, 10) == 2, "Sınıra yakın kesir")
	denetle(Uretim.adet("bira", {"tahil": 7.7}, 5) == 5, "Kesirli stok kapasiteyle sınırlı")
	denetle(Uretim.adet("bira", {"tahil": 1e30}, 4) == 4, "Çok büyük stok taşmaz")
	denetle(Uretim.adet("bira", {"tahil": 9223372036854775807}, 7) == 7, "En büyük int taşmaz")

func _bozuk_degerler() -> void:
	var bozuklar := [
		-1, -0.5, NAN, INF, -INF, null, "3", true, false,
		[3], {"a": 3}, Vector2(3, 3), StringName("3"),
	]
	for v in bozuklar:
		denetle(Uretim.adet("dokuma", {"yun": v}, 10) == 0, "Bozuk tekli girdi: %s" % [v])
		denetle(Uretim.adet("silahci", {"demir": 5, "alet": v}, 10) == 0,
			"Bozuk ikinci girdi: %s" % [v])
		denetle(Uretim.adet("silahci", {"demir": v, "alet": 5}, 10) == 0,
			"Bozuk ilk girdi: %s" % [v])
	# Sayı anahtar "yun" girdisi sayılmaz.
	denetle(Uretim.adet("dokuma", {1: 4}, 10) == 0, "Sayı anahtar eksik sayılır")

func _kapasite() -> void:
	denetle(Uretim.adet("dokuma", {"yun": 9007199254740993}, 9007199254740995) == 9007199254740993, "Büyük tamsayı stokta hassasiyet")
	for k in [0, -1, -100, -9223372036854775807]:
		denetle(Uretim.adet("dokuma", {"yun": 5}, k) == 0, "Kapasite %d sıfır" % k)
		denetle(Uretim.adet("comlekci", {}, k) == 0, "Girdisiz kapasite %d sıfır" % k)
	denetle(Uretim.adet("dokuma", {"yun": 5}, 1) == 1, "Kapasite 1")
	denetle(Uretim.adet("dokuma", {"yun": 5}, 5) == 5, "Kapasite eşit")
	denetle(Uretim.adet("comlekci", {}, 9223372036854775807) == 9223372036854775807,
		"Girdisiz büyük kapasite")

func _stok_korunur() -> void:
	var stok := {"demir": 4.5, "alet": 2, "kumas": NAN, "yun": "bozuk", "uzum": -1}
	var kopya := stok.duplicate(true)
	for tur in ["dokuma", "demirci", "silahci", "zirhci", "saraphane", "bira", "comlekci", "yok"]:
		Uretim.adet(tur, stok, 3)
	denetle(stok.size() == kopya.size(), "Stok anahtar sayısı korunur")
	for a in kopya:
		var v = kopya[a]
		var esit: bool = (typeof(v) == TYPE_FLOAT and is_nan(v) and is_nan(stok[a])) or stok[a] == v
		denetle(stok.has(a) and esit, "Stok değeri korunur: " + a)
	var bos := {}
	Uretim.adet("dokuma", bos, 5)
	denetle(bos.is_empty(), "Boş stok değişmez")
	var kilitli := {"yun": 3}
	kilitli.make_read_only()
	denetle(Uretim.adet("dokuma", kilitli, 5) == 3, "Salt okunur stok okunur")

## Çok aşamalı zincir: yün -> kumaş (dokuma), demir -> alet (demirci),
## ardından zırh ve silah. Ara ürünler çağıran tarafından stoğa eklenir.
func _uygula(stok: Dictionary, tur: String, cikti: String, kapasite: int) -> int:
	var n := Uretim.adet(tur, stok, kapasite)
	var r := Uretim.recete(tur)
	for g in r:
		stok[g] -= r[g] * n
	stok[cikti] = stok.get(cikti, 0) + n
	return n

func _zincir() -> void:
	var stok := {"yun": 5, "demir": 7.5}
	denetle(Uretim.adet("zirhci", stok, 10) == 0, "Kumaş yokken zırh yok")
	denetle(_uygula(stok, "dokuma", "kumas", 3) == 3, "Dokuma kapasiteyle 3")
	denetle(_uygula(stok, "demirci", "alet", 2) == 2, "Demirci 2 alet")
	denetle(is_equal_approx(stok["demir"], 5.5), "Demir 5.5 kaldı")
	denetle(_uygula(stok, "zirhci", "zirh", 10) == 3, "Zırh kumaşla sınırlı 3")
	denetle(is_equal_approx(stok["demir"], 2.5), "Demir 2.5 kaldı")
	denetle(_uygula(stok, "silahci", "silah", 10) == 2, "Silah kesirli demirle 2")
	denetle(is_equal_approx(stok["demir"], 0.5), "Demir 0.5 kaldı")
	denetle(Uretim.adet("silahci", stok, 10) == 0, "Kesirli artık demir üretmez")
	denetle(stok["kumas"] == 0 and stok["alet"] == 0 and stok["yun"] == 2, "Zincir artıkları")
	denetle(stok["zirh"] == 3 and stok["silah"] == 2, "Zincir ürünleri")
	# Uzun zincir: sıfır kapasiteli ara aşama zinciri keser.
	var s2 := {"yun": 4, "demir": 4}
	denetle(_uygula(s2, "dokuma", "kumas", 0) == 0, "Kapalı dokuma")
	denetle(Uretim.adet("zirhci", s2, 10) == 0, "Kesik zincirde zırh yok")
