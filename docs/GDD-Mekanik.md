# GDD Mekanik — Juragan Kos Tycoon (Roblox)

> Sumber kebenaran untuk **mekanik**. Visual: `docs/GDD-Visual.md` · Audio: `docs/GDD-Audio.md` · Peta & level design: `docs/PRD-Peta-Bali.md`.

## Ringkasan

Juragan Kos Tycoon adalah tycoon multiplayer di Roblox: pemain membangun kos-kosan di plot sendiri di Kota Dewata, peta kota bergaya Bali, menerima penghuni NPC, menagih sewa, menghadapi drama penghuni, lalu ekspansi ke usaha dan apartemen. Desainnya mengadaptasi sistem Papi Kos Simulator (MAHBAR) yang berbasis menu ke dunia 3D Roblox.

| Aspek | Keputusan |
| --- | --- |
| Genre | Tycoon / management sim, multiplayer per server |
| Target | Pemain Roblox Indonesia usia 10–20, humor lokal |
| Sesi | 15–30 menit, ada progres offline |
| Platform | Mobile-first, PC, konsol |
| Bahasa | Indonesia (utama), Inggris (lokalisasi) |

**Pilar desain**

1. **Relatable lokal** — kos, warmindo, ibu kos galak, pungli, cinlok. Humor sehari-hari Indonesia.
2. **Keputusan > klik** — event kartu dengan pilihan yang memengaruhi uang, reputasi, dan mood.
3. **Pamer progres** — kos makin tinggi dan mewah, terlihat pemain lain di server.
4. **Mudah dimainkan, dalam untuk dikuasai** — loop awal sederhana, ekonomi (tutup buku, pajak, pinjaman) muncul bertahap.

**Catatan orisinalitas.** Mekanik boleh diadaptasi, tapi nama "Papi Kos", logo, art, dan teks event milik MAHBAR. Pakai nama, aset, dan tulisan event sendiri. Angka di dokumen ini adalah titik awal balancing.

## Referensi: sistem Papi Kos Simulator (hasil reverse engineering)

Data dari panduan resmi game asli (versi 2026-11-30, level maks 60).

| Sistem | Cara kerja di game asli | Angka yang diketahui |
| --- | --- | --- |
| Setup | Pilih gelar Mami/Papi, beri nama kos | Nama SARA ditolak |
| Calon penghuni | Pekerjaan, sifat, budget; terima / tukar / tolak | Filter otomatis 10–100% dari harga kamar kosong termurah |
| Sewa | Tap tombol koin untuk ambil sewa + pemasukan usaha | Sewa penghuni lama ikut harga pasar setelah upgrade |
| Tutup buku | Tanggal 1: listrik, air, gaji, perawatan, cicilan, pajak dipotong sekaligus | Kas minus 3 bulan berturut-turut = bank sita 1 aset |
| Tagih hutang | Halus (aman untuk mood, jarang berhasil) atau keras (sering berhasil, penghuni marah) | Ada "tagih semua yang nunggak" |
| Fasilitas kamar | Kasur, lemari, meja, AC, kamar mandi dalam, TV, kulkas | Setidaknya Lv5 per fasilitas |
| Staf | WiFi, cleaning service, penjaga kos (auto-tagih), satpam (cegah maling) | — |
| Event | Kartu pilihan; efek ke uang, reputasi, mood | Ratusan event |
| Usaha | Beli lahan, bangun usaha, upgrade | 41 jenis, modal 12jt–300jt, bangun 11/30/56 hari |
| Ekspansi | Lantai, gedung ke-2/3, apartemen, perumahan, aset besar | Apartemen = sewa ×1,6; perumahan Lv25; aset besar Lv35 |
| Level | XP + syarat (lantai, gedung, total aset) | 60 level, 13 gelar |
| Pajak | Progresif saat tutup buku | Rp1 M laba pertama bebas, lalu 15% / 30% / 40% |
| Offline | Kos tetap jalan, dihitung saat kembali | — |
| Monetisasi | Diamond: percepat bangun, tukar kas, kosmetik | Fitur inti bisa tanpa diamond |

XP game asli: penghuni baru +10, tiap hari +3, tutup buku untung +30, pasang/upgrade fasilitas +25, konstruksi +10 per Rp1 jt (maks 100), event +10, lantai baru +150.

## Core loop

Satu putaran = satu bulan in-game (15 menit nyata). Tutup buku adalah detak jantungnya.

