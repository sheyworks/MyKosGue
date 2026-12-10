# GDD Visual — Juragan Kos Tycoon (Roblox)

> Sumber kebenaran untuk **visual & art**. Mekanik: `docs/GDD-Mekanik.md` · Audio: `docs/GDD-Audio.md` · Peta & landmark: `docs/PRD-Peta-Bali.md`. Kontrak tag/atribut untuk kode ada di `AGENTS-visual.md`.

## Arah visual & pilar

Gaya: **stylized low-poly cerah** — bentuk tegas dan sedikit membulat, warna jenuh hangat, tekstur minimal. Kota Dewata harus terbaca jelas dari kamera karakter dan dari atas (Mode Denah), serta ringan di HP murah.

1. **Terbaca dari atas.** Setiap kamar, atap, dan jalan punya warna dan bentuk berbeda yang jelas dari sudut 65–90°.
2. **Bali yang hangat, bukan kartu pos.** Bata merah, batu paras, ukiran sederhana, hijau sawah — dipadukan dengan kos-kosan sehari-hari.
3. **Progres terlihat.** Kos yang di-upgrade harus terlihat lebih mewah dari jalan: cat, lampu, tanaman, atap.
4. **Sedikit material, banyak warna.** SmoothPlastic, Wood, Brick, Slate, Sand, Grass; warna membedakan, bukan tekstur.

**Referensi suasana:** jalanan Denpasar sore, kos mahasiswa di gang sempit, Pantai Kuta saat sunset, terasering Ubud pagi berkabut, tebing kapur Jimbaran. Kumpulkan moodboard foto sendiri; jangan memakai screenshot game lain sebagai aset.

## Palet warna

Dunia = lingkungan Bali. Aksen = emas & senja untuk hal penting. Status = khusus overlay & UI, **jangan** dipakai di lingkungan.

| Nama | Hex | Kelompok | Dipakai untuk |
| --- | --- | --- | --- |
| Bata merah | `#B5523B` | Dunia | Tembok kos Denpasar, gerbang angkul-angkul |
| Batu paras | `#A8A39A` | Dunia | Patung, ornamen, alas pura |
| Putih kapur | `#F2EEE6` | Dunia | Fasad Kuta & Jimbaran |
| Kayu jati | `#8A5A3B` | Dunia | Pintu, bale, furnitur, fasad Ubud & Canggu |
| Alang-alang | `#C9A86A` | Dunia | Atap Ubud & Canggu |
| Hijau sawah | `#6BA84F` | Dunia | Sawah, rumput, pagar tanaman |
| Biru laut | `#2E8BC0` | Dunia | Laut, aksen Kuta |
| Pasir | `#E6D3A3` | Dunia | Pantai, jalan setapak |
| Aspal | `#4A4A4F` | Dunia | Jalan utama |
| Emas prada | `#C9A227` | Aksen | Ukiran, hadiah, level up, papan nama premium |
| Oranye senja | `#E07A3F` | Aksen | Tombol utama UI, langit sore |
| Kosong | `#9AA0A6` | Status | Kamar kosong |
| Lancar | `#3FAE5A` | Status | Penghuni bayar tepat waktu |
| Telat | `#F2B233` | Status | Telat 1–7 hari |
| Nunggak | `#E04848` | Status | Telat > 7 hari |

## Gaya per kawasan

Semua kawasan memakai kit bangunan yang sama; yang berubah hanya skin (material, warna, atap, dekor depan).

| Kawasan | Fasad & atap | Vegetasi | Dekor jalanan khas | Nuansa |
| --- | --- | --- | --- | --- |
| Denpasar | Bata merah ekspos, genteng tanah liat | Beringin, pot bunga | Ruko, kabel listrik, warung, papan nama toko | Ramai, padat, kota |
| Kuta | Cat putih, kusen biru laut, atap datar | Kelapa, kamboja | Papan selancar, kios pantai, payung | Ceria, santai, pantai |
| Canggu | Kayu & kaca, atap alang-alang modern | Kelapa, sawah sisa | Kafe kecil, skuter berjejer, mural | Hip, tropis |
| Ubud | Ukiran kayu, batu paras, atap bertingkat | Sawah, pohon besar, lumut | Galeri, penjor, patung batu | Teduh, hijau, berkabut pagi |
| Jimbaran | Batu kapur putih, genteng gelap | Semak kering, kamboja | Tebing, warung seafood, pagar batu | Terang, berangin, bukit |

