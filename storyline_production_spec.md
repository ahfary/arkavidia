# GAME PRODUCTION SPEC --- TIME-REWIND STORY GAME

> **Tujuan dokumen:** Instruksi produksi untuk agentic AI yang membantu
> membuat game: alur cerita, scene, gameplay, misi, dialog, atmosfer,
> kamera, transisi, dan aturan implementasi.
>
> **Bahasa game:** Indonesia kasual.\
> **Genre/presentasi:** Story-driven pixel-art game dengan gameplay
> eksplorasi, misi, kejar-kejaran, pertarungan sederhana, dan mekanik
> rewind waktu.\
> **Istilah:** MC = karakter utama; Ibu Kos = pemilik kos; HRD = staf
> perekrutan; Copet = pencuri; Korban = pemilik dompet; Laura =
> perempuan yang diselamatkan MC.\
> **Catatan:** Teks `[ ... ]` adalah arahan produksi, bukan dialog. Teks
> misi/tutorial adalah UI.

------------------------------------------------------------------------

## 1. HIGH CONCEPT

MC mendapat kemampuan untuk kembali ke masa lalu setelah kehilangan
kesempatan kerja karena kesalahan kecil. Awalnya ia memakai kekuatan itu
untuk memperbaiki hidup dan memastikan semua hal berjalan sempurna.
Semakin jauh cerita berjalan, semakin banyak masalah yang ia coba
kendalikan. Ia mulai menganggap semua hal sebagai tanggung jawabnya,
sampai akhirnya kewalahan.

**Tema utama:** Tidak semua kesalahan harus diperbaiki. Tidak semua
masalah adalah tanggung jawab kita. Bahkan untuk hal yang memang menjadi
tanggung jawab kita, hasilnya tidak selalu bisa dikendalikan sepenuhnya.

**Arc emosi MC:**\
Percaya diri dan bersemangat → merasa hebat karena bisa memperbaiki masa
lalu → frustrasi saat masalah bertambah → obsesif dan kelelahan → sadar
batas tanggung jawab → menerima ketidaksempurnaan.

**Prinsip penulisan:** - Dialog pendek, terdengar seperti percakapan
sehari-hari. - Hindari dialog yang menjelaskan sesuatu yang sudah
terlihat. - Beri jeda untuk ekspresi, gerakan, dan reaksi. - Laura bukan
mesin pemberi nasihat. Ia orang biasa yang punya sudut pandang
berbeda. - Jangan membuat MC langsung sembuh atau bahagia setelah
memahami tema. Ia hanya berhenti merasa harus memperbaiki semuanya saat
itu juga.

## 2. KARAKTER

### MC

-   Karakter utama; nama dapat menggunakan nama pemain (`[Nama MC]`).
-   Awal cerita: mudah menyalahkan diri sendiri ketika sesuatu gagal.
-   Setelah mendapat rewind: merasa bisa mengontrol hasil dan
    memperbaiki semua kesalahan.
-   Perkembangan: belajar membedakan tanggung jawab pribadi, bantuan
    sukarela, dan hal-hal di luar kendalinya.
-   Visual: sprite dasar, idle, berjalan, berlari/sprint, interaksi,
    duduk, tidur, terkejut, frustrasi, lelah, malu/canggung, dan
    ekspresi lega tipis.

### Kupu-kupu Putih

-   Entitas misterius yang memberi MC kekuatan rewind.
-   Jangan terlalu banyak menjelaskan asal-usul atau aturan kekuatannya.
-   Muncul di Prolog dan boleh menjadi callback visual sangat singkat di
    ending.
-   Tidak perlu menjadi karakter yang terus memberi arahan.

### Ibu Kos

-   Tegas, praktis, sedikit cerewet.
-   Jangan dibuat seperti penjahat; ia hanya menagih uang kos.

### HRD

-   Sopan dan profesional. Penolakan disampaikan tenang, bukan kejam.

### Copet

-   Gerak cepat, oportunis, tidak perlu latar belakang panjang.

### Korban

-   Orang biasa yang dompetnya dicuri. Berterima kasih dan memberi
    imbalan secara sukarela.

### Laura

-   Perempuan yang diselamatkan MC dari sekelompok preman.
-   Punya sifat tenang dan cukup realistis, tetapi tetap manusia biasa.
-   Ia tidak menyesali kejadian buruk seolah kejadian itu bagus; ia
    hanya memilih belajar dan lebih berhati-hati tanpa terus menyalahkan
    diri.
-   Dialog natural, ringan, kadang bercanda. Jangan membuat setiap
    kemunculannya menjadi ceramah.

### Dimas

-   Rekan kerja MC.
-   Kehilangan dokumen penting di Stage 3.
-   Bukan karakter antagonis. Ia juga punya pekerjaan dan keterbatasan
    sendiri.

### Rekan kerja lain & Atasan

-   Rekan kerja: punya kebutuhan dan pekerjaan masing-masing. Jangan
    semuanya meminta bantuan dengan nada jahat.
-   Atasan: menilai hasil kerja, bukan memahami seluruh rewind yang
    dialami MC.

------------------------------------------------------------------------

## 3. ATURAN PRESENTASI DAN KAMERA

Gunakan bahasa kamera berikut secara konsisten: - **Wide /
establishing:** tunjukkan ruang dan posisi karakter. - **Medium:**
percakapan atau aktivitas utama. - **Close-up:** ekspresi, tangan, benda
penting, HP, dompet, dokumen, atau petunjuk. - **Zoom-in:** penekanan
emosi atau detail yang baru disadari MC. - **Zoom-out:** memperlihatkan
MC kecil di tengah ruang/masalah yang terasa lebih besar. - **Pan /
follow:** kamera mengikuti karakter ketika berjalan, berlari, atau
berpindah fokus. - **Highlight:** outline, glow, pulse, atau ikon
interaksi pada objek penting. Jangan menyorot semua objek sekaligus. -
**Focus pull versi pixel-art:** pindahkan fokus dengan framing,
perubahan brightness, atau overlay; jangan mengandalkan blur berat.

**Aturan kamera gameplay:** - Saat kontrol pemain aktif, kamera
mengikuti MC dengan dead-zone ringan. - Saat interaksi penting dimulai,
tahan kontrol bila diperlukan dan framing ulang ke karakter/objek. -
Jangan memotong terlalu cepat setelah dialog; sisakan sekitar 0,5--1,5
detik untuk reaksi. - Zoom harus halus dan singkat; hindari zoom
berlebihan yang membuat pixel-art tampak pecah. - Pastikan teks dialog
dan UI tidak menutupi wajah atau objek yang sedang di-highlight.

## 4. MEKANIK INTI DAN PROGRESI SKILL

### Rewind

-   Mekanik utama: MC kembali ke titik waktu sebelumnya dan dapat
    mengubah kejadian.
-   Perubahan masa lalu memengaruhi kondisi masa depan pada timeline
    cerita.
-   MC dapat mengulang kejadian lebih dari sekali.
-   Batas, biaya, atau konsekuensi mekanis rewind belum ditetapkan.
    Jangan mengarang penalti gameplay permanen tanpa keputusan desain.
-   Secara visual: tangan MC mulai bercahaya; cahaya meningkat; transisi
    putih; ambience dapat sedikit teredam sebelum berpindah waktu.

### Skill

1.  **Rewind:** kemampuan inti, didapat di Prolog.
2.  **Sprint:** Stage 1. Tekan `SHIFT` untuk berlari lebih cepat.
3.  **Dash / takedown:** Stage 2. Gerak pendek cepat untuk mendekati
    lawan dan melakukan serangan/takedown ketika timing tepat.
4.  **Focus / persepsi waktu:** kandidat Stage 3. Memperlambat persepsi
    atau memberi waktu membaca situasi. Implementasi final perlu
    disesuaikan dengan kebutuhan puzzle/kerja; jangan membuat MC
    benar-benar menghentikan waktu tanpa alasan.
5.  **Instinct / antisipasi:** kandidat Stage 4. Memberi petunjuk
    singkat tentang ancaman atau prioritas. Tidak boleh otomatis
    menyelesaikan semua masalah.

Skill adalah alat bantu kualitas hidup dan simbol MC menjadi lebih
cepat/efisien, bukan kekuatan super tanpa batas. Semakin banyak skill
yang dimiliki bukan berarti MC mampu mengendalikan semua hasil.

------------------------------------------------------------------------

# 5. STORYLINE DAN SCENE BREAKDOWN

# PROLOG --- KESEMPATAN KEDUA

## P1 --- Kos: Berangkat Interview

**Waktu/lokasi:** Pagi, kamar kos.\
**Jenis:** Gameplay tutorial ringan.\
**Tujuan cerita:** Perkenalkan rutinitas MC dan masalah kecil pertama.

