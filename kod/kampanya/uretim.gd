extends RefCounted
## Üretim: atölye türlerinin reçeteleri ve eldeki stokla yapılabilecek
## tam üretim adedi. Saf fonksiyonlar; durum tutmaz, stoğu değiştirmez.
## Kullanım: const Uretim := preload("res://kod/kampanya/uretim.gd")
##           var r := Uretim.recete("zirhci")       # {"demir": 1, "kumas": 1}
##           var n := Uretim.adet("zirhci", stok, 4)
## Zincirler (ör. yun -> kumas -> zirh) her aşamada ayrı adet() çağrısıyla
## kurulur; ara ürünü stoğa eklemek çağıranın işidir.

## Tür -> bir ürün için gereken girdi adetleri. Boş sözlük: girdisiz üretim.
const RECETELER := {
	"dokuma": {"yun": 1},
	"demirci": {"demir": 1},
	"silahci": {"demir": 1, "alet": 1},
	"zirhci": {"demir": 1, "kumas": 1},
	"saraphane": {"uzum": 1},
	"bira": {"tahil": 1},
	"comlekci": {},
	"demirmaden": {},
	"komurocak": {},
	"tasocak": {},
	"bickihane": {},
	"tuzla": {},
	"camci": {"komur": 2},
	"boyaci": {"ot": 1},
	"kuyumcu": {"gumus": 1},
}

## Bir ürün için girdi adetleri. Bilinmeyen türde {} döner.
## Dönen sözlük kopyadır; değiştirilmesi tabloyu etkilemez.
static func recete(tur: String) -> Dictionary:
	if not RECETELER.has(tur):
		return {}
	return (RECETELER[tur] as Dictionary).duplicate()

## Tüm girdiler ve kapasiteyle sınırlı tam üretim adedi (aşağı yuvarlanır).
## Bilinmeyen tür, kapasite <= 0, eksik girdi ya da geçersiz girdi değeri
## (sayı olmayan, negatif, NaN, sonsuz) 0 verir. Kesirli stok kabul edilir.
## Reçetede olmayan stok anahtarlarına bakılmaz. stok değiştirilmez.
static func adet(tur: String, stok: Dictionary, kapasite: int) -> int:
	if not RECETELER.has(tur) or kapasite <= 0:
		return 0
	var sonuc := kapasite
	var r: Dictionary = RECETELER[tur]
	for girdi in r:
		if not stok.has(girdi):
			return 0
		var v = stok[girdi]
		var t := typeof(v)
		if t != TYPE_INT and t != TYPE_FLOAT:
			return 0
		if t == TYPE_INT:
			if v < 0:
				return 0
			sonuc = mini(sonuc, int(v) / int(r[girdi]))
			continue
		var f := float(v)
		if is_nan(f) or is_inf(f) or f < 0.0:
			return 0
		var oran := f / float(r[girdi])
		if oran < float(sonuc):
			sonuc = int(floor(oran))
		if sonuc <= 0:
			return 0
	return sonuc
