extends RefCounted
## Yakın dövüş kritik vuruş çarpanı. Saf ve belirlenimci: RNG yok, durum yok.
## Kullanım: const Kritik := preload("res://kod/dovus/kritik.gd")
##           var c := Kritik.carpan(guc, dayaniklilik, karsi, arkadan, acik)
## Girdiler:
##   guc           saldırı gücü, geçerli aralık 0..1 (Savasci.guc)
##   dayaniklilik  saldıranın kalan dayanıklılığı (0..100, Savasci.dayaniklilik)
##   karsi         vuruş karşı saldırıdan geliyor
##   arkadan       hedef arkadan vuruluyor
##   acik          hedef açık: sersem ya da saldırı hazırlığında
## Kural: güç < 0.9, dayanıklılık < 15 veya geçersiz girdi → 1.0.
##        Aksi halde avantaj sayısı 3 → 1.3, 2 → 1.2, 0-1 → 1.0.

const ESIK_GUC := 0.9
const ESIK_DAYANIKLILIK := 15.0
const AZAMI_GUC := 1.0
const YOK := 1.0
const IKILI := 1.2
const UCLU := 1.3

static func carpan(guc: float, dayaniklilik: float, karsi: bool, arkadan: bool, acik: bool) -> float:
	# NaN karşılaştırmaları false döndüğünden önce sonluluk denetlenir.
	if not is_finite(guc) or not is_finite(dayaniklilik):
		return YOK
	if guc < ESIK_GUC or guc > AZAMI_GUC:
		return YOK
	if dayaniklilik < ESIK_DAYANIKLILIK or dayaniklilik > 100.0:
		return YOK
	var avantaj := int(karsi) + int(arkadan) + int(acik)
	if avantaj >= 3:
		return UCLU
	if avantaj == 2:
		return IKILI
	return YOK