```
Terima penghuni ──► Kumpulkan sewa ──► TUTUP BUKU tgl 1
      ▲                                      │
      │                                      ▼
Reputasi naik ◄──── Naik level ◄──── Upgrade & bangun

(Event kartu bisa muncul di tiap langkah: efek ke kas, reputasi, mood)
```

## Adaptasi ke Roblox

Satu server menampung **8 pemain**. Peta Kota Dewata punya **10 plot (2 per kawasan)**, jadi selalu ada plot kosong. Kawasan dipilih sekali saat pertama main dan disimpan di profil.

| Elemen | Papi Kos (asli) | Juragan Kos Tycoon (Roblox) |
| --- | --- | --- |
| Dunia | Peta 2D statis | Kota Dewata: peta bergaya Bali 2.048 × 2.048 stud, 5 kawasan, 10 plot, 10 landmark |
| Bangunan | Ikon di peta | Model kos modular: lantai ditumpuk, kamar terlihat dari luar |
| Ambil sewa | Tap tombol koin | Kotak sewa di depan kos (ProximityPrompt), atau tombol HUD setelah punya penjaga kos |
| Upgrade kamar | Menu | Tap kamar di Mode Denah, atau masuk kamar; menu massal tetap ada |
| Penghuni | Kartu & chat | NPC berjalan dengan gelembung mood; ikon di Mode Denah |
| Event | Kartu pop-up | Kartu + NPC pemicu + event khas kawasan + event budaya (Nyepi, Galungan) |
| Multiplayer | Leaderboard global | Leaderboard server + global, kunjungi kos pemain lain dari Mode Kota |
| Waktu | Hari in-game | 1 hari = 30 detik; 1 bulan = 30 hari = 15 menit |
| Offline | Simulasi saat kembali | Simulasi saat join, maks 8 jam, efisiensi 50% |
| Monetisasi | Diamond via Saweria | Robux: Developer Products + Game Pass |

**Kontrol.** Mobile: joystick + tombol aksi kontekstual dari ProximityPrompt. PC: WASD + E interaksi, Tab menu Kos. Semua aksi manajemen juga bisa dari menu atau Mode Denah (tombol Denah, PC: M).

**Multiplayer ringan.** Pemain tidak bisa merusak kos orang lain. Interaksi: kunjungi kos, beri "like" (reputasi kecil, 1x per pemain per hari), bersaing merebut calon penghuni bersama di bale banjar kawasan.

## Kawasan, Mode Denah & jelajah

Kawasan adalah modifier ekonomi permanen per pemain. Sewa tinggi selalu diimbangi lahan mahal atau okupansi musiman.

| Kawasan | Penghuni dominan | Sewa | Lahan | Usaha +25% | Risiko khas |
| --- | --- | --- | --- | --- | --- |
| Denpasar | Mahasiswa, pekerja kantor | ×1,00 | ×1,00 | Warmindo, fotokopi, parkir | Banjir musim hujan |
| Kuta | Pekerja hotel & bar, surfer | ×1,15 | ×1,30 | Laundry, rental motor, minimarket | Penghuni pesta berisik |
| Canggu | Digital nomad, pekerja kafe | ×1,30 | ×1,50 | Coworking, kopi kekinian | Okupansi −30% di luar musim turis |
| Ubud | Seniman, instruktur yoga | ×1,10 | ×1,20 | Galeri, homestay | Jalan ditutup saat upacara, monyet usil |
| Jimbaran | Mahasiswa kampus, pekerja resort | ×0,95 | ×0,80 | Fotokopi, angkringan | Perawatan atap +10% (angin laut) |

**Aturan Mode Denah**

- Aksi kamar (tagih, upgrade, terima calon, chat, usir) hanya untuk plot sendiri, dan hanya saat karakter ≤ 80 stud dari plot. Plot orang lain = lihat saja.
- Aksi dari Mode Denah memakai remote yang sama dengan aksi di dunia; server mengganti cek jarak-ke-kamar dengan cek jarak-ke-plot.
- Karakter terkunci selama mode aktif; mode tertutup otomatis kalau karakter mati atau terteleport.

**Paspor Dewata.** Kunjungan pertama ke tiap landmark (radius 30 stud) = stempel + Rp500rb + 15 XP. 10 stempel = papan nama kos edisi Bali. Stempel panen sawah hanya di bulan 4 dan 9.

**Navigasi.** Skuter gratis (48 stud/s), halte bus teleport per kawasan, dan "Kunjungi" dari Mode Kota ke plot pemain lain atau landmark yang sudah distempel.