## Kit bangunan kos modular

Ukuran tetap supaya lantai bisa ditumpuk otomatis oleh kode dan skin kawasan bisa ditukar.

| Modul | Ukuran (stud) | Variasi | Catatan |
| --- | --- | --- | --- |
| Lantai dasar | 48 × 14 × 40 | Per kawasan (5) | Lobi kecil, tangga, kotak sewa di depan |
| Lantai tambahan | 48 × 14 × 40 | Per kawasan (5) | 4 kamar 18 × 16 + lorong tengah 12 stud |
| Atap | 48 × 6–12 × 40 | Per kawasan (5) | Model terpisah, tag `Roof` agar bisa disembunyikan |
| Tangga & balkon | Menempel di sisi | 2 | Terlihat dari jalan, ikut naik per lantai |
| Gerbang angkul-angkul | 12 × 14 × 4 | Per kawasan (5) | Pintu masuk plot |
| Petak usaha | 24 × 24 | 8 usaha MVP | Bangunan kecil + papan nama + 2–3 NPC pembeli |

**Tampilan furnitur per level** (Lv0–5 punya model berbeda di dalam kamar):

| Fasilitas | Lv0 | Lv1–2 | Lv3–4 | Lv5 |
| --- | --- | --- | --- | --- |
| Kasur | Tikar | Kasur busa | Ranjang kayu | Springbed + headboard ukir |
| Lemari | Gantungan baju | Lemari plastik | Lemari kayu | Lemari ukir 2 pintu |
| Meja | — | Meja lipat | Meja belajar | Meja + rak + lampu |
| AC | Kipas angin | Kipas dinding | AC kecil | AC + remote di dinding |
| Kamar mandi | — | Bak & gayung | Shower | Shower kaca + wastafel |

**Tingkat fasad** (dari rata-rata level fasilitas gedung): Tingkat 1 polos → Tingkat 2 cat baru & lampu teras → Tingkat 3 tanaman gantung & balkon → Tingkat 4 ornamen emas prada, lampu taman, papan nama menyala.

## Visual Mode Denah

Mode Denah harus terasa seperti melihat rumah boneka: atap terangkat, kamar terang, informasi jelas tanpa menutupi bangunan.

- **Atap & lantai atas** memudar (transparansi 0 → 1 dalam 0,25 detik) lalu disembunyikan; lantai di bawah lantai pilihan redup (transparansi 0,6).
- **Potongan dinding:** dinding luar setinggi > 3 stud di sisi menghadap kamera (tag `CutawayWall`) dipotong rendah, supaya isi kamar terlihat di sudut 55–65°.
- **Overlay kamar:** pelat datar (tag `RoomTint`) di lantai kamar, warna palet Status, opasitas 45%, tepi berkilau tipis untuk kamar yang dipilih.
- **Ikon penghuni:** BillboardGui di atas NPC (💤 tidur, 😠 bete, 💰 nunggak, ❤️ cinlok), ukuran tetap 32 px di layar.
- **Lingkungan sekitar** diberi kabut tipis dan saturasi turun 30% (ColorCorrection) supaya plot pemain menonjol.
- **Mode Kota:** peta ilustrasi top-down datar bergaya peta wisata (bukan render 3D), dengan ikon landmark, label kawasan, dan pin kos pemain.

## Spesifikasi art landmark

Satu siluet kunci per landmark, dikenali dari jauh dan dari atas. Semua punya 2 LOD: detail (dekat) dan siluet (jauh, ≤ 10% part).

