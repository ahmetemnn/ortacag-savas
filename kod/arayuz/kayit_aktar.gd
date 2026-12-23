class_name KayitAktar
extends RefCounted
## Kaydı dosyaya çıkarma ve dosyadan alma (0.98). Web'de indirme ve tarayıcının kendi dosya seçicisi kullanılır.

const EN_BUYUK := 12_000_000
const UZANTI := "ortacag"

static func dosya_adi(oz: Dictionary) -> String:
	var ad := ""
	for c in String(oz.get("ad", "kayit")).to_lower():
		ad += {"ç": "c", "ğ": "g", "ı": "i", "ö": "o", "ş": "s", "ü": "u"}.get(c, c if c >= "a" and c <= "z" or c >= "0" and c <= "9" else "-")
	return "ortacag-%s-gun%d.%s" % [ad.left(20).trim_prefix("-").trim_suffix("-"), int(oz.get("gun", 1)), UZANTI]

## Döner: oyuncuya gösterilecek sonuç
static func cikar(y: int) -> String:
	var v := Kampanya.kayit_baytlari(y)
	if v.is_empty():
		return "Bu yuvada aktarılacak sağlam kayıt yok."
	var ad := dosya_adi(Kampanya.yuva_ozeti(y))
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(v, ad, "application/octet-stream")
		return "İndirme başlatıldı: %s" % ad
	var yer := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join(ad)
	var f := FileAccess.open(yer, FileAccess.WRITE)
	if f == null:
		yer = "user://" + ad
		f = FileAccess.open(yer, FileAccess.WRITE)
	if f == null or not f.store_buffer(v):
		return "Dosya yazılamadı."
	f.close()
	return "Kaydedildi: %s" % ProjectSettings.globalize_path(yer)

## Dosya seçtirir; bitince bitti.call(hata ya da "") çağrılır. Vazgeçilirse çağrılmaz.
static func al(dugum: Node, y: int, bitti: Callable) -> void:
	if OS.has_feature("web"):
		_web_al(dugum, y, bitti)
		return
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		bitti.call("Bu cihazda dosya seçilemiyor.")
		return
	DisplayServer.file_dialog_show("", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, ["*." + UZANTI], func(secildi: bool, yollar: PackedStringArray, _s: int):
		if secildi and not yollar.is_empty():
			var f := FileAccess.open(yollar[0], FileAccess.READ)
			var h := "Dosya okunamadı." if f == null or f.get_length() > EN_BUYUK else Kampanya.kayit_al(y, f.get_buffer(f.get_length()))
			bitti.call.call_deferred(h))

## Safari dosya seçiciyi yalnız gerçek dokunuşla açar: düğme sayfanın kendisinde gösterilir.
static func _web_al(dugum: Node, y: int, bitti: Callable) -> void:
	var yazi := JSON.stringify([Ceviri.y("Kayıt dosyasını seç"), Ceviri.y("Vazgeç")])
	JavaScriptBridge.eval("(function(){var y=%s;window.__kayit='';var k=document.createElement('div');k.style.cssText='position:fixed;inset:0;z-index:9999;background:#1a120b;color:#ffdb8c;display:flex;flex-direction:column;gap:18px;align-items:center;justify-content:center;font:20px sans-serif';var t=document.createElement('div');t.textContent=y[0];var i=document.createElement('input');i.type='file';i.style.cssText='font-size:18px;color:#fff';i.onchange=function(){var f=i.files[0];if(!f)return;if(f.size>%d){window.__kayit='!';k.remove();return}var r=new FileReader();r.onload=function(){window.__kayit=String(r.result).split(',')[1]||'!';k.remove()};r.onerror=function(){window.__kayit='!';k.remove()};r.readAsDataURL(f)};var b=document.createElement('button');b.textContent=y[1];b.style.cssText='font-size:18px;padding:10px 24px';b.onclick=function(){window.__kayit='-';k.remove()};k.appendChild(t);k.appendChild(i);k.appendChild(b);document.body.appendChild(k)})()" % [yazi, EN_BUYUK], true)
	while is_instance_valid(dugum) and dugum.is_inside_tree():
		await dugum.get_tree().create_timer(0.3, true, false, true).timeout
		var v := str(JavaScriptBridge.eval("window.__kayit", true))
		if v == "-":
			return
		if v == "!":
			bitti.call("Dosya okunamadı.")
			return
		if v != "" and v != "<null>":
			JavaScriptBridge.eval("window.__kayit=''", true)
			bitti.call(Kampanya.kayit_al(y, Marshalls.base64_to_raw(v)))
			return