## Sistem ekonomi

Sewa masuk harian, semua biaya ditagih sekaligus saat tutup buku tanggal 1. Pemain mulai dengan Rp20 jt, 1 gedung 1 lantai, 4 kamar kosong.

**Mata uang**

- **Kas (Rp)** — dari sewa dan usaha.
- **Permata** — premium dari Robux dan hadiah harian; percepat bangun dan kosmetik.
- **Reputasi (0–100)** — mulai 50; memengaruhi jumlah & kualitas calon serta pemasukan usaha.

**Pemasukan**

- Sewa kamar = harga pasar kamar, dibayar per hari (sewa bulanan ÷ 30) ke kotak sewa. Kapasitas kotak sewa 7 hari.
- Harga pasar kamar = Rp400rb + Σ bonus fasilitas × pengali gedung (kos 1,0; apartemen 1,6) × pengali sewa kawasan.
- Usaha = pemasukan dasar × (0,7 + 0,6 × okupansi) × (0,8 + 0,4 × reputasi/100) × pengali musim × bonus kawasan.

**Pengeluaran saat tutup buku**

| Pos | Rumus awal |
| --- | --- |
| Listrik | Rp60rb per kamar terisi; +Rp80rb per AC |
| Air | Rp30rb per kamar terisi |
| Gaji staf | Tetap per staf |
| Perawatan | 1% nilai bangunan + perawatan usaha (Jimbaran +10%) |
| Cicilan | Per pinjaman aktif |
| Pajak | Mulai Lv35; laba Rp1 M pertama bebas, lalu 15%, 30%, 40% |

**Pinjaman**

- **Bank** — bunga 2%/bulan, tenor 12 bulan, plafon 6× pemasukan bulanan rata-rata.
- **Pinjol** — cair instan, bunga 8%/bulan; telat bayar memicu event teror penagih (reputasi −5).

**Kebangkrutan.** Kas minus saat tutup buku = peringatan. Minus 3 bulan berturut-turut = bank menyita aset termurah (usaha atau lantai teratas). Gedung utama lantai 1 tidak pernah bisa hilang.

## Penghuni

Calon muncul di papan bale banjar setiap 1–3 hari in-game, lebih sering kalau reputasi tinggi atau pasang iklan.

| Atribut | Nilai | Efek |
| --- | --- | --- |
| Pekerjaan | Mahasiswa, karyawan, ojol, freelancer, perawat, pegawai bank, dll. (campuran sesuai kawasan) | Rentang budget dan event khas |
| Sifat | Rajin bayar, pelupa, berisik, rapi, jorok, ramah, perhitungan | Peluang event, efek ke mood tetangga |
| Budget | Rp/bulan | Harus ≥ harga kamar |
| Mood | 0–100, mulai 70 | < 30 telat bayar; < 10 pindah keluar |
| Keakraban | 0–100 | Naik dari chat & hadiah; > 60 membawa teman |
| Hutang | Rp | Bertambah saat telat bayar |

**Aksi terhadap calon:** Terima, Tolak, Tukar (reputasi −2). Filter otomatis X% (10–100%) dari kamar kosong termurah. Pendaftaran bisa ditutup.

**Mood dipengaruhi:** fasilitas (betah), kebersihan, keamanan (satpam), event, cara menagih, tetangga berisik.

| Cara menagih | Peluang lunas | Efek mood |
| --- | --- | --- |
| Halus | 40% | 0 |
| Tegas | 65% | −10 |
| Keras | 85% | −25, reputasi −1 |

Penghuni pindah kalau mood < 10 atau budget tidak cukup. Usir manual = reputasi −5, baru terbuka setelah penghuni lebih dari 2 kali nunggak (sewa harian tidak dibayar); hutangnya hangus.

## Kamar, fasilitas, lantai, gedung

Tiap fasilitas level 0–5. Biaya upgrade ke level n = biaya dasar × 1,8^(n−1); bonus sewa naik linear.

| Fasilitas | Buka | Biaya dasar Lv1 | Bonus sewa / level | Betah / level |
| --- | --- | --- | --- | --- |
| Kasur | Lv1 | Rp300rb | +Rp40rb | +2 |
| Lemari | Lv1 | Rp250rb | +Rp30rb | +1 |
| Meja | Lv1 | Rp200rb | +Rp25rb | +1 |
| Kipas → AC | Lv4 | Rp1,5 jt | +Rp120rb | +3 |
| Kamar mandi dalam | Lv6 | Rp4 jt | +Rp200rb | +3 |
| TV | Lv9 | Rp1,2 jt | +Rp60rb | +1 |
| Kulkas | Lv12 | Rp1,8 jt | +Rp80rb | +2 |