**Atmosfer:** Pagi biasa, sedikit terburu-buru. Kamar sederhana dan agak
berantakan. Musik ringan dengan ritme santai, tetapi ada rasa dikejar
waktu.

**Blocking & kamera:** 1. Wide kamar: MC berada dekat meja/ranjang,
pintu terlihat di sisi ruangan. 2. Medium MC bersiap. Close-up HP ketika
mengecek jam. 3. MC mencoba membuka pintu; close-up gagang/pintu
terkunci. 4. Kamera kembali ke MC, tahan sebentar pada ekspresi sadar
bahwa kunci tertinggal. 5. Highlight kunci di lantai/meja sesuai layout
level.

**Dialog:** - MC (monolog): "Jam berapa sekarang?" - \[Jeda 1 detik\] -
MC: "Ah, masih aman." - MC: "Interview pertama setelah sekian lama.
Jangan sampai gagal cuma gara-gara telat." - MC: "Ah, kuncinya. Mana
tadi aku taruh?"

**Misi UI:** - Ambil kunci. - Keluar dari kos.

**Gameplay:** Pemain bergerak ke kunci, mengambilnya, lalu membuka
pintu. Setelah kunci diambil, highlight pintu.

## P2 --- Jalanan: Dokumen Tertinggal

**Waktu/lokasi:** Pagi, jalan menuju kantor.\
**Jenis:** Cutscene singkat.\
**Atmosfer:** Ritme jalan normal berubah menjadi panik kecil.

**Blocking & kamera:** 1. Side-view/medium tracking MC berjalan. 2.
Close-up HP, lalu kamera turun ke tas yang sedang diperiksa. 3. Close-up
isi tas atau ikon slot inventori kosong untuk dokumen. 4. Zoom-in ringan
ke wajah MC saat menyadari dokumen tertinggal. 5. Setelah dialog, tahan
satu beat sebelum transisi kembali ke gameplay/tujuan kos.

**Dialog:** - MC (monolog): "Masih ada waktu. Harusnya cukup." - MC:
"Dompet... ada. Kunci... ada. HP... ada." - MC: "...Dokumen?" - MC:
"Jangan bilang... Aduh, masa ketinggalan?!" - MC: "Duhh, balik lagi
dong!?" - MC (monolog): "Kalau balik sekarang, masih sempet. Semoga
aja."

**Misi UI:** - Kembali ke kos. - Ambil dokumen.

## P3 --- Kos: Mengambil Dokumen

**Waktu/lokasi:** Pagi, kamar kos.\
**Jenis:** Gameplay.

**Atmosfer:** Lebih cepat dan terburu-buru daripada P1. Musik/ambience
menambah tekanan.

**Kamera & highlight:** - Kamera follow ketika MC masuk. - Highlight
dokumen di meja. - Close-up tangan mengambil dokumen. - Close-up jam HP
setelah dokumen didapat. - Zoom-in singkat pada MC yang sadar waktunya
hampir habis.

**Dialog:** - MC: "Nah, ini dia!" - MC: "Oke, semoga sekarang nggak ada
yang ketinggalan lagi." - MC: "Astaga, waktunya!" - MC: "Harus buru-buru
berangkat kalo begini!"

**Misi UI:** - Ambil dokumen. - Keluar dari kos menuju kantor.

## P4 --- Kantor: Ditolak Kerja

**Waktu/lokasi:** Pagi, kantor/ruang resepsionis interview.\
**Jenis:** Cutscene.

**Atmosfer:** Ruangan formal, tenang, kontras dengan napas MC yang
terengah-engah. Musik mereda saat penolakan.

**Blocking & kamera:** 1. Establishing kantor; MC masuk dari sisi frame.
2. Medium dua-shot MC dan HRD. 3. Close-up HRD saat memeriksa jadwal. 4.
Close-up MC ketika mendengar jadwal sudah lewat. 5. Saat MC keluar,
kamera tetap di tempat; MC berjalan menjauh dan tampak kecil. 6.
Zoom-out pelan atau tahan wide kosong setelah MC keluar.

**Dialog:** - HRD: "Selamat pagi. Ada yang bisa dibantu?" - MC: "Pagi,
Pak. Saya mau interview untuk posisi yang kemarin dijadwalkan." - HRD:
"Oh, iya. Atas nama siapa?" - MC: "\[Nama MC\]." - HRD: "Sebentar,
ya." - \[Jeda 1 detik\] - HRD: "Maaf, tapi jadwal interview kamu
sebenarnya sudah lewat." - MC: "Ah, iya, Pak. Maaf banget. Tadi ada
sedikit kendala di jalan." - HRD: "Saya mengerti. Tapi kami sudah
menyelesaikan proses interview untuk posisi ini." - MC: "Kalau begitu...
apa masih ada kesempatan untuk interview susulan?" - HRD: "Maaf, untuk
sekarang belum bisa." - MC: "Oh... begitu." - \[Jeda 1 detik\] - MC:
"Baik, Pak. Terima kasih atas waktunya." - HRD: "Sama-sama. Semoga lain
kali lebih beruntung." - MC (monolog setelah keluar): "Yah... gagal.
Padahal udah sejauh ini. Kenapa juga tadi harus ketinggalan
dokumennya..."

## P5 --- Taman: Mendapatkan Kekuatan

**Waktu/lokasi:** Siang, taman.\
**Jenis:** Cutscene.

**Atmosfer:** Hening, reflektif, sedikit magis. Suara taman tetap ada,
tetapi musik menjadi lembut dan misterius.

**Blocking & kamera:** 1. Establishing taman; MC duduk sendiri di
bangku, dokumen interview di tangan. 2. Medium samping MC. Close-up
dokumen. 3. Zoom-in perlahan saat MC berkata ingin mengulang waktu. 4.
Kupu-kupu putih masuk dari luar frame; kamera pan/follow kupu-kupu
sampai hinggap dekat MC. 5. Close-up MC menoleh; tahan reaksi bingung.
6. Close-up kupu-kupu saat berbicara. Jangan beri animasi mulut yang
terlalu literal; gunakan glow/gerakan sayap. 7. Saat kekuatan diberikan,
kamera mengitari MC sedikit atau gunakan efek cahaya mengelilingi frame.
8. Kupu-kupu terbang menjauh; kamera mengikutinya sebentar, lalu kembali
ke tangan MC.

**Dialog:** - MC: "Huft... Kesempatan sebagus itu malah hilang gara-gara
hal sepele." - MC: "Kalau aja tadi aku nggak lupa dokumen..." - MC:
"Kalau bisa ngulang waktu, mungkin semuanya bakal beda." - \[Kupu-kupu
putih hinggap.\] - MC: "Apa in? Kok kupu-kupunya aneh?" - Kupu-kupu:
"Kamu yakin?" - MC: "?!?!?! Kupu-kupunya ngomong??" - Kupu-kupu: "Kalau
bisa kembali ke masa lalu, kamu yakin semuanya akan jadi lebih baik?" -
MC: "Aku pasti kecapekan." - Kupu-kupu: "Aku tanya lagi. Kalau kamu
punya kesempatan untuk mengulang semuanya, apa kamu yakin masalahmu akan
selesai?" - MC: "Iya. Kalau tadi aku nggak telat, aku pasti udah dapet
kerja." - Kupu-kupu: "Begitu, ya." - Kupu-kupu: "Kalau begitu, sekarang
kamu punya kesempatan untuk membuktikannya." - MC: "Maksudnya?" -
Kupu-kupu: "Kamu sekarang bisa kembali ke masa lalu." - MC: "...Hah?" -
Kupu-kupu: "Gunakan kesempatan itu dengan baik." - MC: "Hei! Tunggu
dulu!" - MC: "Apaan barusan? Kayanya aku kecapean.."

## P6 --- Kos: Bersih-Bersih

**Waktu/lokasi:** Sore, kamar kos.\
**Jenis:** Gameplay.

**Atmosfer:** Lelah setelah hari buruk. Suasana domestik, tenang, tidak
perlu musik dramatis.

**Kamera & highlight:** - Wide kamar memperlihatkan kekacauan. - Kamera
follow MC masuk, berhenti saat ia memandang kamar. - Highlight beberapa
objek berantakan sebagai target interaksi. - Setelah semua selesai,
zoom-out memperlihatkan kamar lebih rapi.

**Dialog:** - MC: "Fiuh... akhirnya sampai." - MC: "Ternyata kamarku
berantakan juga ya." - MC: "Bersih-bersih dulu deh."

**Misi UI:** Bereskan kamar.

## P7 --- Kos: Tidur

**Waktu/lokasi:** Malam, kamar kos.\
**Jenis:** Cutscene.

**Atmosfer:** Sunyi dan mengantuk. Lampu kamar redup.