| Landmark | Siluet kunci | Ukuran kira-kira (stud) | Batas part / segitiga | Prioritas |
| --- | --- | --- | --- | --- |
| Monumen Perjuangan Dewata | Menara meru bertingkat di tengah alun-alun | 60 × 90 × 60 | 3.000 / 40k | MVP |
| Patung Garuda Bukit | Patung raksasa sayap terbuka di puncak bukit (desain original) | 40 × 140 × 40 | 2.500 / 40k | MVP |
| Pantai Kuta & pos selancar | Garis pantai lebar, menara penjaga, papan selancar | 400 × — × 120 | 1.500 / 20k | MVP |
| Sawah Terasering Subak | Undakan sawah melengkung menuruni lembah | 240 × 40 × 160 | 2.000 / 30k | MVP |
| Bandara Dewata | Atap terminal bergelombang, menara kontrol | 200 × 40 × 120 | 2.500 / 35k | MVP |
| Pasar Rakyat Dewata | Bangunan 2 lantai, atap genteng susun | 80 × 30 × 60 | 2.000 / 30k | Rilis |
| Pura Karang Senja | Pura di atas batu karang, terpisah ombak | 60 × 50 × 60 | 1.800 / 25k | Rilis |
| Hutan Wanara | Pohon raksasa, akar menjuntai, jembatan batu | 160 × 70 × 160 | 2.500 / 35k | Rilis |
| Puri Agung Ubud | Gerbang candi bentar & bale panggung | 70 × 30 × 50 | 1.500 / 20k | Rilis |
| Pura Tepi Danau | Meru bertingkat di tepi danau berkabut | 50 × 60 × 50 | 1.800 / 25k | Rilis |

Landmark adalah interpretasi bergaya, bukan replika arsitektural; ornamen disederhanakan jadi bentuk geometris.

## Karakter & NPC

Pemain memakai avatar Roblox sendiri. NPC memakai rig R15 sederhana dengan pakaian & aksesori dari kit internal.

| NPC | Ciri visual | Catatan |
| --- | --- | --- |
| Penghuni mahasiswa | Kaos, ransel, sandal jepit | Pekerjaan terbaca dari aksesori |
| Penghuni pekerja hotel | Seragam rapi warna hotel fiktif | Tanpa logo merek nyata |
| Penghuni digital nomad | Kemeja santai, laptop | Banyak di Canggu |
| Penghuni seniman | Kain batik, kuas atau kamera | Banyak di Ubud |
| Penghuni ojol | Jaket hijau generik, helm | Tanpa logo aplikasi nyata |
| Warga & NPC upacara | Pakaian adat (udeng, kamen, kebaya) | Hanya NPC; dipakai sopan dan lengkap |
| Turis | Topi pantai, kamera | Lebih banyak saat musim turis |
| Monyet Hutan Wanara | Monyet low-poly abu-kecokelatan | Animasi duduk, lompat, curi barang |
| Preman pungli | Jaket kulit, kacamata hitam | Karikatur ringan, bukan suku atau kelompok tertentu |

Gelembung mood (BillboardGui) tampil di atas penghuni dalam radius 60 stud.

## Pencahayaan & waktu

`Lighting.Technology = Future` di PC; Roblox menurunkan kualitas otomatis di HP. 1 hari = 30 detik, jadi transisi harus halus dan tidak menyilaukan.

| Waktu | ClockTime | Nuansa | Catatan |
| --- | --- | --- | --- |
| Pagi | 6–9 | Kabut tipis, biru lembut | Ubud paling berkabut |
| Siang | 9–16 | Terang hangat, bayangan tegas | Mode Denah dikunci ke siang |
| Senja | 16–19 | Oranye senja, langit ungu | Momen terbaik di Pura Karang Senja & Pantai Kuta |
| Malam | 19–6 | Biru gelap, lampu kos & warung menyala | Jendela kamar terisi menyala, kamar kosong gelap |

**Kondisi khusus:** hujan (partikel + Atmosphere lebih abu, genangan di Denpasar), Nyepi (semua lampu kota mati, langit penuh bintang, tanpa NPC di jalan), Galungan (penjor di semua jalan). Mode Denah selalu memakai pencahayaan siang terpisah supaya warna overlay konsisten.

## UI visual

Panel kartu membulat, motif ornamen Bali tipis di atas, dasar krem hangat, tombol oranye senja. Mobile-first: tombol minimal 44 × 44 px, teks minimal 14 px.