Shortcut: **Maksimalkan kamar**, **Lv maks per fasilitas**, **Upgrade massal** per lantai/gedung, dengan konfirmasi total biaya.

| Item | Buka | Biaya | Gaji/perawatan per bulan | Efek |
| --- | --- | --- | --- | --- |
| Brosur / iklan aplikasi | Lv1 | Rp200rb / Rp1 jt | — | Calon 2× lebih sering selama 7 hari |
| WiFi | Lv2 | Rp2 jt | Rp300rb | Mood +10 semua penghuni |
| Cleaning service | Lv3 | — | Rp1,5 jt | Kebersihan tetap tinggi |
| Penjaga kos | Lv7 | — | Rp2,5 jt | Sewa ditagih otomatis |
| Satpam | Lv9 | — | Rp3 jt | Cegah maling, mood +5 |
| Parkiran | Lv5 | Rp5 jt | Rp200rb | Mood +5, buka event motor |

**Lantai & gedung.** 4 kamar per lantai. Biaya lantai baru = Rp15 jt × 1,5^(lantai−1). Gedung & lantai tampil fisik di plot.

## Event (kejadian)

Kartu 2–3 opsi, rata-rata 1–2 kali per hari in-game. Event disimpan sebagai **data** (ModuleScript), bukan kode.

| Event | Pemicu | Pilihan & efek |
| --- | --- | --- |
| Telat bayar | Mood < 30 atau sifat pelupa | Kasih waktu (mood +5) / tagih keras |
| Teman nginep diam-diam | Acak, mahasiswa | Biarkan (mood +5, listrik +Rp50rb) / tegur (mood −10) / denda Rp100rb |
| Tetangga berisik | Sifat berisik | Tegur (dia −5, sekitar +5) / diamkan (sekitar −5) |
| Pungli oknum | Setelah bangun lantai/usaha | Bayar Rp1–5 jt / tolak (50% usaha tutup 3 hari) / lapor (reputasi +5, 30% event balasan) |
| Cinlok | 2 penghuni keakraban tinggi | Restui (mood +10) / larang (mood −15) |
| Makelar tanah | Lv10+ | Beli lahan diskon 20% / tolak |
| Maling motor | Tanpa satpam | Ganti rugi Rp2 jt / abaikan (reputasi −10) |
| Mati listrik | Musim hujan | Genset Rp500rb / tunggu (mood −5 semua) |
| Penghuni ultah | Acak | Kue Rp100rb (keakraban +20) / abaikan |
| Bocor atap | Perawatan rendah | Perbaiki Rp1 jt / tunda (mood −10, makin parah) |
| Monyet curi sandal | Kawasan Ubud | Kejar (mood +5) / ganti sandal Rp50rb |

**Struktur data event:** `id`, `title`, `text`, `requires` (level, sifat, musim, fasilitas, `district`), `weight`, `cooldownDays`, `choices[]` dengan `label`, `effects` (cash, reputation, mood, closeness, flag), `followUp` opsional. Selesaikan event = +10 XP.

**Chat penghuni.** 1x per penghuni per hari, keakraban +5.

**Event budaya & musim** (kalender 12 bulan): pengerupukan & Nyepi bulan 3, Galungan & Kuningan bulan 7, musim turis bulan 6–8 & 12, musim hujan bulan 11–3, panen sawah bulan 4 & 9. Saat Nyepi: tidak ada event, tidak ada calon baru, sewa tetap masuk. **Pura tidak pernah menjadi lokasi event negatif.**

## Usaha & lahan

Buka di Lv10. Lahan Rp10 jt per petak, maks 6 petak per plot.

