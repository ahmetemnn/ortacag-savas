extends Node
## godot --headless araclar/joystick_test.tscn
var hata := 0
var sayi := 0

func denetle(kosul: bool, ad: String) -> void:
	sayi += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func yakin(a: float, b: float, e := 1e-5) -> bool:
	return absf(a - b) <= e

func _ready() -> void:
	var r := 100.0
	var olu := Joystick.OLU_BOLGE
	# Ölü bölge (sınır dahil)
	denetle(Joystick.hareket(Vector2.ZERO, r) == Vector2.ZERO, "Merkez sıfır")
	denetle(Joystick.hareket(Vector2(5, 5), r) == Vector2.ZERO, "Ölü bölge içi sıfır")
	denetle(Joystick.hareket(Vector2(12, 0), r) == Vector2.ZERO, "Ölü bölge sınırı (0.12) sıfır")
	denetle(Joystick.hareket(Vector2(0, -12), r) == Vector2.ZERO, "Ölü bölge sınırı dikey sıfır")
	var c := Vector2(3, 4).normalized() * 12.0
	denetle(Joystick.hareket(c, r) == Vector2.ZERO, "Ölü bölge sınırı çapraz sıfır")
	# Sınırın hemen ötesi: küçük ama sıfır olmayan, sıçramasız
	var az := Joystick.hareket(Vector2(12.01, 0), r)
	denetle(az.x > 0.0 and az.length() < 0.001, "Sınır ötesi yumuşak başlangıç")
	# Doğrusal geçiş
	var orta := (olu + 1.0) * 0.5
	denetle(yakin(Joystick.hareket(Vector2(orta * r, 0), r).length(), 0.5), "Ölü bölge ile yarıçap arası yarım")
	var h1 := Joystick.hareket(Vector2(0.34 * r, 0), r).length()
	var h2 := Joystick.hareket(Vector2(0.56 * r, 0), r).length()
	var h3 := Joystick.hareket(Vector2(0.78 * r, 0), r).length()
	denetle(yakin(h2 - h1, h3 - h2), "Doğrusal artış")
	# Yarıçapta (tam çap değil) birim uzunluk ve doyum
	denetle(yakin(Joystick.hareket(Vector2(r, 0), r).length(), 1.0), "Yarıçapta birim uzunluk")
	denetle(yakin(Joystick.hareket(Vector2(0, r * 0.999), r).length(), (0.999 - olu) / (1.0 - olu)), "Yarıçap altında 1'den küçük")
	denetle(yakin(Joystick.hareket(Vector2(-2 * r, 0), r).length(), 1.0), "Tam çapta doyum")
	denetle(yakin(Joystick.hareket(Vector2(1e6, -1e6), r).length(), 1.0), "Çok uzakta doyum")
	# Yön koruma
	for aci in [0.0, 0.7, PI * 0.5, 2.3, PI, -1.1, -PI * 0.5]:
		var yon := Vector2.from_angle(aci)
		for oran in [0.2, 0.6, 1.0, 3.0]:
			var v := Joystick.hareket(yon * r * oran, r)
			denetle(yakin(v.normalized().dot(yon), 1.0), "Yön korunur %.2f/%.1f" % [aci, oran])
	# Ölçek bağımsızlığı
	denetle(Joystick.hareket(Vector2(30, 40), 100).is_equal_approx(Joystick.hareket(Vector2(150, 200), 500)), "Yarıçap ölçeği")
	# Monotonluk
	var once := -1.0
	var artan := true
	for i in 200:
		var u := Joystick.hareket(Vector2(i, 0), r).length()
		if u < once - 1e-6:
			artan = false
		once = u
	denetle(artan, "Büyüklük azalmaz")
	# Geçersiz girdi
	denetle(Joystick.hareket(Vector2(50, 0), 0.0) == Vector2.ZERO, "Sıfır yarıçap")
	denetle(Joystick.hareket(Vector2(50, 0), -10.0) == Vector2.ZERO, "Negatif yarıçap")
	denetle(Joystick.hareket(Vector2(50, 0), NAN) == Vector2.ZERO, "NaN yarıçap")
	denetle(Joystick.hareket(Vector2(50, 0), INF) == Vector2.ZERO, "Sonsuz yarıçap")
	denetle(Joystick.hareket(Vector2(NAN, 0), r) == Vector2.ZERO, "NaN fark")
	denetle(Joystick.hareket(Vector2(0, -INF), r) == Vector2.ZERO, "Sonsuz fark")
	denetle(Joystick.hareket(Vector2(1e30, 1e30), r) == Vector2.ZERO or yakin(Joystick.hareket(Vector2(1e30, 1e30), r).length(), 1.0), "Taşma güvenli")
	denetle(Joystick.hareket(Vector2(1e-30, 0), 1e-30).length() <= 1.0 + 1e-5, "Çok küçük yarıçap güvenli")
	# Performans: 100.000 çağrı
	var t := Time.get_ticks_usec()
	var top := Vector2.ZERO
	for i in 100000:
		top += Joystick.hareket(Vector2(i % 160 - 80, i % 97 - 48), 80.0)
	var sure := (Time.get_ticks_usec() - t) / 1000.0
	denetle(is_finite(top.x), "Toplu çağrı sonlu")
	print("JOYSTICK · %d denetim · %d hata · 100k çağrı %.1f ms" % [sayi, hata, sure])
	get_tree().quit(1 if hata else 0)