**Kamera & blocking:** 1. Medium MC berbaring. 2. Kamera perlahan tilt
ke langit-langit. 3. Close-up tangan saat MC mengangkatnya. 4. Glow
muncul kecil, lalu semakin terang. 5. Layar memutih penuh untuk
transisi.

**Dialog:** - MC: "Ahh... capek juga." - MC (monolog): "Soal kupu-kupu
tadi... Apa bener aku bisa kembali ke masa lalu?" - MC: "Kalau
dipikir-pikir, aneh banget. Tapi... kalau emang bener..." - MC: "Eh? Apa
ini?!"

## P8 --- Kos: Bangun di Masa Lalu

**Waktu/lokasi:** Pagi, kamar kos pada hari interview.\
**Jenis:** Gameplay.

**Atmosfer:** Awalnya bingung, lalu mendadak penuh harapan dan
terburu-buru.

**Kamera & highlight:** 1. Close-up mata/MC terbangun; cut ke wide kamar
yang kembali berantakan. 2. Pan ke dokumen dan kunci yang belum diambil.
3. Close-up HP menunjukkan tanggal/hari interview. 4. Zoom-in pada wajah
MC saat sadar ia benar-benar kembali. 5. Highlight kunci dan dokumen
secara berurutan.

**Dialog:** - MC: "Hmm... Loh? Sebentar." - MC: "Ini...
Jangan-jangan..." - MC: "Serius?! Ini hari interview itu! Jadi... aku
beneran balik ke masa lalu?" - MC: "Oke, nggak ada waktu buat mikir!
Kali ini, nggak boleh ada yang ketinggalan! Semoga belum terlambat!"

**Misi UI:** - Ambil kunci dan dokumen. - Berangkat ke kantor.

## P9 --- Kantor: Diterima Kerja

**Waktu/lokasi:** Pagi, ruang interview; transisi ke kantor masa depan.\
**Jenis:** Cutscene.

**Atmosfer:** Lega, hangat, optimistis. Jangan terlalu meriah; ini
kemenangan kecil yang terasa besar bagi MC.

**Kamera & blocking:** 1. Medium two-shot MC dan HRD; MC duduk tepat
waktu. 2. Close-up MC menjawab pertanyaan (jawaban interview dapat
dipersingkat/fade). 3. Close-up HRD saat memberi kabar diterima. 4.
Close-up MC yang terkejut dan lega. 5. White flash atau match cut dari
posisi duduk interview ke posisi MC bekerja di kantor pada masa depan.
6. Kamera pull-back memperlihatkan MC di meja kerja.

**Dialog:** - HRD: "Oke, kayanya semua sudah siap. Pertama-tama, bisa
perkenalkan diri kamu?" - MC: "Baik. Nama saya \[Nama MC\]. Saya
tertarik melamar posisi ini karena..." - \[Interview berlangsung;
gunakan montage singkat.\] - HRD: "Baik, terima kasih atas jawabannya.
Sejauh ini kami cukup puas dengan hasil interview kamu." - HRD:
"Berdasarkan hasilnya, kamu lolos dan bisa langsung mulai bekerja." -
MC: "Serius, Pak?" - HRD: "Tentu saja." - MC: "Terima kasih banyak,
Pak!" - MC (di masa depan): "...Berhasil?" - MC: "Jadi, yang dikatakan
kupu-kupu itu benar?" - MC: "Kalau begini, aku bisa punya kehidupan yang
sempurna!"

**Akhir Prolog:** Fade out.

------------------------------------------------------------------------

# STAGE 1 --- COPET

**Fungsi stage:** Mengajarkan bahwa perubahan masa lalu dapat berdampak
pada orang lain. MC awalnya hanya ingin menyelamatkan uangnya, tetapi
akhirnya memilih membantu korban.

## S1 --- Taman: Kecopetan

**Waktu:** Dua minggu setelah mulai bekerja.\
**Jenis:** Cutscene pembuka.

**Atmosfer:** Siang/sore santai. MC baru menerima gaji setelah training.
Ada rasa lega dan bangga kecil.

**Kamera:** 1. Establishing taman. 2. Medium MC di bangku melihat
HP/gaji masuk. 3. Pria mencurigakan melintas di belakang MC. 4. Kamera
memberi fokus singkat ke pria tersebut, tetapi jangan terlalu mencolok.
5. Close-up MC menoleh, lalu kembali melihat HP.

**Dialog:** - MC: "Ahh... akhirnya gajian juga." - MC: "Setelah dua
minggu training, akhirnya ada hasilnya juga." - MC: "Walaupun belum
seberapa, setidaknya cukup buat bayar kos dan makan." - MC: "Hm?
Kayaknya tadi ada yang lewat." - MC: "Ah, mungkin cuma perasaanku."

## S2 --- Kos: Uang Hilang

**Waktu:** Sore menuju malam.\
**Jenis:** Cutscene.

**Atmosfer:** Awalnya biasa, berubah canggung dan menekan ketika uang
tidak ditemukan. Malam terasa sepi dan lapar.

**Kamera:** 1. Medium MC di kamar; ketukan pintu dari luar. 2. Cut ke
Ibu Kos di ambang pintu. 3. Close-up dompet saat MC memeriksa uang. 4.
Tahan close-up dompet kosong; ambience turun sesaat. 5. Medium dua-shot
ketika Ibu Kos menagih. 6. Setelah Ibu Kos pergi, kamera tetap di kamar
bersama MC. 7. Malam: close-up perut/tangan MC, lalu tilt ke wajah yang
menatap langit-langit. 8. Flashback singkat pria di taman; gunakan
desaturasi/overlay tipis.

**Dialog:** - Ibu Kos: "Permisi! Ada orang di dalam?" - MC: "Oh, iya,
Bu! Sebentar!" - Ibu Kos: "Ini udah akhir bulan, mana uang kos bulan
ini?" - MC: "Oh, iya, Bu. Sebentar, saya ambil uangnya dulu." - MC:
"...Eh?" - Ibu Kos: "Kenapa?" - MC: "Uang saya... kayaknya nggak ada,
Bu." - Ibu Kos: "Lho? Kok bisa?" - MC: "Saya juga kurang tahu. Tadi
kayaknya masih ada." - Ibu Kos: "Aduh, gimana sih? Pokoknya Ibu nggak
mau tahu, ya." - MC: "Iya, Bu. Maaf. Boleh saya bayar besok? Saya coba
cari tahu dulu uangnya ke mana." - Ibu Kos: "Yasudah. Tapi, awas aja
kalo besok belum ada, ya!" - MC: "Iya, Bu. Terima kasih." - Ibu Kos
(pergi): "Bikin repot aja." - MC: "Haduh..." - \[Malam\] - MC: "Baru
sadar, dari tadi belum makan." - MC: "Uangnya hilang semua. Padahal baru
aja gajian." - MC: "Jangan-jangan..." - MC: "Orang yang tadi lewat di
taman... Perasaan ada yang aneh waktu dia lewat." - MC: "Kalau aku
kembali ke masa lalu... harusnya aku bisa cari tahu apa yang sebenarnya
terjadi." - MC: "Oke, ayo tangkap orang itu."

**Misi:** Tidak ada misi aktif; cutscene mengarah ke rewind.

## S3 --- Taman: Mengawasi Copet (Percobaan Pertama)

**Waktu:** Masa lalu, hari pencurian.\
**Jenis:** Gameplay + cutscene.

**Atmosfer:** Tegang ringan, seperti mengintai. Pemain tahu siapa
targetnya, tetapi belum tahu apa yang akan dilakukan.

**Kamera & gameplay:** 1. MC duduk memegang koran; framing medium dengan
koran di foreground. 2. Copet masuk dari belakang/tepi frame. 3. Saat
copet mendekati korban, kamera pan mengikuti gerak tangan copet. 4.
Close-up tangan mengambil dompet. 5. MC bereaksi; kamera snap ke MC,
lalu kembali ke copet yang kabur. 6. Kamera follow saat pengejaran.
Copet bergerak lebih cepat dari MC. 7. Setelah gagal, kamera berhenti;
MC tertinggal di frame.

**Dialog:** - MC: "Oke... sekarang aku kembali ke hari itu." - MC:
"Kalau nggak salah, orang itu lewat dari belakang." - MC: "Seharusnya
sebentar lagi muncul." - MC: "Nah! Itu dia! Jangan sampai ketahuan." -
MC: "Dia... beneran nyopet?! Hei! Kamu!" - MC: "WOI! BERHENTI!" - MC:
"Balik sini!" - MC: "Hah... hah... Ah, sial! Cepet banget!" - MC:
"Yah... gagal."

**Misi:** Awasi pria mencurigakan; kejar copet.\
**Hasil:** MC gagal menangkap copet, tetapi timeline masa depan akan
menunjukkan uang MC tidak hilang.