| Usaha | Modal | Pemasukan dasar/bln | Perawatan/bln | Lama bangun | Pendorong |
| --- | --- | --- | --- | --- | --- |
| Angkringan | Rp12 jt | Rp1,9 jt | Rp250rb | 11 hari | Malam hari |
| Parkir berbayar | Rp15 jt | Rp2 jt | Rp300rb | 11 hari | Okupansi |
| Warmindo & kopi | Rp25 jt | Rp1,5 jt | Rp500rb | 11 hari | Okupansi |
| Laundry kiloan | Rp25 jt | Rp2,2 jt | Rp700rb | 30 hari | Okupansi, musim hujan |
| Fotokopi & print | Rp22 jt | Rp3,1 jt | Rp450rb | 11 hari | Musim ujian |
| Rental PS | Rp28 jt | Rp3,4 jt | Rp600rb | 30 hari | Hari hujan |
| Lapangan futsal | Rp40 jt | Rp3,5 jt | Rp900rb | 56 hari | Reputasi |
| Coworking space | Rp75 jt | Rp4,5 jt | Rp1,5 jt | 56 hari | Reputasi |

- Lama bangun dalam hari in-game (11 hari ≈ 5,5 menit). Bisa dipercepat dengan Permata.
- Level usaha 1–5; upgrade = modal × 0,6 × level saat ini; pemasukan +35% per level.
- Usaha masuk total aset. Musim (siklus 4 bulan): hujan, kemarau, ujian, wisuda/libur; pengali 0,7–2,0.
- Bonus kawasan (+25%) dikalikan setelah pengali musim. Lahan tidak bisa dibeli di area pura & sawah subak.

## Progression

XP naik dari level n = 80 × n^1,5. Level maks 60.

**Sumber XP:** penghuni baru +10, hari +3, tutup buku untung +30, fasilitas +25, konstruksi +10/Rp1 jt (maks 100), event +10, lantai baru +150, chat +2, stempel Paspor +15.

| Level | Gelar | Syarat naik ke level ini | Unlock |
| --- | --- | --- | --- |
| 1 | Anak Kos Naik Pangkat | — | Kamar, kasur/lemari/meja, brosur |
| 5 | Juragan Gang | — | Lantai 2, parkiran |
| 8 | — | Gedung utama 2 lantai, aset ≥ Rp170 jt | Penjaga kos (Lv7) |
| 10 | Juragan Kampung | — | Lahan & usaha |
| 12 | — | Gedung utama 3 lantai, aset ≥ Rp230 jt | Lantai 4 |
| 15 | Juragan Kecamatan | — | (pasca-MVP) |
| 18 | — | — | Gedung kedua, apartemen gedung utama |
| 20 | Juragan Kota | Gedung kedua 1 lantai, aset ≥ Rp460 jt | Lantai 6 |
| 25 | Juragan Sultan | Gedung kedua 2 lantai, aset ≥ Rp690 jt | Perumahan keluarga |
| 30 | — | Gedung utama 5 lt, gedung kedua 3 lt, aset ≥ Rp1,15 M | Apartemen gedung 2/3 |
| 35 | Raja Properti | — | Pajak aktif, aset besar (hotel tepi danau, dll.) |
| 50 | Legenda Kos | Gedung ketiga 8 lantai, aset ≥ Rp23 M | — |
| 60 | Dewa Kos | Aset ≥ Rp69 M | Rebirth |

Syarat belum terpenuhi tampil sebagai chip gembok di bar level dengan tombol "tunjukkan" (panah di dunia 3D).

**Rebirth.** Di Lv60: reset kos, pengali pemasukan permanen +25% per rebirth + kosmetik eksklusif.

## Monetisasi Roblox

Fitur inti bisa tanpa Robux. Developer Product untuk barang habis pakai, Game Pass untuk fitur permanen, `MarketplaceService.ProcessReceipt` idempoten.

| Produk | Tipe | Harga | Isi |
| --- | --- | --- | --- |
| Kantong Permata kecil / sedang / besar | Developer Product | 49 / 199 / 799 R$ | 50 / 220 / 1.000 Permata |
| Kas Darurat | Developer Product | 99 R$ | Kas = 2× pemasukan bulanan |
| VIP Juragan | Game Pass | 299 R$ | Pemasukan +20%, slot calon +2, nametag emas |
| Penjaga Kos Abadi | Game Pass | 199 R$ | Auto-tagih sejak Lv1, tanpa gaji |
| Kapasitas Offline 24 jam | Game Pass | 149 R$ | Offline 8 → 24 jam |
| Cat & papan nama premium | Permata | 30–150 Permata | Kosmetik |

Permata: percepat bangun (1 Permata / 1 menit), kosmetik, tukar ke kas. Hadiah login harian memberi Permata gratis.

## UI/UX

HUD ringkas; manajemen detail di panel "Buku Kos". Tombol minimal 44×44 px.