| Elemen | Spesifikasi |
| --- | --- |
| Font judul | Fredoka One (tersedia di Roblox), 22–28 px |
| Font isi | Builder Sans, 14–18 px |
| Panel | Krem `#F7F1E5`, sudut 16 px, bayangan lembut, garis ornamen emas prada 2 px di atas |
| Tombol utama | Oranye senja `#E07A3F`, teks putih, sudut 12 px |
| Tombol sekunder | Garis kayu jati `#8A5A3B`, latar transparan |
| Ikon | Flat 2 warna, garis 2 px, satu set konsisten (koin, kamar, penghuni, denah, toko, kalender) |
| Kartu event | Ilustrasi 1:1 kecil di atas, judul, teks, 2–3 tombol pilihan dengan ikon efek (kas, reputasi, mood) |
| Angka uang | Format Rupiah singkat: Rp1,5 jt, Rp230 jt, Rp1,15 M |

Warna status selalu disertai ikon atau teks supaya terbaca oleh pemain buta warna.

## VFX

Efek untuk momen penting, dengan batas partikel ketat agar ringan di HP.

| Momen | Efek | Batas |
| --- | --- | --- |
| Ambil sewa | Koin emas terbang dari kotak sewa ke HUD + angka melayang | ≤ 20 partikel |
| Upgrade fasilitas | Kilau bintang + furnitur "pop" (skala 0,8 → 1,05 → 1) | 0,4 detik |
| Lantai baru | Debu konstruksi, rangka bambu muncul lalu hilang | 3 detik |
| Level up | Confetti emas + bunga kamboja berjatuhan, banner gelar | 2 detik |
| Stempel Paspor Dewata | Cap stempel jatuh ke layar | UI saja |
| Hujan | Partikel hujan mengikuti kamera, cipratan di genangan | Mati di HP low-end |
| Malam pengerupukan | Obor di sekitar ogoh-ogoh NPC | Hanya di jalur parade |
| Tutup buku | Buku kas terbuka, angka untung hijau / rugi merah | UI saja |

## Aset MVP & anggaran performa

**Urutan prioritas aset**

1. Kit gedung kos: lantai dasar, lantai tambahan, atap — skin Denpasar dulu, 4 skin lain menyusul.
2. Furnitur kamar Lv0–5: kasur, lemari, meja, AC, kamar mandi.
3. Kit jalan: aspal, trotoar, tiang listrik, candi bentar, angkul-angkul, penjor, warung, pagar.
4. Greybox 5 kawasan + 10 plot, lalu dressing kawasan.
5. Landmark MVP: Monumen, Patung Garuda Bukit, Pantai Kuta, Sawah Subak, Bandara.
6. 8 bangunan usaha.
7. NPC: 5 jenis penghuni, warga, turis, monyet.
8. Set ikon UI + panel + kartu event (20 ilustrasi).
9. Peta ilustrasi Mode Kota.

**Anggaran performa**

| Ukuran | Target |
| --- | --- |
| Part per plot penuh (8 lantai) | ≤ 6.000 |
| Part per landmark (LOD detail) | ≤ 3.000 |
| Tekstur per aset | ≤ 512 × 512, atlas bersama untuk kit |
| NPC aktif dalam radius 200 stud | ≤ 40 |
| FPS HP low-end | ≥ 30 |
| Memori klien | < 1.000 MB |

## Kepekaan budaya visual

- Pura ditampilkan utuh, rapi, dan tenang. Tidak ada bangunan pemain, iklan, atau efek komedi di dalam atau menempel pada pura.
- **Kain poleng** hanya pada patung penjaga dan pohon keramat, bukan pola baju, cat kos, atau kosmetik.
- **Canang sari** di tempat yang wajar (gerbang, warung, patung); tidak bisa diinjak-rusak atau diambil pemain.
- **Pakaian adat** hanya untuk NPC dan dipakai lengkap; tidak dijual sebagai item pemain.
- Ogoh-ogoh dirancang original (makhluk fiktif), bukan tokoh atau orang nyata.
- Patung Garuda Bukit memakai desain sendiri, bukan replika GWK; landmark lain adalah interpretasi bergaya dengan nama fiksi.
- Tidak ada logo bandara, maskapai, hotel, ojol, atau merek nyata di aset mana pun.
- Desain landmark & NPC adat dicek oleh orang Bali sebelum rilis.
