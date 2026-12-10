# PRD — Peta Kota Bali & Mode Denah

> Sumber kebenaran untuk **peta, level design, landmark, Mode Denah, event budaya**. Mekanik umum: `docs/GDD-Mekanik.md` · Visual: `docs/GDD-Visual.md` · Audio: `docs/GDD-Audio.md`.

## Ringkasan

Juragan Kos Tycoon pindah ke peta kota Bali bernama **Kota Dewata**: 5 kawasan (Denpasar, Kuta, Canggu, Ubud, Jimbaran) dengan 10 plot kos, dihiasi landmark khas Bali. Pemain juga bisa membuka **Mode Denah**, kamera top-down 3D yang "membuka atap" kos sehingga semua kamar, penghuni, dan masalah terlihat sekaligus.

Alasannya: setting Bali memberi identitas visual yang kuat dan beda dari tycoon Roblox generik. Mode Denah menyelesaikan masalah utama kos 3D bertingkat: pemain sulit melihat kamar mana yang kosong, nunggak, atau penghuninya bete tanpa jalan ke tiap kamar.

Aturan ekonomi, penghuni, event, dan level tetap mengikuti GDD Mekanik, kecuali yang diubah di sini.

## Tujuan & metrik keberhasilan

| Tujuan | Metrik | Target (30 hari setelah rilis) |
| --- | --- | --- |
| Pemain betah menjelajah peta | Rata-rata landmark dikunjungi per pemain baru | ≥ 4 dari 10 di sesi pertama |
| Mode Denah jadi cara utama mengelola kos | % sesi yang membuka Mode Denah | ≥ 60% |
| Manajemen lebih cepat | Waktu dari notifikasi "nunggak" sampai tagih | ≤ 15 detik (median) |
| Retensi | D1 / D7 | ≥ 25% / ≥ 8% |
| Performa di HP murah | FPS median di perangkat low-end | ≥ 30 FPS, memori klien < 1.000 MB |
| Pilihan kawasan terasa seimbang | Sebaran pemain baru per kawasan | Tidak ada kawasan < 10% atau > 35% |

## Ruang lingkup

**Masuk rilis ini**

- Peta Kota Dewata: 5 kawasan, 10 plot, jalan utama, pantai selatan dan barat.
- 10 landmark khas Bali + dekorasi jalanan (candi bentar, penjor, bale banjar, warung).
- Mode Denah (top-down 3D per plot) dan Mode Kota (top-down seluruh peta).
- Modifier kawasan: campuran penghuni, harga sewa, harga lahan, bonus usaha.
- Kedatangan pertama lewat bandara sebagai onboarding.
- 3 event budaya/musim: Nyepi, Galungan, musim turis.
- Kendaraan skuter pribadi dan halte bus untuk teleport antar-kawasan.

**Tidak masuk rilis ini**

- Kota lain (Jogja, Jakarta) dan pindah kawasan setelah memilih.
- Interior landmark yang bisa dimasuki (kecuali pasar dan bandara).
- Aset besar (hotel tepi danau, marina) — lokasinya disiapkan, bangunannya menyusul.
- Kendaraan yang bisa dibeli/kustom dan balapan.

## Persona & user stories

| Persona | Siapa | Yang dicari |
| --- | --- | --- |
| Si Juragan | Pemain HP, 13–18 th, main 20 menit sepulang sekolah | Progres cepat, kos makin tinggi, pamer ke teman |
| Si Penjelajah | Suka jalan-jalan dan foto di Roblox | Spot cantik, landmark, rahasia di peta |
| Si Optimizer | Pemain PC, suka angka | Info lengkap kamar sekilas, efisiensi tagih & upgrade |

1. Sebagai Si Juragan, saya ingin melihat seluruh kos dari atas supaya tahu kamar mana yang kosong tanpa jalan ke tiap lantai.
2. Sebagai Si Optimizer, saya ingin mengganti overlay (status, mood, sewa) di Mode Denah supaya bisa memutuskan upgrade paling menguntungkan.
3. Sebagai Si Optimizer, saya ingin menekan kamar di Mode Denah lalu langsung menagih atau upgrade tanpa menutup kamera.
4. Sebagai pemain baru, saya ingin memilih kawasan Bali dengan penjelasan singkat untung-ruginya.
5. Sebagai Si Penjelajah, saya ingin landmark yang bisa didatangi, difoto, dan memberi hadiah kecil.
6. Sebagai Si Juragan, saya ingin melihat kos pemain lain dari Mode Kota supaya bisa membandingkan dan berkunjung.

