class_name Joystick
extends RefCounted
## Sanal joystick için saf hareket hesabı (durumsuz, ayırma yapmaz).
## Radyal ölü bölge: merkezden uzaklık yarıçapın OLU_BOLGE oranına kadar
## (dahil) sıfır verir. Sonrasında büyüklük yarıçapta 1'e ulaşana dek
## doğrusal ve kesintisiz artar, ötesinde 1'de doyar. Yön her zaman korunur.

const OLU_BOLGE := 0.12

## fark: dokunuşun joystick merkezine göre farkı (piksel).
## yaricap: joystick yarıçapı (piksel). Geçersiz girdide Vector2.ZERO döner.
static func hareket(fark: Vector2, yaricap: float) -> Vector2:
	if not (is_finite(yaricap) and yaricap > 0.0):
		return Vector2.ZERO
	if not (is_finite(fark.x) and is_finite(fark.y)):
		return Vector2.ZERO
	var uzunluk := fark.length()
	if not is_finite(uzunluk):
		return Vector2.ZERO
	var oran := uzunluk / yaricap
	if not (oran > OLU_BOLGE):
		return Vector2.ZERO
	var buyukluk := minf((oran - OLU_BOLGE) / (1.0 - OLU_BOLGE), 1.0)
	return fark * (buyukluk / uzunluk)
