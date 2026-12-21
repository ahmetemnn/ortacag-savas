extends RefCounted
## Tek hava kaynağı: harita, savaş, ekonomi ve testler aynı profili kullanır.
const Profil := preload("res://kod/oyun/mevsim_hava.gd")
const DILIM_SAAT := Profil.DILIM_SAAT
const CEPHE_DILIM := Profil.CEPHE_DILIM
const AZAMI_SAAT := Profil.AZAMI_SAAT
const AGIRLIK := Profil.AGIRLIK
const TURLER := Profil.TURLER
const BIYOMLAR := Profil.BIYOMLAR
const MEVSIMLER := Profil.MEVSIMLER

static func durum(saat: float, biyom: String) -> Dictionary:
	return Profil.durum(saat, biyom)