## Fitur: Mode Denah (top-down 3D)

Kamera di atas plot pemain yang menyembunyikan atap dan lantai di atas lantai pilihan, sehingga kamar terlihat seperti rumah boneka. Semua aksi kamar bisa dilakukan dari mode ini.

**Masuk & keluar**

- Tombol "Denah" di HUD (PC: tombol M). Hanya bisa dibuka di dalam atau dekat plot sendiri (radius 80 stud), atau dari plot orang lain dalam mode lihat saja.
- Transisi 0,6 detik dari kamera karakter ke atas plot. Karakter berhenti di tempat dan tidak bisa bergerak selama mode aktif.

**Kamera**

| Parameter | Nilai awal |
| --- | --- |
| Sudut pandang (pitch) | 55°–90°, default 65° (90° = denah murni) |
| Putar (yaw) | Bebas 360°, snap 45° kalau tombol "Luruskan" ditekan |
| Zoom | 40–220 stud dari pusat plot |
| Geser | Dibatasi ke batas plot + 16 stud |
| Kontrol HP | Seret 1 jari = geser, cubit = zoom, seret 2 jari = putar |
| Kontrol PC | Klik kanan seret = putar, scroll = zoom, WASD = geser |

**Pemilih lantai.** Slider vertikal di kanan layar (Atap, L8 … L1). Memilih lantai N menyembunyikan atap dan semua lantai di atas N; lantai di bawah N tetap terlihat redup (transparansi 0,6).

**Overlay** (satu aktif pada satu waktu, warna di lantai kamar):

| Overlay | Warna | Isi |
| --- | --- | --- |
| Status | Abu = kosong, hijau = lancar, kuning = telat 1–7 hari, merah = nunggak > 7 hari | Default |
| Mood | Gradasi merah → hijau | Mood penghuni |
| Sewa | Gradasi biru | Harga pasar kamar dibanding rata-rata kawasan |
| Kebersihan | Gradasi cokelat → putih | Per lantai |

Warna selalu disertai ikon supaya pemain buta warna tetap bisa membaca.

**Interaksi.** Tekan kamar → kartu kamar (penghuni, mood, hutang, fasilitas) dengan tombol Tagih, Upgrade, Chat, Usir. Tekan kamar kosong → daftar calon yang cocok budget-nya. Penghuni tampil sebagai NPC kecil di kamarnya dengan gelembung ikon (💤, 😠, 💰).

**Mode Kota.** Zoom keluar melewati 220 stud memindah kamera ke pandangan seluruh Kota Dewata (tinggi 900 stud). Tampil: batas kawasan dengan modifier-nya, kos tiap pemain dengan nama dan level, ikon landmark. Tekan kos pemain lain → "Kunjungi" (teleport ke depan plot).

## Level design: denah peta kota

Kota Dewata 2.048 × 2.048 stud. Denpasar di tengah sebagai pusat dan halte utama; empat kawasan lain melingkar di jalan cincin, dengan pesisir di barat dan selatan. Danau di utara berkabut dan terkunci sampai Lv35 sebagai janji konten berikutnya. Patung Garuda Bukit di selatan dan Monumen di tengah terlihat dari jauh sebagai penunjuk arah.