## S4 --- Kos: Uang Selamat, Korban Tidak

**Waktu:** Masa depan.\
**Jenis:** Cutscene.

**Atmosfer:** Lega yang cepat berubah menjadi rasa bersalah.

**Kamera:** 1. Close-up dompet MC; uang masih ada. 2. Zoom-in wajah
lega. 3. Kamera sedikit pull-back saat MC teringat korban. 4. Close-up
tangan MC; cahaya rewind mulai muncul.

**Dialog:** - MC: "Hah...! Uangnya masih ada!" - MC: "Syukurlah.
Setidaknya kali ini nggak kecopetan." - MC: "Tapi... orang yang tadi
dicopet gimana?" - MC: "Kalau aku cuma diam, berarti orang lain yang
bakal kehilangan uangnya." - MC: "Huft... Kayaknya aku harus coba sekali
lagi."

## S5 --- Taman: Menangkap Copet (Percobaan Kedua)

**Waktu:** Masa lalu.\
**Jenis:** Gameplay.

**Atmosfer:** Lebih aktif dan penuh tekad. Pemain sudah tahu pola copet;
tantangan kali ini adalah kecepatan.

**Kamera & gameplay:** 1. Mulai dari posisi pengintaian yang sama. 2.
Kamera follow copet ketika ia mengambil dompet. 3. Pemain mengejar.
Copet berada sedikit di depan. 4. Ketika pemain belum cukup cepat,
munculkan tutorial Sprint. 5. Setelah Sprint aktif, kamera follow lebih
responsif; beri sedikit efek speed-line pixel-art. 6. Saat MC mendekat,
tampilkan prompt/interaksi untuk menangkap. 7. Setelah tertangkap,
kamera settle ke medium shot MC, copet, dan korban. 8. Close-up dompet
ketika dikembalikan; close-up uang imbalan ketika diberikan.

**Tutorial UI:** **Skill baru: Sprint**\
Tekan `SHIFT` untuk berlari lebih cepat. Gunakan skill ini untuk
mengejar target atau mencapai tempat tertentu dengan lebih cepat.

**Dialog:** - MC: "Oke, kali ini aku harus lebih siap." - MC: "Begitu
dia mulai beraksi, langsung kejar!" - MC: "Itu dia! Hei! Berhenti!" -
MC: "Cepet banget!" - MC: "Ah, nggak bisa begini! Aku harus lari!" - MC:
"WOI! BERHENTI KAMU!" - MC: "Dikit lagi...!" - Copet: "WOI! LEPASIN!" -
MC: "Nggak akan! Mau kabur ke mana lagi?!" - Copet: "Apaan sih?! Lepasin
gue!" - MC: "Udah, diem aja!" - Korban: "Hei! Itu orang yang tadi
ngambil dompet saya!" - MC: "Ini dompetnya, Pak?" - Korban: "Iya! Ini
punya saya! Wah, makasih banyak, ya! Kalau nggak ada kamu, mungkin uang
saya udah hilang." - MC: "Ah, nggak apa-apa, Pak. Kebetulan saya lihat
tadi." - Korban: "Tetap aja. Ini, buat kamu. Anggap aja ucapan terima
kasih." - MC: "Lho, nggak usah, Pak. Saya cuma bantu." - Korban: "Ambil
aja. Saya ikhlas, kok." - MC: "Kalau begitu... terima kasih banyak,
Pak." - Korban: "Sama-sama! Hati-hati, ya!" - MC: "Yah, namanya rezeki."

**Misi UI:** - Kejar copet. - Tangkap copet. - Kembalikan dompet kepada
korban.

## S6 --- Kos: Kembali ke Masa Depan

**Waktu:** Masa depan.\
**Jenis:** Cutscene pendek.

**Atmosfer:** Hangat, lega, ada humor kecil karena MC baru sadar ia
lapar.

**Kamera:** 1. Close-up dompet: uang MC masih utuh. 2. Close-up uang
hadiah. 3. Kamera medium MC tersenyum tipis. 4. Perut berbunyi; cut
singkat ke MC yang baru ingat belum makan. 5. Highlight HP/aplikasi
minimarket atau pintu keluar.

**Dialog:** - MC: "Uangnya masih utuh!" - MC: "Ditambah uang ini...
Sepertinya hari ini nggak terlalu buruk." - \[Perut berbunyi.\] - MC:
"Oh iya, aku harus buru-buru cari makan." - MC: "Kayaknya minimarket
dekat sini masih buka. Ke sana bentar deh buat beli makan."

**Transisi:** Fade out menuju Stage 2.

------------------------------------------------------------------------

# STAGE 2 --- LAURA

**Fungsi stage:** MC menggunakan rewind untuk mencegah kejadian yang
lebih serius. Ia mulai merasa kekuatannya dapat menyelesaikan masalah
orang lain. Laura diperkenalkan sebagai karakter yang kelak menjadi
penyeimbang perspektif MC.

## S2-1 --- Minimarket: Teriakan

**Waktu/lokasi:** Malam, minimarket dekat kos.\
**Jenis:** Gameplay pendek menuju cutscene.

**Atmosfer:** Malam biasa, lampu minimarket terang, jalan sekitar lebih
sepi. Suara teriakan memotong suasana normal.

**Kamera:** 1. Establishing minimarket dari luar; MC keluar/mendekati
pintu. 2. Medium MC dengan kantong belanja. 3. Suara perempuan berteriak
dari luar frame. 4. MC berhenti; kamera snap/pan ke arah gang. 5.
Highlight arah gang, bukan langsung memperlihatkan Laura.

**Dialog:** - MC: "Akhirnya... bisa makan juga." - \[Terdengar
teriakan.\] - MC: "Hm? Suara apa itu?" - \[Teriakan lagi.\] - MC:
"Kayaknya dari gang sana..."

**Misi:** Periksa sumber suara.

## S2-2 --- Gang: Gagal Menolong Laura

**Waktu/lokasi:** Malam, gang sempit.\
**Jenis:** Cutscene + gameplay pertarungan yang memang harus gagal.

**Atmosfer:** Kontras gelap, sempit, berbahaya. Musik tegang. Pastikan
pemain paham MC belum siap menghadapi banyak lawan.

**Kamera & blocking:** 1. Kamera follow MC memasuki gang; framing
sedikit sempit. 2. Reveal Laura terpojok di ujung gang, beberapa preman
menghalangi jalan. 3. Close-up Laura yang takut/waspada; jangan
membuatnya pasif berlebihan. 4. MC masuk frame dan mencoba menghalangi
preman. 5. Gameplay singkat: pemain mencoba melawan, tetapi lawan
terlalu banyak/serangan terlalu kuat. 6. Saat MC kalah, kamera
jatuh/rendah sejajar lantai; gunakan vignette ringan. 7. Close-up salah
satu preman mengancam; jangan tampilkan kekerasan grafis. 8.
Fade/transition ke kos setelah MC dilepaskan atau berhasil kabur.

**Dialog:** - Laura: "Tolong! Ada orang nggak?!" - MC: "Hei! Lepasin
dia!" - Preman: "Hah? Siapa lagi lo?" - MC: "Kalian rame-rame begini
nggak malu?" - Preman: "Banyak bacot." - \[Pertarungan; MC kalah.\] -
Preman: "Udah, cukup. Lain kali jangan ikut campur." - MC: "Akh..." -
\[Preman pergi. Laura masih ketakutan.\] - MC: "Kamu nggak apa-apa?" -
\[Laura mengangguk/masih sulit bicara.\]

**Misi:** Hadapi para preman.\
**Hasil:** MC kalah; kejadian menjadi pemicu rewind.

## S2-3 --- Kos: Persiapan Kedua

**Waktu/lokasi:** Malam, kamar kos.\
**Jenis:** Cutscene + persiapan gameplay.

**Atmosfer:** Marah pada diri sendiri, tetapi mulai berpikir taktis.
Bukan montase superhero.

**Kamera:** 1. Medium MC masuk kamar dalam keadaan berantakan/terluka
ringan. 2. Close-up tangan yang mulai bercahaya. 3. MC melihat paper bag
dan tongkat baseball/bat (properti improvisasi). 4. Highlight kedua
benda tersebut. 5. Close-up wajah MC; ekspresi tekad. 6. Cahaya rewind
menutup frame.

**Dialog:** - MC: "Sial..." - MC: "Tadi aku bahkan nggak bisa
ngapa-ngapain." - MC: "Kalau aku balik lagi, kali ini aku harus siap." -
MC: "Paper bag ini... lumayan buat nutup muka." - MC: "Dan ini... semoga
cukup." - MC: "Oke. Kali ini aku nggak boleh kalah."

