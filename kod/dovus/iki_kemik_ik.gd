class_name IkiKemikIK
extends RefCounted
## OC-0041 · Saf iki kemik ters kinematik geometrisi (kol/bacak).
##
## Sahne, kemik veya zemin bilmez; tüm girdi ve çıktı aynı yerel koordinat sistemindedir.
## Kök noktası sabit kalır, kök-orta ve orta-uç uzunlukları girdideki gibi korunur.
## Global RNG yok, girdiyi değiştirmez; aynı girdi her zaman aynı sonucu verir.
##
## Dönüşler aynı uzayda, segmentin mevcut yönünden yeni yönüne en kısa güvenli dönüştür
## (kök_donus: kök-orta, orta_donus: orta-uç). Birbirine göreli değil, mutlaktır.

const EPS := 1.0e-6


## Sonuç sözlüğü: ok, orta, uc, kok_donus, orta_donus, eristi.
## agirlik 0 → girdi poz birebir; 1 → tam çözüm. Sınır dışı/bozuk ağırlık: NaN/INF → 0 (ok=false),
## aksi halde 0..1 aralığına kırpılır. Bozuk (NaN/INF) nokta girdisinde ok=false ve özgün poz döner.
## eristi: ağırlıklı hedef erişim aralığındaydı ve uç ona oturdu.
static func coz(kok: Vector3, orta: Vector3, uc: Vector3, hedef: Vector3, kutup: Vector3, agirlik: float = 1.0) -> Dictionary:
	if not (_sonlu(kok) and _sonlu(orta) and _sonlu(uc)):
		return _yedek(_temiz(kok), _temiz(orta), _temiz(uc), false)
	if not _sonlu(hedef) or not is_finite(agirlik):
		return _yedek(kok, orta, uc, false)
	var w := clampf(agirlik, 0.0, 1.0)
	if w <= 0.0:
		return _yedek(kok, orta, uc, true, true)
	var l1 := kok.distance_to(orta)
	var l2 := orta.distance_to(uc)
	if not (is_finite(l1) and is_finite(l2)):
		return _yedek(kok, orta, uc, false)
	var t := uc.lerp(hedef, w)
	var d := t - kok
	var mesafe := d.length()
	var en_az := absf(l1 - l2)
	var en_cok := l1 + l2
	var ulasilir := mesafe >= en_az - 1.0e-5 and mesafe <= en_cok + 1.0e-5
	var m := clampf(mesafe, en_az, en_cok)

	# Kök→hedef ekseni; hedef köke çakışıksa mevcut uç, o da çakışıksa sabit eksen.
	var u := Vector3.ZERO
	if mesafe > EPS:
		u = d / mesafe
	else:
		u = _yon_yedek(uc - kok, orta - kok)

	var n := _bukulme(kok, orta, uc, kutup, u)
	var a := 0.0
	var h := 0.0
	if m > EPS:
		a = (m * m + l1 * l1 - l2 * l2) / (2.0 * m)
		h = sqrt(maxf(0.0, l1 * l1 - a * a))
	else:
		# Üst üste duran uç (l1 == l2): orta, ekseni dik kesen dairede.
		a = 0.0
		h = l1
	var yeni_orta := kok + u * a + n * h
	var yeni_uc := kok + u * m
	# Uzunluk kesinliği: float birikimini orta-uç segmentinde gider.
	var s2 := yeni_uc - yeni_orta
	if s2.length() > EPS and l2 > EPS:
		yeni_uc = yeni_orta + s2.normalized() * l2
	if not (_sonlu(yeni_orta) and _sonlu(yeni_uc)):
		return _yedek(kok, orta, uc, false)
	var sonuc := {
		"ok": true,
		"orta": yeni_orta,
		"uc": yeni_uc,
		"kok_donus": _en_kisa(orta - kok, yeni_orta - kok),
		"orta_donus": _en_kisa(uc - orta, yeni_uc - yeni_orta),
		"eristi": ulasilir and yeni_uc.distance_to(t) <= 1.0e-4 * maxf(1.0, en_cok),
	}
	return sonuc


static func _yedek(kok: Vector3, orta: Vector3, uc: Vector3, ok: bool, eristi: bool = false) -> Dictionary:
	return {
		"ok": ok,
		"orta": orta,
		"uc": uc,
		"kok_donus": Quaternion.IDENTITY,
		"orta_donus": Quaternion.IDENTITY,
		"eristi": eristi,
	}


static func _sonlu(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) and is_finite(v.z)


static func _temiz(v: Vector3) -> Vector3:
	return Vector3(v.x if is_finite(v.x) else 0.0, v.y if is_finite(v.y) else 0.0, v.z if is_finite(v.z) else 0.0)


## Eksene dik buküm yönü: kutup noktası > mevcut buküm > sabit yedek düzlem.
static func _bukulme(kok: Vector3, orta: Vector3, uc: Vector3, kutup: Vector3, u: Vector3) -> Vector3:
	if _sonlu(kutup):
		var p := _dik(kutup - kok, u)
		if p.length() > EPS:
			return p.normalized()
	var mevcut := _dik(orta - kok, u)
	if mevcut.length() > EPS:
		return mevcut.normalized()
	# Dizi doğrusal: eksene en az paralel dünya ekseniyle deterministik düzlem.
	var ax := Vector3.RIGHT
	var ab := absf(u.x)
	if absf(u.y) < ab:
		ab = absf(u.y)
		ax = Vector3.UP
	if absf(u.z) < ab:
		ax = Vector3.BACK
	return _dik(ax, u).normalized()


static func _dik(v: Vector3, u: Vector3) -> Vector3:
	return v - u * v.dot(u)


static func _yon_yedek(birinci: Vector3, ikinci: Vector3) -> Vector3:
	if birinci.length() > EPS:
		return birinci.normalized()
	if ikinci.length() > EPS:
		return ikinci.normalized()
	return Vector3.BACK


## a yönünden b yönüne en kısa dönüş; sıfır uzunlukta birim, zıt yönde sabit dik eksen.
static func _en_kisa(a: Vector3, b: Vector3) -> Quaternion:
	var la := a.length()
	var lb := b.length()
	if la <= EPS or lb <= EPS:
		return Quaternion.IDENTITY
	var x := a / la
	var y := b / lb
	var dp := clampf(x.dot(y), -1.0, 1.0)
	var c := x.cross(y)
	# Dot değeri float hassasiyetiyle ±1'e yuvarlansa bile küçük gerçek açıyı koru.
	if c.length() > EPS:
		return Quaternion(c.normalized(), atan2(c.length(), dp))
	if dp >= 0.0:
		return Quaternion.IDENTITY
	else:
		var ax := Vector3.RIGHT
		var ab := absf(x.x)
		if absf(x.y) < ab:
			ab = absf(x.y)
			ax = Vector3.UP
		if absf(x.z) < ab:
			ax = Vector3.BACK
		var eks := x.cross(ax).normalized()
		return Quaternion(eks, PI)