```
                         UTARA
   ┌────────────────────────────────────────────────┐
   │        ~~ Danau berkabut ~~  [Pura Tepi Danau]  │  (terkunci s/d Lv35)
   │                                                │
   │                 ┌──────────────┐               │
   │                 │    UBUD      │ Sawah Subak   │
   │                 │  P1  P2      │ Hutan Wanara  │
   │                 │ Puri Agung   │               │
   │                 └──────┬───────┘               │
 B │  ┌──────────┐          │                       │
 A │  │ CANGGU   │    ┌─────┴──────┐                │
 R │  │ P1  P2   │════│  DENPASAR  │══ jalan cincin │
 A │  │Pura      │    │  P1  P2    │                │
 T │  │Karang    │    │ Monumen    │                │
   │  │Senja     │    │ Pasar      │                │
 ~ │  └────┬─────┘    └─────┬──────┘                │
 L │       │                │ (jalan pintas)        │
 A │  ┌────┴─────┐          │                       │
 U │  │  KUTA    │     [BANDARA DEWATA]             │
 T │  │ P1  P2   │          │                       │
   │  │Pantai    │    ┌─────┴──────┐                │
   │  │Kuta      │    │ JIMBARAN   │                │
   │  └──────────┘    │  P1  P2    │                │
   │                  │ Patung     │                │
   │                  │ Garuda     │                │
   │                  │ Bukit      │                │
   │                  └────────────┘                │
   │  ~~~~~~~~~~~~~~~~ LAUT SELATAN ~~~~~~~~~~~~~~~~ │
   └────────────────────────────────────────────────┘
   ═══ jalan cincin menghubungkan 5 kawasan
   P1/P2 = plot pemain (total 10)
```

## Level design: kawasan & plot

Satu server maksimal 8 pemain, jadi selalu ada plot kosong. Kawasan dipilih sekali saat pertama main dan menentukan siapa yang datang ngekos dan usaha apa yang laris.

**Modifier kawasan** (dikalikan ke rumus GDD; seimbang: sewa tinggi = lahan mahal atau pemasukan musiman)

| Kawasan | Posisi di peta | Penghuni dominan | Sewa | Harga lahan | Usaha laris (+25%) | Risiko khas |
| --- | --- | --- | --- | --- | --- | --- |
| Denpasar | Tengah | Mahasiswa, pekerja kantor, PNS | ×1,00 | ×1,00 | Warmindo, fotokopi, parkir | Banjir musim hujan, macet |
| Kuta | Pesisir barat daya | Pekerja hotel & bar, surfer | ×1,15 | ×1,30 | Laundry, rental motor, minimarket | Penghuni pesta berisik |
| Canggu | Pesisir barat | Digital nomad, pekerja kafe | ×1,30 | ×1,50 | Coworking, kopi kekinian | Okupansi turun 30% di luar musim turis |
| Ubud | Utara tengah | Seniman, instruktur yoga, wisatawan lama | ×1,10 | ×1,20 | Galeri, homestay, warung lokal | Jalan ditutup saat upacara, monyet usil |
| Jimbaran | Tenggara (bukit) | Mahasiswa kampus, pekerja resort | ×0,95 | ×0,80 | Fotokopi, warung seafood, angkringan | Angin laut merusak atap (perawatan +10%) |

**Spesifikasi plot** (sama di semua kawasan supaya bangunan modular bisa dipakai ulang)

| Elemen | Ukuran |
| --- | --- |
| Plot | 128 × 128 stud, menghadap jalan utama |
| Tapak gedung utama | 48 × 40 stud, 4 kamar per lantai (2 kiri, 2 kanan, lorong tengah) |
| Kamar | 18 × 16 stud, tinggi lantai 14 stud |
| Tinggi maksimal | 8 lantai + atap ≈ 125 stud |
| Petak lahan usaha | 6 petak 24 × 24 stud mengelilingi gedung |
| Halaman depan | 128 × 24 stud: gerbang angkul-angkul, kotak sewa, papan nama, parkir skuter |
| Jarak antarplot | ≥ 40 stud, dipisah pagar tanaman atau tembok bata merah |

**Gaya arsitektur per kawasan** (skin otomatis, tidak memengaruhi angka): Denpasar = ruko & kos beton bata merah; Kuta = cat putih dan aksen biru pantai; Canggu = kayu, kaca, atap alang-alang modern; Ubud = ukiran kayu, atap bertingkat; Jimbaran = batu kapur putih bukit.

## Level design: landmark khas Bali

Semua landmark adalah versi stilisasi dengan nama fiksi, terinspirasi tempat nyata, tidak meniru 1:1.