**Misi UI:** - Ambil paper bag. - Ambil tongkat baseball. - Gunakan
rewind.

## S2-4 --- Gang: Menyelamatkan Laura

**Waktu/lokasi:** Masa lalu, gang yang sama.\
**Jenis:** Gameplay pertarungan utama.

**Atmosfer:** Tegang, cepat, lebih percaya diri. Tetap terasa berbahaya
karena jumlah lawan banyak.

**Kamera & gameplay:** 1. MC masuk gang dengan paper bag; kamera follow
dari belakang/samping. 2. Reveal lima preman dan satu boss/ketua. 3.
Close-up boss memberi aba-aba. 4. Pertarungan berlangsung dalam arena
yang terbaca jelas; jangan menutupi telegraph serangan dengan efek. 5.
Musuh memberi tanda serangan sebelum menyerang (pose charge/flash/ikon).
6. Pemain menghindar dengan dash dan menyerang saat terbuka. 7. Boss
memiliki 3 HP; tampilkan indikator sederhana. 8. Setelah kemenangan,
kamera kembali ke medium; MC menurunkan bat dan menoleh ke Laura. 9.
Close-up Laura yang masih syok, lalu mulai tenang.

**Skill baru: Dash / Takedown** - Tombol: tentukan saat implementasi. -
Dash adalah gerak cepat jarak pendek untuk menghindari serangan atau
mendekati target. - Serangan yang tepat setelah dash dapat menjatuhkan
musuh dengan cepat. - Serangan musuh yang sudah charge dapat mengalahkan
MC dalam satu hit; telegraph harus jelas dan adil. - Boss memiliki 3
HP. - Jangan buat skill ini menjadi instant-win tanpa timing.

**Dialog setelah menang:** - MC: "Kamu nggak apa-apa?" - Laura: "Iya...
kayaknya." - MC: "Syukurlah." - Laura: "Makasih. Kalau kamu nggak
datang..." - MC: "Nggak apa-apa. Yang penting kamu aman." - \[Jeda.\] -
MC: "Kalau aja kamu bisa balik ke masa lalu, mungkin kejadian ini bisa
dihindari." - Laura: "Mungkin." - MC: "Kamu nggak kepikiran begitu?" -
Laura: "Sempat. Tapi sekarang aku jadi lebih hati-hati." - Laura: "Bukan
berarti aku harus terus nyalahin diri sendiri, kan?" - MC: "...Iya
juga." - Laura: "Lagian, sekarang udah lewat. Yang penting aku baik-baik
aja."

**Misi UI:** - Kalahkan lima preman. - Kalahkan ketua kelompok. -
Pastikan Laura aman.

## S2-5 --- Masa Depan: Pulang dan Tidur

**Waktu/lokasi:** Malam, kamar kos masa depan.\
**Jenis:** Cutscene pendek.

**Atmosfer:** Lega dan lelah. Keberhasilan terasa nyata, tetapi belum
menjadi titik perubahan besar bagi MC.

**Kamera:** - Close-up tangan MC setelah kembali. - Medium MC
duduk/melepas barang. - Kamera tilt ke ranjang saat MC berbaring. - Fade
out.

**Dialog:** - MC: "Akhirnya..." - MC: "Untung kali ini berhasil." - MC:
"Besok... kerja lagi." - \[MC tertidur.\]

------------------------------------------------------------------------

# STAGE 3 --- KANTOR: SEMUA HARUS BERES

**Fungsi stage:** Memperlihatkan bahwa memaksakan kesempurnaan dan
menanggung masalah semua orang melalui pengulangan waktu justru
menghancurkan fokus diri. MC belajar batas kemampuannya setelah gagal
mengejar bonus, mengalami kelelahan emosional, lalu membuka kemampuan
**Hyper-Focus \[Q\]** demi menyelesaikan batas wajar pekerjaannya. Karena
hanya MC yang bisa memutar waktu, karakter lain (Dimas, Rina, Atasan)
tidak pernah tahu mengenai percobaan sebelumnya.

## S3-1 --- Pagi: Hari Kerja

**Waktu/lokasi:** Pagi, kos lalu kantor.\
**Jenis:** Gameplay transisi.

**Atmosfer:** Hari kerja yang normal. Kontras dengan kekacauan dan tekanan
yang akan berkembang.

**Kamera:** - Wide kamar; MC berpakaian formal. - Close-up kancing/kerah
atau tas kerja. - Follow MC keluar kos. - Establishing kantor yang
ramai.

**Misi:** - Bersiap ke kantor. - Pergi ke kantor.

## S3-2 --- Loop 1: Tugas Sendiri & Potong Gaji

**Waktu/lokasi:** Pagi ke sore, ruang kerja kantor (menggunakan satu
latar kantor yang sama---`bg_office_workspace_morning.png`---di seluruh
gameplay dan cutscene dengan gradasi pencahayaan `CanvasModulate`).\
**Jenis:** Gameplay minigame + cutscene.

**Atmosfer:** Awalnya tertib dan fokus. MC tiba di kantor dan langsung
mengerjakan tugasnya sendiri di meja hingga semua rekan juga selesai.

**Gameplay Minigame Kerja:** Saat berinteraksi dengan meja kerja (`[E]`),
muncul bar timing klasik dengan zona hijau---pemain harus menekan
`Space` atau `E` tepat saat kursor melewati area hijau untuk memajukan
progres pekerjaan.

**Blocking & kamera:** 1. Establishing ruang kantor; Dimas dan Rina bekerja
di meja masing-masing. 2. MC mengerjakan tugas di mejanya (minigame
timing bar). 3. Setelah semua selesai, Atasan masuk dan menegur seluruh
tim karena Dimas lupa membawa dokumen penting (map biru). 4. Atasan
memotong gaji semua anggota tim.

**Dialog:** - MC: "Oke, baru sampai kantor. Kerjain tugas sendiri dulu
biar nggak keteteran." - Atasan: "Rapat sudah selesai dan dokumen
pentingnya tidak ada! Dimas, kamu lupa bawa map birunya?!" - Dimas:
"Maaf, Pak... tadi di meja saya nggak ketemu---" - Atasan: "Saya tidak
mau dengar alasan. Karena kelalaian tim kalian, gaji kalian semua saya
potong bulan ini." - MC: "Dipotong?! Aku nggak bisa biarin gaji kita
dipotong!" - MC: "Kalau aku ulang waktunya sekarang, aku harus cari
dokumen itu dan bantu Dimas!"

**Misi UI:** - Kerjakan tugas di Meja Raka.

**Aksi:** MC langsung menggunakan kekuatannya untuk rewind ke pagi hari.

## S3-3 --- Loop 2: Bantu Dimas, Tugas Sendiri Terbengkalai

**Waktu:** Masa lalu, hari kerja yang sama.\
**Jenis:** Gameplay + cutscene.

**Atmosfer:** MC bergerak cepat mencari map biru sambil membantu Dimas,
tetapi karena fokusnya terserap penuh ke masalah Dimas, tugasnya sendiri
tidak sempat tersentuh.

**Blocking & kamera:** 1. MC memeriksa titik arsip dan sudut dispenser,
menemukan map biru, menyerahkannya ke Dimas, dan membantu menyelesaikan
bagian tugas Dimas (minigame timing bar). 2. Pencahayaan berubah ke
sore; Atasan masuk dan memarahi MC karena Dimas sudah selesai sedangkan
pekerjaan MC sendiri kosong (Atasan tidak tahu soal loop sebelumnya).
3. MC menolak menyerah dan langsung rewind lagi untuk mengejar tugasnya
sendiri sekaligus membantu Dimas.

**Dialog:** - Dimas: "Wah, map biruku ketemu! Makasih banyak udah nyariin
dan bantu beresin tugas ini, Raka." - Atasan: "Raka! Laporan Dimas sudah
lengkap, tapi kenapa pekerjaan kamu sendiri masih kosong melompong?!"
- MC: "Maaf, Pak... saya---" - MC: "Nggak cukup cuma bantu Dimas. Aku
harus ulang lagi dan beresin tugasku sekaligus tugasnya Dimas!"

**Misi UI:** - Cari map biru di ruang kerja. - Antar map biru ke meja Dimas. - Bantu tugas Dimas.

**Aksi:** MC rewind lagi untuk mencoba menyelesaikan tugasnya dan tugas
Dimas sekaligus.

## S3-4 --- Loop 3--5: Mengejar Bonus, Rina, Frustrasi & Final Dengan Slow-Mo

**Waktu:** Masa lalu -- Masa depan, hari kerja yang sama.\
**Jenis:** Gameplay berulang dengan minigame timing bar & batas waktu.

**Rangkaian percobaan:**

