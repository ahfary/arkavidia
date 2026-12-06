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
		"desc": "+35 Energi, CD Dash/Fokus -35%, waktu minigame +25%",
	},
	{
		"id": "roti_hangat",
		"name": "Roti & Susu Hangat",
		"price": 12000,
		"category": "consumable",
		"desc": "+45 Energi & -2 Stres dari Tas [I], atau hadiahkan ke Ibu Kos",
	},
	{
		"id": "energi_mint",
		"name": "Permen Mint Fokus",
		"price": 18000,
		"category": "consumable",
		"desc": "Buff Fokus Tajam: zona/waktu minigame +35% & 1 perisai salah gratis",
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
		"desc": "+1 HP di Gang Stage 2, atau pakai di Tas [I] agar biaya Energi kerja -50%",
	},
	{
		"id": "kopi_traktiran",
		"name": "Kopi Traktiran",
		"price": 30000,
		"category": "consumable",
		"desc": "Traktir Dimas & Rina di Jalan/Kantor (+2 Bond, Favor Dimas, +30% gaji kantor)",
	},
	{
		"id": "snack_kucing",
		"name": "Biskuit Ikan",
		"price": 10000,
		"category": "consumable",
		"desc": "Beri kucing taman (-2 Stres, +1 Bond Laura & bonus temuan koin Rp 20k)",
	},
	{
		"id": "payung_lipat",
		"name": "Payung & Baju Ganti",
		"price": 45000,
		"category": "story",
		"desc": "Jaga penampilan di hujan Stage 4 + bonus shift sore/malam +20%",
	},
	{
		"id": "hadiah_laura",
		"name": "Gantungan Kupu-Kupu",
		"price": 55000,
		"category": "story",
		"desc": "Hadiah spesial untuk Laura di kafe Kopi & Chill (+2 Bond & adegan spesial)",
	},
	{
		"id": "buku_sketsa",
		"name": "Set Spidol & Sketsa",
		"price": 25000,
		"category": "story",
		"desc": "Favor Rina di Taman (+2 Bond, +Rp 35k & -1 Stres kerja kantor)",
	},
	{
		"id": "lampu_belajar",
		"name": "Lampu Belajar",
		"price": 45000,
		"category": "upgrade",
		"desc": "Meja belajar kos: bayaran Freelance 2x, jurnal -2 Stres, waktu sortir +30%",
	},
	{
		"id": "jam_weker",
		"name": "Jam Weker Retro",
		"price": 40000,
		"category": "upgrade",
		"desc": "Max Energi 130, kecepatan gerak +15%, kontrol waktu & buff Bangun Segar",
	},
	{
		"id": "cermin_rapi",
		"name": "Cermin & Pomade",
		"price": 35000,
		"category": "upgrade",
		"desc": "Tip Kasir/Barista/Freelance +35%, buff Percaya Diri (+1 Bond & 1 perisai)",
	},
	{
		"id": "rak_buku_kopi",
		"name": "Sudut Kopi & Rak Buku",
		"price": 50000,
		"category": "upgrade",
		"desc": "Seduh kopi gratis 1x/hari di kos (+30 Energi & buff) + baca buku -3 Stres",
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
