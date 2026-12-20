extends Node
## Bir savaşın gecikmiş ölüm efekti sonraki savaşa taşınmamalı.
func _ready() -> void:
	Ayarlar.kalite = 1
	var eski := Node3D.new()
	var yeni := Node3D.new()
	add_child(eski)
	add_child(yeni)
	Efekt.kok = eski
	var g := CharacterBody3D.new()
	eski.add_child(g)
	var s := Savasci.new()
	g.add_child(s)
	s.darbe_al(null, 10000.0)
	remove_child(eski)
	Efekt.kok = yeni
	await get_tree().create_timer(1.5).timeout
	var tasan := yeni.get_child_count()
	eski.free()
	var hedef := CharacterBody3D.new()
	yeni.add_child(hedef)
	var h := Savasci.new()
	hedef.add_child(h)
	h.darbe_al(null, 10000.0)
	await get_tree().create_timer(1.5).timeout
	var normal := yeni.get_child_count() - 1 - tasan
	print("ÖLÜM GEÇİŞİ taşan=%d normal=%d" % [tasan, normal])
	Efekt.kok = null
	yeni.free()
	get_tree().quit(0 if tasan == 0 and normal == 1 else 1)