| # | Landmark (nama di game) | Terinspirasi | Kawasan | Fungsi gameplay | `LandmarkId` |
| --- | --- | --- | --- | --- | --- |
| 1 | Monumen Perjuangan Dewata | Monumen Bajra Sandhi | Denpasar | Alun-alun spawn, papan leaderboard, halte bus pusat | `monumen` |
| 2 | Pasar Rakyat Dewata | Pasar Badung | Denpasar | Bisa dimasuki; NPC pemberi misi harian, toko dekorasi kos | `pasar` |
| 3 | Bandara Dewata | Bandara Ngurah Rai | Antara Kuta & Jimbaran | Cutscene kedatangan pemain baru, titik teleport kembali | `bandara` |
| 4 | Pantai Kuta & pos selancar | Pantai Kuta | Kuta | Spot sunset, kios sewa papan (dekor), event pantai | `pantai_kuta` |
| 5 | Pura Karang Senja | Pura Tanah Lot | Pesisir Canggu | Spot foto sunset; bisa dilihat dari luar, tidak bisa dimasuki | `pura_karang` |
| 6 | Sawah Terasering Subak | Terasering Tegallalang | Ubud | Visual musim: hijau → menguning → panen; jalan setapak | `sawah_subak` |
| 7 | Hutan Wanara | Monkey Forest Ubud | Ubud | NPC monyet berkeliaran; sumber event "barang dicuri monyet" | `hutan_wanara` |
| 8 | Puri Agung Ubud | Puri Saren Ubud | Ubud | Panggung tari (pertunjukan NPC malam hari), aksen | `puri_agung` |
| 9 | Patung Garuda Bukit | Ikon patung raksasa di bukit selatan | Jimbaran | Penanda orientasi terlihat dari seluruh kota; desain patung ORIGINAL (bukan replika GWK) | `garuda_bukit` |
| 10 | Pura Tepi Danau | Pura Ulun Danu Beratan | Utara peta, berkabut | Lokasi masa depan aset "hotel tepi danau"; dibuka setelah Lv35 | `pura_danau` |

**Dekorasi jalanan** (kit modular, dipakai ulang di semua kawasan)

- Gerbang **candi bentar** di pintu masuk kawasan dan **angkul-angkul** di gerbang plot.
- **Bale banjar** kecil di tiap kawasan: tempat NPC warga nongkrong, papan pengumuman calon penghuni.
- **Penjor** di sepanjang jalan (selalu tampil saat Galungan, sebagian kecil di hari biasa).
- Patung penjaga berbalut **kain poleng** hitam-putih di jembatan dan gerbang.
- **Canang sari** kecil di depan warung dan gerbang plot.
- Pohon beringin besar, nyiur kelapa di pesisir, tembok bata merah, warung-warung kecil, skuter parkir.

**Hadiah jelajah.** Kunjungan pertama ke landmark memberi stempel "Paspor Dewata" + Rp500rb + 15 XP. 10 stempel = papan nama kos edisi Bali (kosmetik).

## Level design: alur 10 menit pertama & navigasi

Pemain baru mendarat di bandara, memilih kawasan dari udara, lalu dituntun lewat satu landmark sebelum sampai di plotnya. Tujuannya: pemain melihat sebagian besar kota tanpa merasa dipaksa jalan jauh.

1. **0:00 — Kedatangan.** Cutscene pesawat mendarat di Bandara Dewata (10 detik, bisa dilewati). Kamera naik ke Mode Kota.
2. **0:15 — Pilih kawasan.** Di Mode Kota, 5 kawasan menyala dengan kartu: penghuni dominan, sewa, harga lahan, usaha laris. Plot terpakai tampil abu-abu.
3. **0:45 — Naik skuter.** Skuter gratis; panah jalan memandu dari bandara ke kawasan pilihan lewat satu landmark terdekat (stempel Paspor Dewata pertama).
4. **2:00 — Tiba di plot.** Masuk gerbang angkul-angkul, isi nama kos, pilih Mami/Papi.
5. **3:00 — Mode Denah pertama.** Tutorial memaksa buka Denah untuk menaruh kasur di kamar 1 dan menerima penghuni pertama.
6. **5:00 — Kotak sewa.** Kembali ke kamera karakter, jalan ke kotak sewa, ambil sewa pertama.
7. **6:00 — Event pertama.** Event ringan khas kawasan (mis. Ubud: "monyet mencuri sandal penghuni").
8. **8:00 — Misi pasar.** NPC mengarahkan ke Pasar Rakyat Dewata untuk misi harian pertama, memperkenalkan halte bus.
9. **10:00 — Tutup buku pertama.** Bulan pertama dipercepat agar tutup buku terjadi di menit ke-10.

