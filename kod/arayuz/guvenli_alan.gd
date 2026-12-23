class_name GuvenliAlan
extends RefCounted
## Çentik, yuvarlak köşe ve ana ekran çizgisi payı (görünen tuval biriminde).
## x: iki yan (simetrik; telefon ters çevrilince yerler kaymasın), y: üst, z: alt.

## Testler payı buradan verir; negatifse gerçek cihaz okunur.
static var deneme := Vector3(-1, 0, 0)
static var _pay := Vector3.ZERO  # ekran oranı olarak
static var _an := -100000
static var _boyut := Vector2.ZERO

static func pay(b: Vector2) -> Vector3:
	var p := deneme
	if p.x < 0.0:
		var simdi := Time.get_ticks_msec()
		if simdi - _an > 2000 or b != _boyut:  # ekran dönünce eski pay kullanılmasın
			_an = simdi
			_boyut = b
			_pay = _oku()
		p = Vector3(_pay.x * b.x, _pay.y * b.y, _pay.z * b.y)
	p.x += Ayarlar.kenar_payi * b.x
	return p

static func _oku() -> Vector3:
	var o := Vector4.ZERO  # sol, üst, sağ, alt
	if OS.has_feature("web"):
		var m = JavaScriptBridge.eval("(function(){var s=getComputedStyle(document.documentElement),f=function(a){return parseFloat(s.getPropertyValue(a))||0};return [f('--gs')/innerWidth,f('--gu')/innerHeight,f('--gg')/innerWidth,f('--ga')/innerHeight].join(',')})()", true)
		if m is String:
			var d: PackedFloat64Array = m.split_floats(",")
			if d.size() == 4:
				o = Vector4(d[0], d[1], d[2], d[3])
	elif OS.has_feature("mobile"):
		var e := Vector2(DisplayServer.screen_get_size())
		var r := Rect2(DisplayServer.get_display_safe_area())
		if e.x > 0.0 and e.y > 0.0 and r.size.x > 0.0 and r.size.y > 0.0:
			o = Vector4(r.position.x / e.x, r.position.y / e.y, 1.0 - r.end.x / e.x, 1.0 - r.end.y / e.y)
	return sinirla(o)

## Bozuk ya da abartılı değer arayüzü ekranın ortasına sıkıştırmasın.
static func sinirla(o: Vector4) -> Vector3:
	if not o.is_finite():
		return Vector3.ZERO
	return Vector3(clampf(maxf(o.x, o.z), 0.0, 0.1), clampf(o.y, 0.0, 0.1), clampf(o.w, 0.0, 0.1))

## Menü ve harita arayüzünün birimi: tablette pencereler ekrana sığsın diye genişlikle de sınırlı.
static func arayuz_birimi(b: Vector2) -> float:
	return minf(b.y / 9.0, b.x / 17.0)  # 1.2: telefonda yazı ve düğmeler %11 büyüdü