1. **Loop 3 --- Tugas Tak Sempurna & Tanpa Bonus:**
   - **Gameplay:** MC mengerjakan tugasnya di meja sendiri sekaligus
     mencari/mengantar map biru dan membantu Dimas sebelum waktu habis.
   - **Cutscene Atasan & Rina:** Atasan menilai hasilnya kurang rapi tetapi
     masih bisa diterima---hanya saja **tidak ada bonus** untuk tim. Setelah
     Atasan pergi, MC menginginkan bonus tersebut. **Rina** mengaku
     pekerjaannya juga belum beres semua karena waktunya tidak cukup.
   - **Dialog (tanpa karakter lain tahu loop sebelumnya):** - Atasan:
     "Kerjaan kalian memang selesai semua, tapi hasilnya kurang rapi."
     - Atasan: "Yah... sudahlah, masih bisa diterima. Tapi jelas tidak
     ada bonus untuk tim kalian." - MC: "Tidak ada bonus...?" - Rina:
     "Maaf, Raka... kayaknya gara-gara kerjaanku juga belum beres semua,
     waktunya nggak cukup." - MC: "Kalau begitu aku ulang lagi! Cari
     dokumennya, bantu Dimas, bantu Rina, dan selesaikan tugasku sendiri
     supaya semua dapat bonus!"
2. **Loop 4 (Dua Percobaan) --- Terlalu Memaksa, Unlock \[Q\], Terjatuh & Frustrasi:**
   - **Percobaan 4A (Normal --- Waktu Habis, Unlock Hyper-Focus \[Q\]):**
     MC berusaha menangani semua sekaligus (map biru, Dimas, Rina, dan
     minigame di mejanya) di tengah notifikasi chat, namun **timer normal
     terlalu singkat** untuk mengejar empat target sekaligus. Waktu habis
     dan MC membangkitkan kemampuan **Hyper-Focus \[Q\]** untuk
     memperlambat persepsi waktu & bar minigame.
   - **Percobaan 4B (Dengan \[Q\] Hyper-Focus --- Terjatuh Saat Mengambil Map & Menuntaskan Semua):**
     Dengan \[Q\], MC sempat mengerjakan semuanya: saat mengambil map
     biru dengan terburu-buru **MC tersandung jatuh** *(inline stumble)*
     lalu tetap bangkit mengantarkannya ke Dimas (tanpa sadar berkas
     tertukar), mengacaukan tugas Rina, dan menuntaskan minigame di
     mejanya sendiri. **Baru setelah semua selesai**, Dimas dan Rina
     bereaksi atas kekacauan itu.
   - **Konsekuensi Masa Depan:** Saat melihat kekacauan itu di masa
     depan, emosi MC memuncak---pencahayaan meredup berat diiringi
     **screen shake yang perlahan makin keras** menggambarkan frustrasinya,
     lalu mendadak berhenti total saat MC tersadar kembali ke kenyataan.
   - **Dialog:** - Dimas: "Raka, ini bukan map untuk meeting! Kenapa
     malah berkas arsip lama?!" - Rina: "Raka, aduh... revisi yang kamu
     tempel barusan malah bikin format punyaku berantakan!" - MC:
     *(Kamera bergetar makin keras)* "Kenapa makin aku ulang... malah
     makin hancur semuanya?!" - *(Getar berhenti mendadak; MC tersadar.)*
     - MC: "...Berhenti. Cukup. Aku nggak bisa memaksa semuanya sempurna
     sekaligus. Cukup antar map biru ke Dimas dan kerjakan tugasku
     sendiri."
3. **Loop 5 (Tersadar & Disederhanakan) --- Antar Dokumen, Tugas Sendiri, & Cukup:**
   - **Gameplay Tenang:** Dengan pikiran yang sudah kembali tenang tanpa
     kepanikan mengejar bonus, tugas MC disederhanakan menjadi hanya
     **antar map biru ke Dimas** dan **kerjakan tugasnya sendiri**
     (tanpa timer memaksa atau campur tangan ke Rina).
   - **Penutup Kantor:** Atasan masuk dan menyebut dokumen lengkap serta
     pekerjaan selesai sehingga gaji aman; hanya saja hasilnya kurang rapi
     jadi tidak ada bonus. Bagi MC sekarang, itu sudah cukup.
   - **Dialog:** - Atasan: "Dokumennya lengkap dan pekerjaan kalian
     selesai, jadi gaji aman. Hanya saja hasilnya kurang rapi, jadi tidak
     ada bonus bulan ini." - MC: "Baik, Pak. Terima kasih." - MC:
     *(Batin)* "Nggak dapat bonus... nggak sempurna. Tapi... itu sudah
     cukup."

**Desain penting:** Karakter selain MC berbicara seolah semuanya baru
terjadi sekali di hari itu. Gunakan latar kantor yang sama
(`bg_office_workspace_morning.png`) di seluruh gameplay dan cutscene agar
visual tidak berubah-ubah.

## S3-5 --- Kos: Cukup, Tapi Lelah

**Waktu:** Malam, kamar kos.\
**Jenis:** Interlude cutscene.

**Atmosfer:** Hening dan melelahkan, tetapi lebih tenang dibanding panik
sebelumnya. Kamar kembali berantakan karena MC kehabisan tenaga setelah
mengulang waktu berkali-kali.

**Kamera:** 1. MC masuk kamar; kamera mengikuti pelan. 2. MC mencoba
menyalakan kekuatannya sejenak secara refleks, namun cahaya melemah dan
padam. 3. Kamera perlahan meredup di ruangan yang berantakan.

**Dialog minimal:** - MC: "Nggak sempurna... dan tetap nggak dapat
bonus." - MC: "Tapi setidaknya gaji aman, dan aku masih sempat pulang." -
\[Jeda.\] - MC: "Besok... jangan paksain semuanya sendiri lagi."

------------------------------------------------------------------------

# INTERLUDE LAURA --- JANJI BERTEMU

**Penempatan:** Setelah kegagalan Stage 3, sebelum *Biggest Storm*.\
**Fungsi:** Memberi MC ruang bernapas dan memperkuat hubungan dengan
Laura. Ini bukan solusi instan atas masalah kerja.

## L1 --- Taman: Percakapan

**Waktu:** Sore.\
**Jenis:** Cutscene.

**Atmosfer:** Lebih hangat dan pelan dibanding kantor. Suara daun,
angin, dan taman. Musik sederhana, tidak sentimental berlebihan.

**Kamera & blocking:** 1. Establishing taman; MC duduk sendiri. 2. Laura
masuk dari sisi frame dan menyapa. 3. Medium two-shot; beri ruang kosong
di antara mereka sebelum duduk. 4. Setelah percakapan mulai nyaman,
framing lebih dekat. 5. Hindari close-up dramatis setiap kali ada
kalimat bermakna.

**Dialog:** - Laura: "Eh, kamu." - MC: "Oh. Hai." - Laura: "Lagi
istirahat?" - MC: "Kurang lebih." - Laura: "Mukamu kayak orang habis
dikejar deadline." - MC: "Emang lagi banyak kerjaan." - Laura:
"Berat?" - MC: "Lumayan. Ada kerjaan sendiri, terus ada yang minta
bantuan. Gue coba bantu semua, tapi ujung-ujungnya malah berantakan." -
Laura: "Terus sekarang?" - MC: "Sekarang gue malah kepikiran terus." -
Laura: "Kamu nggak harus selalu menyelesaikan semuanya, tahu." - MC:
"Kalau nggak dibantu, nanti kerjaan mereka gimana?" - Laura: "Ya... itu
bisa dibicarain. Bukan berarti semuanya harus kamu tanggung sendiri." -
\[Jeda, Laura melihat sekitar.\] - Laura: "Besok sore kamu ada waktu?" -
MC: "Kayaknya ada. Kenapa?" - Laura: "Ketemu lagi, yuk. Di sini aja." -
MC: "Boleh." - Laura: "Oke. Jangan telat." - MC: "Iya, iya."

**Transisi:** Fade out ke hari berikutnya / *Biggest Storm*.

## L2 --- Persiapan Bertemu: Hal-Hal Kecil

**Penempatan:** Dapat menjadi montage pendek sebelum pertemuan
berikutnya, atau dipakai sebagai bagian dari transisi ke ending. Jika
digunakan, jangan mengulang terlalu panjang.

**Aksi yang sempat membuat MC ingin rewind:** - Lupa barang yang ingin
dibawa. - Lupa memakai jam tangan. - Kemeja belum disetrika. - Lupa
parfum. - Kaos kaki tidak sepasang. - Sepatu yang dipakai tidak cocok. -
Terlambat karena terlalu lama bersiap.

**Nada:** Awalnya komedi ringan, lalu terasa melelahkan karena MC terus
memperbesar masalah kecil.