- Kiri atas: papan nama kos (nama, gelar, bar level, chip gembok syarat).
- Kanan atas: kas, Permata, reputasi, tanggal in-game + ikon musim.
- Kanan bawah: Ambil Sewa (badge), Denah, Buku Kos, Toko.
- Atas tengah: kartu "Langkah berikutnya".
- Notifikasi lonceng: penghuni nunggak / event baru.

**Tab Buku Kos:** 1) Calon Penghuni 2) Penghuni 3) Keuangan 4) Aset & Fasilitas 5) Usaha 6) Misi & Tips.

**Popup:** kartu event, laporan tutup buku, level up, peringatan kas minus.

**Onboarding:** mendarat di bandara → pilih kawasan dari Mode Kota → skuter ke plot lewat satu landmark → nama kos & Mami/Papi → Mode Denah: pasang kasur & terima penghuni pertama → ambil sewa → event khas kawasan ringan → tutup buku pertama di menit ke-10 dengan untung.

## Data, save, anti-cheat

Server otoritatif via DataStore (ProfileStore). Client hanya mengirim niat; server memvalidasi biaya, syarat, jarak.

```json
{
  "version": 1,
  "title": "Papi", "kosName": "Kos Barokah", "district": "denpasar", "passportStamps": [],
  "cash": 20000000, "gems": 0, "reputation": 50,
  "level": 1, "xp": 0,
  "daysSinceClose": 0,
  "buildings": [{ "id": "main", "type": "kos", "floors": 1, "rooms": [{ "id": "1-1", "facilities": {"kasur": 0}, "tenantId": null }] }],
  "tenants": {}, "businesses": [], "loans": [], "staff": {},
  "negativeMonths": 0, "rebirths": 0,
  "lastOnline": 0, "stats": { "totalEarned": 0 }
}
```

- Tanggal, musim, dan event budaya memakai satu kalender bersama (tidak disimpan per pemain); tutup buku dihitung per pemain lewat `daysSinceClose` (keputusan 2026-12-10).
- Autosave 60 detik + saat keluar + `BindToClose`; session lock.
- `version` + migrasi untuk perubahan skema.
- Offline dihitung di server saat join dari `lastOnline`, maks 8 jam, 50%, tanpa event.
- RemoteEvent dengan rate limit; semua angka uang di server.
- Leaderboard OrderedDataStore (total aset); kenaikan tidak wajar ditahan.
- Nama kos lewat `TextService:FilterStringAsync`.

## Scope MVP & roadmap

MVP = Kota Dewata (5 kawasan, 10 plot), Mode Denah, satu gedung sampai 4 lantai, Lv1–20, 8 usaha, 20 event, monetisasi dasar.

| Fase | Isi | Target | Lulus jika |
| --- | --- | --- | --- |
| 0. Fondasi | Greybox Kota Dewata, assign plot per kawasan, ProfileStore, waktu in-game, HUD | Minggu 1–2 | Data aman di 2 server; skuter antar-kawasan ≤ 25 detik |
| 1. Core loop | Kamar + 3 fasilitas, penghuni NPC, kotak sewa, tutup buku, Mode Denah + overlay Status | Minggu 3–4 | Tutup buku pertama < 5 menit; temukan kamar nunggak ≤ 15 detik |
| 2. Drama | 20 event (termasuk khas kawasan), mood, tagih, chat, staf | Minggu 5–6 | ≥ 5 event berbeda per sesi 20 menit |
| 3. Ekspansi | Lantai 2–4, lahan, 8 usaha, musim, modifier kawasan, Lv1–20 | Minggu 7–8 | Lv10 dalam 2 jam; tiap kawasan dipilih 10–35% |
| 4. Rilis MVP | Bandara & onboarding, landmark utama, Paspor Dewata, Nyepi & Galungan, monetisasi, leaderboard, lokalisasi EN | Minggu 9–12 | D1 ≥ 25%, D7 ≥ 8% |
| 5. Pasca-MVP | Gedung 2–3, apartemen, perumahan, aset besar, rebirth, Lv60 | Bulanan | Sesuai retensi |

## Pertanyaan terbuka

- Nama final game?
- Seberapa "pedas" humor event (pungli, pinjol) yang aman untuk rating usia Roblox?
- 1 hari = 30 detik sudah pas untuk sesi HP?
- Boleh pindah kawasan setelah memilih?
- Perlu izin/kolaborasi dengan MAHBAR kalau dipromosikan sebagai "terinspirasi Papi Kos"?
