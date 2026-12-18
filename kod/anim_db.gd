extends Node
## Mixamo animasyonlarını yükler, önbelleğe alır ve tek bir AnimationLibrary olarak sunar.
## Bütün Mixamo karakterleri aynı iskeleti kullandığı için aynı kütüphane hepsine takılabilir.

const SS := "res://assets/animasyon/kilic_kalkan/sword and shield %s.fbx"
const LB := "res://assets/animasyon/okcu/standing %s.fbx"

## anahtar -> [dosya, döngü mü, yerinde mi (kök hareketi silinsin mi)]
const LISTE := {
	"bekle": [SS % "idle", true, true],
	"yuru": [SS % "walk", true, true],
	"kos": [SS % "run", true, true],
	"yan_sol": [SS % "strafe", true, true],
	"yan_sag": [SS % "strafe (2)", true, true],
	"geri": [SS % "walk (2)", true, true],
	"atak_tepe": [SS % "slash (4)", false, true],
	"atak_sol": [SS % "attack (3)", false, true],
	"atak_sag": [SS % "slash (5)", false, true],
	"atak_durt": [SS % "attack (4)", false, true],
	"blok": [SS % "block idle", true, true],
	"blok_darbe": [SS % "block", false, true],
	"darbe": [SS % "impact", false, true],
	"darbe2": [SS % "impact (2)", false, true],
	"olum": [SS % "death", false, false],
	"olum2": [SS % "death (2)", false, false],
	# okçu
	"ok_bekle": [LB % "idle 01", true, true],
	"ok_kos": [LB % "run forward", true, true],
	"ok_cek": [LB % "draw arrow", false, true],
	"ok_nisan": [LB % "aim overdraw", false, true],
	"ok_geri": [LB % "run back", true, true],
	"ok_darbe": [LB % "react small from front", false, true],
	"ok_olum2": [LB % "death forward 01", false, false],
	"ok_at": [LB % "aim recoil", false, true],
	"ok_olum": [LB % "death backward 01", false, false],
}

## Saldırı animasyonlarında kılıcın kalkış ve vuruş anları (saniye).
## Değerler el kemiğinin hareketi ölçülerek bulundu.
## bas: animasyonun oynatılmaya başlanacağı an (uzun girişleri atlamak için)
## tepe: kılıcın en geride olduğu an (basılı tutulurken burada beklenir)
## vurus: darbenin hedefe ulaştığı an
## son: toparlanmanın bittiği an
const ATAK := {
	"atak_tepe": {"bas": 0.55, "tepe": 1.15, "vurus": 1.42, "son": 1.9},
	"atak_sol": {"bas": 0.15, "tepe": 0.68, "vurus": 0.86, "son": 1.3},
	"atak_sag": {"bas": 0.1, "tepe": 0.52, "vurus": 0.68, "son": 1.1},
	"atak_durt": {"bas": 0.0, "tepe": 0.3, "vurus": 0.42, "son": 0.85},
}

var kutuphane: AnimationLibrary

func _ready() -> void:
	kutuphane = AnimationLibrary.new()
	for anahtar in LISTE:
		var kayit: Array = LISTE[anahtar]
		var an := _yukle(kayit[0], kayit[2])
		if an == null:
			push_warning("Animasyon yüklenemedi: " + kayit[0])
			continue
		an.loop_mode = Animation.LOOP_LINEAR if kayit[1] else Animation.LOOP_NONE
		kutuphane.add_animation(anahtar, an)

func _yukle(yol: String, yerinde: bool) -> Animation:
	var paket = load(yol)
	if paket == null:
		return null
	var sahne: Node = paket.instantiate()
	var oynatici: AnimationPlayer = sahne.find_children("*", "AnimationPlayer", true, false)[0]
	var an: Animation = oynatici.get_animation(oynatici.get_animation_list()[0]).duplicate(true)
	sahne.free()
	if yerinde:
		# Kalçanın yatay hareketini sil: karakter yerinde oynar, hareketi kod verir.
		for t in an.get_track_count():
			if an.track_get_type(t) == Animation.TYPE_POSITION_3D and String(an.track_get_path(t)).ends_with("mixamorig_Hips"):
				var ilk: Vector3 = an.track_get_key_value(t, 0)
				for k in an.track_get_key_count(t):
					var v: Vector3 = an.track_get_key_value(t, k)
					an.track_set_key_value(t, k, Vector3(ilk.x, v.y, ilk.z))
	return an

func atak_anahtari(yon: int) -> String:
	return ["atak_tepe", "atak_sol", "atak_sag", "atak_durt"][yon]