**Dialog opsional:** - MC: "Aduh, jam tangan." - MC: "Kemejanya kusut
lagi?" - MC: "Serius, kaos kakinya beda?" - \[MC hendak mengangkat
tangan untuk rewind.\] - Laura (jika adegan ini dimainkan langsung):
"Hei. Kamu kenapa?" - MC: "Gue lupa ini, lupa itu. Penampilan gue
berantakan." - Laura: "Terus?" - MC: "Ya..." - Laura: "Aku juga hampir
lupa bawa dompet tadi. Nggak ada yang meninggal, kan?" - MC: "..." -
Laura: "Aku ngajak ketemu bukan buat ngecek baju kamu." - \[MC duduk
dengan kemeja kusut dan kaos kaki berbeda.\]

**Catatan kontinuitas:** Interlude ini dapat disederhanakan bila ending
final sudah memakai gagasan MC datang ke taman dengan penampilan
berantakan. Hindari memainkan beat yang sama dua kali secara penuh.

------------------------------------------------------------------------

# STAGE 4 --- BIGGEST STORM

**Fungsi stage:** Membuat pemain mengalami overload tugas. Daftar misi
tumbuh sampai terasa absurd. MC akhirnya membedakan tugas yang memang
tanggung jawabnya dari permintaan yang bukan kewajibannya.

## BS-1 --- Kantor: Hari yang Mulai Sibuk

**Waktu:** Pagi, kantor.\
**Jenis:** Gameplay.

**Atmosfer:** Kantor lebih ramai dari Stage 3. Musik kerja berulang
dengan tempo sedikit lebih cepat. Awalnya masih terkendali.

**Kamera:** 1. Establishing kantor dengan banyak karakter di meja
masing-masing. 2. Follow MC menuju mejanya. 3. UI task list muncul di
sisi layar, awalnya hanya beberapa item. 4. Setiap permintaan baru
masuk, beri pop/ping kecil pada task list.

**Misi awal:** - Selesaikan laporan milik MC. - Kirim berkas ke bagian
administrasi. - Periksa email pekerjaan.

## BS-2 --- Permintaan Mulai Menumpuk

**Jenis:** Gameplay multi-objective.

**Pola tugas berantai (contoh):** - Dimas meminta bantuan mencari
dokumen. - Setelah ditemukan, diminta mencetaknya. - Printer kehabisan
tinta. - MC diminta mengambil tinta. - Setelah dicetak, dokumen harus
diantar. - Penerima sedang tidak ada di tempat. - Rekan lain meminta
charger. - Komputer rekan lain bermasalah. - Ada permintaan membelikan
makan siang. - Atasan meminta kopi.

**Catatan:** Ini contoh eskalasi. Jangan semua permintaan muncul
sekaligus. Tambahkan bertahap agar pemain sempat memahami pola dan
kemudian merasa kewalahan.

**Atmosfer:** Mulai komedik karena permintaan absurd, lalu berubah
melelahkan. Komedi berasal dari tumpukan tugas, bukan dari karakter yang
dibuat bodoh.

**Kamera & UI:** - Setiap permintaan baru: kamera singkat ke karakter
yang meminta, lalu task list bertambah. - Saat task list terlalu
panjang, panel dapat memenuhi sebagian layar tetapi tetap menyisakan
ruang gameplay. - Gunakan bunyi notifikasi yang semakin rapat. - Kamera
follow MC ketika berlari antar meja; jangan terlalu banyak cutscene. -
Highlight hanya target interaksi terdekat atau tugas yang sedang
dipilih. - Gunakan ikon kategori berbeda untuk tugas pribadi, bantuan
sukarela, dan permintaan yang tidak jelas pemiliknya. Jangan langsung
memberi label "tidak penting" sebelum MC menyadarinya.

**Contoh dialog natural:** - Dimas: "Eh, bisa bantu cari map ini
sebentar?" - MC: "Iya, bentar." - Rekan A: "Kalau udah ketemu, bisa
tolong print juga?" - MC: "Oke." - Rekan A: "Eh, printernya kehabisan
tinta." - MC: "...Oke, gue ambil dulu." - Rekan B: "Sekalian, charger
gue lihat nggak?" - MC: "Belum." - Rekan B: "Kalau ketemu kabarin,
ya." - Atasan: "\[Nama MC\], nanti tolong bawain kopi ke ruangan
saya." - MC: "Iya, Pak." - MC (monolog): "Sebentar... kerjaan gue
sendiri belum disentuh."

## BS-3 --- Rewind Berulang: Daftar yang Tidak Habis

**Jenis:** Gameplay dengan 3--4 percobaan rewind.

**Tujuan pengalaman pemain:** Pemain merasa, "Ini kerjaan siapa aja yang
harus gue kerjain?" tetapi tetap memahami bahwa MC memilih mengambil
semua beban itu.

**Percobaan:** 1. **Percobaan pertama:** MC mencoba mengikuti urutan
permintaan. Satu tugas selesai, dua tugas baru muncul. 2. **Percobaan
kedua:** MC memakai Sprint untuk berpindah cepat. Ia tetap terlambat
karena jumlah permintaan lebih besar dari waktu yang tersedia. 3.
**Percobaan ketiga:** MC memakai Focus/Instinct (jika skill ini sudah
diimplementasikan) untuk menentukan prioritas. Ia masih mencoba
mengambil terlalu banyak tugas. 4. **Percobaan keempat (opsional):**
Task list sudah sangat panjang. MC berhenti bergerak dan memandang
daftar itu.

**Kamera & audio:** - Tiap rewind: ulangi framing awal kantor dengan
variasi kecil pada posisi karakter. - Perlihatkan MC semakin lelah: bahu
turun, idle animation lebih lambat, ekspresi berubah. - Audio notifikasi
bertumpuk lalu mendadak berhenti ketika MC pause. - Kamera perlahan
zoom-out sehingga MC terlihat kecil di tengah kantor dan daftar tugas. -
Close-up task list; scroll/daftar terus bertambah. - Tahan hening 1--2
detik sebelum MC bicara.

**Dialog saat berhenti:** - MC: "...Sebentar." - MC: "Kenapa gue harus
ngerjain semuanya?" - \[MC melihat task list.\] - MC: "Ini kerjaan
gue..." - \[Sorot tugas inti milik MC.\] - MC: "Yang ini memang harus
gue selesaikan." - \[Sorot permintaan orang lain.\] - MC: "Tapi yang
ini... bukan tanggung jawab gue." - \[Jeda.\] - MC: "Gue bisa bantu
kalau sempat. Tapi bukan berarti semuanya harus gue kerjain."

**Momen Laura:** Ingatan singkat tentang percakapan di taman. - Laura
(memori): "Kamu nggak harus selalu menyelesaikan semuanya, tahu." -
Laura (memori): "Bukan berarti semuanya harus kamu tanggung sendiri." -
Jangan tampilkan flashback panjang. Cukup medium/close-up Laura
tersenyum atau potongan visual bangku taman.

## BS-4 --- Memilah Misi

**Jenis:** Gameplay UI + penyelesaian tugas.

**Desain UI:** - Task list menampilkan semua permintaan yang
terkumpul. - MC mencoret/menandai permintaan yang bukan kewajibannya. -
Sisakan tugas yang memang menjadi tanggung jawab MC. - Beberapa tugas
dapat tetap ditolong jika pemain punya waktu, tetapi tidak wajib. -
Jangan memberi kesan MC menjadi egois atau sengaja menelantarkan orang.
Ia hanya menetapkan batas yang wajar.

**Misi final:** - Selesaikan laporan milik MC. - Kirim berkas yang
memang menjadi tugas MC. - Beri kabar kepada rekan kerja jika ia tidak
bisa membantu permintaan tambahan (opsional interaksi/dialog). - Tugas
lain yang bukan tanggung jawab MC tidak wajib diselesaikan.

**Atmosfer:** Beban suara menurun. Musik kembali sederhana. Ruang kantor
masih sibuk, tetapi MC tidak lagi bereaksi pada setiap permintaan.

**Kamera:** - Close-up task list saat tugas tidak wajib dicoret. -
Kamera kembali ke medium MC; animasi napas/shoulder relax. - Saat MC
mengerjakan tugas inti, framing stabil dan lebih tenang. - Tampilkan
rekan kerja tetap melakukan pekerjaan mereka sendiri di background.

**Dialog opsional:** - Rekan kerja: "Eh, bisa bantu---" - MC: "Maaf, gue
lagi harus nyelesaiin laporan ini dulu. Coba tanya yang lain, ya." -
Rekan kerja: "Oh, oke. Santai." - MC (monolog): "Ternyata... mereka juga
bisa ngurus bagian mereka sendiri."

## BS-5 --- Kegagalan yang Tidak Bisa Dikendalikan (Beat transisi, opsional)