**Navigasi**

| Cara | Kecepatan | Catatan |
| --- | --- | --- |
| Jalan kaki | 16 stud/s (default Roblox) | Untuk area plot & landmark |
| Skuter pribadi | 48 stud/s | Dipanggil gratis di jalan, hilang saat turun |
| Halte bus | Teleport | 1 halte per kawasan + bandara + monumen; layar loading singkat |
| Kunjungi dari Mode Kota | Teleport | Ke depan plot pemain lain atau landmark yang sudah dikunjungi |

Jalan utama berbentuk cincin yang menghubungkan kelima kawasan, dengan satu jalan pintas lurus Denpasar–Jimbaran lewat bandara. Waktu tempuh skuter antar-kawasan bertetangga ≤ 25 detik.

## Event budaya & musim Bali

Kalender in-game 12 bulan dipetakan ke ritme Bali. Event budaya memberi warna, bukan hukuman: efek ekonominya kecil dan bisa diantisipasi.

| Event | Kapan (bulan in-game) | Yang terjadi di peta | Efek gameplay |
| --- | --- | --- | --- |
| Malam pengerupukan | Malam sebelum Nyepi (bulan 3) | Parade ogoh-ogoh NPC berkeliling cincin jalan | Usaha makanan +50% malam itu; penghuni mood +10 |
| Nyepi | 1 hari, bulan 3 | Seluruh kota gelap & sepi, jalan kosong, lampu kos mati | Tidak ada event, tidak ada calon baru, sewa tetap masuk; skuter tidak bisa dipanggil |
| Galungan & Kuningan | Bulan 7, 10 hari | Penjor di semua jalan, NPC berpakaian adat | Penghuni asal Bali pulang kampung (okupansi −15%), mood semua +5 |
| Musim turis ramai | Bulan 6–8 & 12 | Pantai & jalan lebih ramai NPC turis | Sewa Kuta & Canggu +20%, usaha wisata +30% |
| Musim hujan | Bulan 11–3 | Hujan, genangan di Denpasar | Laundry +25%, event banjir/bocor lebih sering |
| Panen sawah | Bulan 4 & 9 | Terasering Ubud menguning lalu dipanen | Stempel spesial Paspor Dewata |

## Kebutuhan teknis & performa

**Kamera Mode Denah**

- `Camera.CameraType = Scriptable`; posisi dihitung dari pusat plot, pitch, yaw, dan zoom; transisi pakai TweenService.
- Atap dan lantai di-tag lewat CollectionService (`Roof`, `Floor_N`). Menyembunyikan lantai memakai `LocalTransparencyModifier` di klien, sehingga pemain lain tidak terpengaruh.
- Pemilihan kamar lewat raycast dari posisi sentuh ke part `RoomHitbox` tak terlihat per kamar (atribut `RoomId`).
- Overlay = part datar `RoomTint` per kamar yang warnanya di-set klien dari data replikasi; server hanya mengirim status kamar.
- Gerakan karakter dikunci lewat `ContextActionService` selama mode aktif.

**Peta & streaming**

- `Workspace.StreamingEnabled = true`; target radius 512 stud. Landmark raksasa (Patung Garuda Bukit, Monumen) memakai model `Persistent` level rendah supaya selalu tampil di kejauhan.
- Landmark dibuat dengan 2 versi LOD (detail & siluet). Batas per landmark: ≤ 3.000 part atau ≤ 40k segitiga mesh.
- Kit dekorasi (penjor, candi bentar, angkul-angkul) dibuat sebagai model yang diinstans ulang, bukan disalin unik.
- Mode Kota tidak me-render ulang seluruh peta: memakai satu gambar peta (ViewportFrame atau decal) + ikon, supaya ringan di HP.

