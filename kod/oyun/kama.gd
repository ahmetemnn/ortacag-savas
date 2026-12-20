extends RefCounted
## Kama (V/ok ucu) formasyonu: i. askerin sıra ve sütun ofseti.
## Sıra kapasiteleri 1, 3, 5, 7 ... (r. sıra 2r+1 kişi, r. sıradan önce r² kişi).
## Dönüş: X ortalanmış sütun (eksik son sıra da ortalanır), Y arkaya doğru 0'dan artan sıra.
## Geçersiz girdide (toplam < 1, i < 0 veya i >= toplam) Vector2.ZERO.
## Saf ve ayırmasız; sabit süreli (düzeltme döngüleri en fazla birkaç adım), mobilde her kare çağrılabilir.

static func yuva(i: int, toplam: int) -> Vector2:
	if toplam < 1 or i < 0 or i >= toplam:
		return Vector2.ZERO
	# Sıra = floor(sqrt(i)); float hatası taşma güvenli tamsayı kontrolüyle düzeltilir.
	var sira := int(sqrt(float(i)))
	while sira > 0 and sira > i / sira:
		sira -= 1
	while (sira + 1) <= i / (sira + 1):
		sira += 1
	var bas := sira * sira
	var sutun := i - bas
	var kalan := toplam - bas
	var adet := mini(2 * sira + 1, kalan)
	return Vector2(float(sutun) - float(adet - 1) * 0.5, float(sira))