**Fungsi:** Memperkuat tema kedua: bahkan tugas yang memang tanggung
jawab MC tidak selalu dapat diselesaikan sempurna karena ada faktor di
luar kendali.

**Catatan status:** Beat ini adalah usulan naratif, bukan detail yang
sudah dikunci. Gunakan hanya jika cocok dengan durasi dan struktur
stage.

**Contoh situasi:** MC menyelesaikan laporan dengan benar, tetapi data
sumber dari bagian lain terlambat/salah. MC sudah melakukan bagian
tugasnya dengan baik, namun hasil akhir tetap tertunda.

**Kamera & atmosfer:** - Close-up laporan yang sudah rapi. - Cut ke
pesan/email bahwa data sumber belum valid. - Kamera tahan pada MC;
jangan langsung memberi prompt rewind. - Tangan MC mulai bercahaya, lalu
berhenti. - Zoom-out ringan untuk menunjukkan kantor tetap berjalan.

**Dialog contoh:** - Atasan: "Laporannya belum bisa dipakai. Datanya
belum cocok." - MC: "Saya sudah cek ulang bagian saya, Pak." - Atasan:
"Saya tahu. Tapi datanya tetap harus diperbaiki." - \[MC melihat
tangannya.\] - MC (monolog): "Kalau aku ulang lagi... belum tentu
hasilnya beda." - \[MC menurunkan tangan.\]

**Jangan:** Membuat kegagalan terasa seperti hukuman acak. Penyebab
eksternal harus terlihat dan masuk akal. Jangan memaksa beat ini bila
ending Laura sudah cukup menyampaikan penerimaan.

------------------------------------------------------------------------

# ENDING --- DATANG APA ADANYA

**Fungsi ending:** Callback ke Prolog. Di awal, MC rewind agar bisa
datang interview tepat waktu dan terlihat siap. Di akhir, MC datang
menemui Laura dalam keadaan berantakan dan memilih tidak mengulang
waktu.

**Waktu/lokasi:** Sore menjelang senja, taman.\
**Jenis:** Cutscene penutup.\
**Atmosfer:** Hangat, lelah, lega tipis. Bukan kemenangan besar atau
kebahagiaan instan. Masalah kerja belum lenyap, tetapi MC tidak lagi
merasa harus memperbaiki setiap detail sebelum menjalani hidup.

## E1 --- Pesan dari Laura

**Blocking & kamera:** 1. MC masih di kantor atau baru keluar dari
kantor, tampak lelah. 2. HP bergetar; close-up notifikasi pesan Laura.
3. Isi pesan singkat: "Kamu jadi ke taman sore ini?" atau "Aku udah di
taman. Kamu jadi datang?" 4. Close-up MC membaca pesan. 5. MC langsung
mengambil barang dan berangkat; jangan membuatnya menyusun rencana
sempurna.

**Dialog/pesan:** - Laura (pesan): "Kamu jadi ke taman sore ini?" - MC:
"Oh... iya."

## E2 --- Perjalanan ke Taman

**Atmosfer:** Musik mulai hangat, tetapi masih ada sisa lelah dari hari
kerja.

**Kamera:** 1. Side-scrolling follow MC berjalan menuju taman. 2.
Close-up pakaian kusut, rambut berantakan, atau detail kaos kaki berbeda
jika aset/angle memungkinkan. 3. MC berhenti sebentar dan menyadari
penampilannya. 4. Close-up tangan; cahaya rewind mulai muncul. 5. Tahan
1 detik. 6. MC menurunkan tangan. Tidak ada rewind. 7. Kamera kembali ke
framing perjalanan dan MC lanjut berjalan.

**Dialog:** - MC: "...Aduh." - MC: "Gue masih berantakan begini." -
\[Tangan mulai bercahaya.\] - \[MC melihat tangannya.\] - MC: "..." -
\[Ia menurunkan tangan.\] - MC: "Ya udahlah."

**Catatan penting:** Jangan munculkan pilihan UI rewind. Keputusan ini
milik MC, bukan tes kepada pemain.

## E3 --- Taman: Bertemu Laura

**Blocking & kamera:** 1. Establishing taman menjelang senja. 2. Laura
duduk di bangku; kamera medium dari belakang/samping. 3. MC masuk frame.
Laura menoleh. 4. Medium two-shot saat mereka saling menyapa. 5.
Close-up Laura melihat penampilan MC, lalu tersenyum. 6. Kembali ke
two-shot; biarkan candaan terasa ringan.

**Dialog:** - Laura: "Wah. Kayak abis kena badai." - MC: \[tertawa
kecil\] "Iya. Emang abis kena badai." - \[Jeda singkat.\] - MC: "Tapi
yaudahlah." - Laura: "Duduk, sini." - MC: "Iya."

**Aksi:** MC duduk. Mereka mulai berbincang. Isi percakapan setelah ini
tidak perlu ditampilkan sebagai dialog yang dapat dibaca pemain; biarkan
gesture, ekspresi, dan ambience menyampaikan kedekatan mereka.

## E4 --- Final Shot

**Kamera:** 1. Medium two-shot dari belakang, MC dan Laura duduk di
bangku. 2. Kamera perlahan pull-back, memperlihatkan pohon dan taman. 3.
Kamera tilt/pan naik melewati cabang pohon ke langit senja. 4. Musik
mengembang pelan. 5. Kupu-kupu putih boleh melintas kecil di kejauhan
sebagai callback Prolog. Jangan berhenti untuk menjelaskan atau
membuatnya berbicara. 6. Judul game muncul di atas langit. 7. Fade to
black / end.

**Makna visual:** MC tidak kehilangan kekuatannya secara eksplisit; ia
hanya memilih tidak menggunakannya untuk memperbaiki penampilan kecil.
Ia menerima bahwa hari ini berantakan, dan tetap datang.

------------------------------------------------------------------------

## 6. KONSISTENSI CERITA DAN IMPLEMENTASI

### Timeline karakter

-   **Prolog:** MC memakai rewind untuk memperbaiki kesalahan pribadi
    dan mendapat pekerjaan.
-   **Stage 1:** MC sadar perubahan masa lalu berdampak pada orang lain;
    ia memilih menyelamatkan korban copet.
-   **Stage 2:** MC menyelamatkan Laura. Laura menunjukkan bahwa
    pengalaman buruk dapat membuat seseorang lebih berhati-hati tanpa
    harus terus menyalahkan diri.
-   **Stage 3:** MC mulai mencoba menyelesaikan masalah semua orang dan
    kehilangan kendali atas pekerjaannya sendiri.
-   **Interlude Laura:** MC mendapat sudut pandang bahwa tidak semua hal
    harus ia tanggung.
-   **Biggest Storm:** Pemain mengalami overload dan MC memilah tanggung
    jawab.
-   **Ending:** MC memilih datang apa adanya dan tidak rewind untuk
    memperbaiki detail penampilan.

### Callback wajib

-   Kunci dan dokumen di Prolog ↔ benda-benda kecil/penampilan di
    ending.
-   Prolog: MC takut gagal karena terlambat dan tidak siap.
-   Ending: MC datang dengan penampilan tidak sempurna dan tidak
    menganggapnya alasan untuk mengulang waktu.
-   Kupu-kupu putih: pembuka kekuatan dan callback visual opsional di
    ending.
-   Perkataan Laura tentang tidak menyalahkan diri dan tidak menanggung
    semuanya menjadi memori yang membantu MC.

### Hal yang tidak boleh dilakukan

-   Jangan membuat Laura selalu benar atau selalu punya jawaban.
-   Jangan membuat MC berubah total dalam satu dialog.
-   Jangan membuat semua rekan kerja jahat atau sengaja mengeksploitasi
    MC.
-   Jangan membuat tugas tambahan di Biggest Storm semuanya absurd sejak
    awal; eskalasi harus bertahap.
-   Jangan memberi pemain pilihan rewind di ending.
-   Jangan mengembalikan ending anak jatuh di taman; ending yang dipakai
    adalah MC bertemu Laura.
-   Jangan menambahkan penjelasan asal-usul kupu-kupu atau aturan time
    travel yang belum ditentukan.

### Placeholder yang perlu ditentukan saat produksi

-   Nama MC, posisi pekerjaan, nama kantor, nominal uang.
-   Nama/penampilan rekan kerja selain Dimas.
-   Tombol skill Dash dan Focus/Instinct.
-   Detail sistem rewind: titik simpan, batas pengulangan, konsekuensi,
    dan aturan timeline.
-   Apakah interlude persiapan bertemu Laura dimainkan sebagai gameplay
    atau montage.
-   Apakah beat kegagalan eksternal BS-5 dipakai.
-   Durasi tiap stage dan jumlah tugas final Biggest Storm.