**Anggaran performa**

| Ukuran | Target |
| --- | --- |
| FPS HP low-end | ≥ 30 |
| Memori klien | < 1.000 MB |
| Waktu masuk ke plot | < 15 detik dari klik Play |
| Part per plot penuh (8 lantai) | ≤ 6.000 |
| NPC aktif dalam radius 200 stud | ≤ 40 |

## Kepekaan budaya & IP

Pura dan upacara adalah tempat dan praktik ibadah yang hidup, bukan sekadar dekorasi. Aturan berikut wajib untuk tim art, desain, dan kode.

- **Pura tidak bisa dimasuki, dirusak, dibangun di atasnya, atau dijadikan lokasi event negatif/lelucon.** Area pura memakai zona tanpa-skuter dan tanpa-emote.
- Pemain tidak bisa menaruh bangunan, usaha, atau dekorasi apa pun di lahan pura dan sawah subak.
- Event Nyepi menampilkan suasana hening dengan hormat; tidak ada mekanik yang "melanggar" Nyepi demi untung.
- Ogoh-ogoh dan pakaian adat ditampilkan oleh NPC saja, tidak dijual sebagai kosmetik pemain.
- Teks yang menyebut budaya Bali dicek oleh minimal 1 orang Bali sebelum rilis.
- **IP:** landmark adalah versi stilisasi dengan nama fiksi. Patung Garuda Bukit memakai desain sendiri, karena patung GWK adalah karya seni berhak cipta. Tidak memakai logo bandara, maskapai, atau merek hotel nyata.
- Tetap berlaku dari GDD: tidak memakai nama, art, atau teks Papi Kos Simulator.

## Milestone

| Fase | Isi | Minggu | Lulus jika |
| --- | --- | --- | --- |
| 1. Greybox | Layout 5 kawasan, cincin jalan, 10 plot, blok landmark kasar | 1–2 | Skuter antar-kawasan ≤ 25 detik, semua plot terlihat di Mode Kota |
| 2. Mode Denah | Kamera, pemilih lantai, overlay Status, tap kamar | 3–4 | 5 pemain uji menemukan kamar nunggak dalam ≤ 15 detik |
| 3. Kit & 4 landmark utama | Kit dekorasi, Monumen, Pantai Kuta, Sawah, Patung Garuda | 5–7 | FPS ≥ 30 di HP low-end dengan 8 pemain |
| 4. Onboarding & kawasan | Bandara, pilih kawasan, modifier, Paspor Dewata | 8–9 | Sebaran pilihan kawasan di playtest 10–35% per kawasan |
| 5. Sisa landmark & event | 6 landmark lain, Nyepi, Galungan, musim | 10–11 | Review budaya oleh penutur Bali selesai |
| 6. Polishing & rilis | Overlay Mood/Sewa/Kebersihan, optimasi, lokalisasi EN | 12 | Metrik di bagian Tujuan mulai diukur |

## Risiko & pertanyaan terbuka

| Risiko | Dampak | Mitigasi |
| --- | --- | --- |
| Peta terlalu besar untuk HP murah | Lag, pemain keluar | Streaming 512 stud, LOD landmark, uji di perangkat low-end sejak minggu 3 |
| Satu kawasan jelas paling untung | Semua pemain pilih yang sama | Modifier diseimbangkan dengan simulasi 12 bulan per kawasan sebelum rilis |
| Konten budaya dianggap tidak hormat | Kritik, report | Aturan di Kepekaan budaya, review oleh orang Bali |
| Mode Denah membingungkan di layar kecil | Fitur utama tidak dipakai | Tutorial wajib di menit ke-3, tombol besar, overlay default Status |

**Pertanyaan terbuka**

- Boleh pindah kawasan setelah memilih (berbayar Permata atau gratis 1x)?
- Nama kota: "Kota Dewata" atau nama lain?
- Apakah Mode Denah juga menampilkan interior usaha, atau cukup gedung kos?
- Siapa yang menjadi reviewer budaya Bali?
- Pemain per server: 8 dengan 10 plot (sudah dipakai di GDD Mekanik) — final?
