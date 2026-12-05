# ShopCatalog: central item & upgrade catalog for the Arkavidia Beta Rupiah economy.
class_name ShopCatalog
extends RefCounted

const ITEMS: Array[Dictionary] = [
	{
		"id": "makan_malam",
		"name": "Paket Makan Malam",
		"price": 15000,
		"category": "mission",
		"desc": "Misi: Nasi bento hangat & teh botol untuk makan malam Raka (Lanjut Stage 2).",
	},
	{
		"id": "kopi_instan",
		"name": "Kopi Instan",
		"price": 15000,
		"category": "consumable",
		"desc": "Cooldown Dash & Fokus -35%, minigame lebih santai (-20%)",
	},
	{
		"id": "koin_pancing",
		"name": "Koin Pancingan",
		"price": 20000,
		"category": "consumable",
		"desc": "Tekan [C] di Gang Stage 2 untuk mengalihkan pandangan preman",
	},
	{
		"id": "perban_tangan",
		"name": "Perban & Sarung",
		"price": 30000,
		"category": "consumable",
		"desc": "Tambah +1 HP (total 2 HP) di pertarungan Gang Stage 2",
	},
	{
		"id": "kopi_traktiran",
		"name": "Kopi Traktiran",
		"price": 30000,
		"category": "consumable",
		"desc": "Traktir Dimas & Rina di kantor: kurangi beban tugas + naikkan Bond",
	},
	{
		"id": "payung_lipat",
		"name": "Payung & Baju Ganti",
		"price": 45000,
		"category": "story",
		"desc": "Pilihan jaga penampilan rapi di Stage 4 tanpa rewind",
	},
	{
		"id": "hadiah_laura",
		"name": "Gantungan Kupu-Kupu",
		"price": 55000,
		"category": "story",
		"desc": "Hadiah spesial untuk Laura di kafe Kopi & Chill (+2 Bond)",
	},
	{
		"id": "lampu_belajar",
		"name": "Lampu Belajar",
		"price": 45000,
		"category": "upgrade",
		"desc": "Hiasi meja kos + waktu kartu Sortir Berkas +20%",
	},
	{
		"id": "jam_weker",
		"name": "Jam Weker Retro",
		"price": 40000,
		"category": "upgrade",
		"desc": "Hiasi kamar kos + kecepatan gerak +10%",
	},
	{
		"id": "cermin_rapi",
		"name": "Cermin & Pomade",
		"price": 35000,
		"category": "upgrade",
		"desc": "Hiasi kamar kos + bonus tip Kasir & Barista +25%",
	},
]

static func get_item(item_id: String) -> Dictionary:
	for entry: Dictionary in ITEMS:
		if String(entry.get("id", "")) == item_id:
			return entry.duplicate(true)
	return {}

static func get_items_by_category(cat: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in ITEMS:
		if String(entry.get("category", "")) == cat:
			result.append(entry.duplicate(true))
	return result

static func get_persistent_item_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in ITEMS:
		var cat: String = String(entry.get("category", ""))
		if cat == "consumable" or cat == "story":
			ids.append(String(entry.get("id", "")))
	return ids
