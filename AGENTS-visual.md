# AGENTS-visual.md — Model, peta, lighting, UI tampilan & VFX

Untuk tugas: kit gedung kos, dressing kawasan, landmark, NPC, material & warna, lighting, tampilan UI, VFX,
tampilan Mode Denah. Baca `AGENTS.md` dulu.
Sumber desain: **GDD Visual** dan **PRD Peta Kota Bali & Mode Denah** (ukuran plot & posisi landmark).

## Gaya

Stylized low-poly cerah: bentuk tegas sedikit membulat, warna jenuh hangat, tekstur minimal.
Harus terbaca dari kamera karakter **dan** dari atas (sudut 65–90°).
Material yang dipakai: SmoothPlastic, Wood, Brick, Slate, Sand, Grass. Bedakan dengan warna, bukan tekstur.

## Warna

Semua warna diambil dari `src/shared/Palette.luau` — **jangan menulis Color3 langsung** di script atau model baru.

| Kelompok | Nama → hex |
| --- | --- |
| Dunia | BataMerah #B5523B, BatuParas #A8A39A, PutihKapur #F2EEE6, KayuJati #8A5A3B, AlangAlang #C9A86A, HijauSawah #6BA84F, BiruLaut #2E8BC0, Pasir #E6D3A3, Aspal #4A4A4F |
| Aksen | EmasPrada #C9A227, OranyeSenja #E07A3F |
| Status (hanya overlay & UI) | Kosong #9AA0A6, Lancar #3FAE5A, Telat #F2B233, Nunggak #E04848 |

Warna status **tidak boleh** dipakai di lingkungan supaya tidak tertukar dengan overlay.

## Aset & penamaan

```
assets/models/
  kit/kos/<Kawasan>/{GroundFloor,Floor,Roof,Stairs,Gate}.rbxm
  kit/furniture/<Fasilitas>_Lv<0-5>.rbxm
  kit/street/{CandiBentar,AngkulAngkul,Penjor,Warung,TiangListrik,...}.rbxm
  businesses/<IdUsaha>.rbxm
  landmarks/<IdLandmark>/{Detail,Silhouette}.rbxm
  npc/<Jenis>.rbxm
```

- PascalCase untuk nama model & part penting. ID landmark & usaha sama persis dengan `Config/Landmarks.luau` / `Businesses.luau`.
- Kawasan: `Denpasar`, `Kuta`, `Canggu`, `Ubud`, `Jimbaran`.

## Kontrak dengan kode (wajib dipatuhi model)

| Tag / atribut | Dipasang di | Dipakai oleh |
| --- | --- | --- |
| Tag `Roof` | Model atap | DenahController (disembunyikan) |
| Tag `Floor_N` (N = 1–8) | Semua part satu lantai | DenahController (pemilih lantai) |
| Tag `RoomHitbox` + atribut `RoomId` | Part tak terlihat seukuran kamar | Raycast tap kamar |
| Tag `RoomTint` + atribut `RoomId` | Pelat datar tipis di lantai kamar, transparan default | Overlay status |
| Tag `CutawayWall` | Dinding luar & sekat kamar yang dipotong rendah di Mode Denah | DenahController |
| Tag `CutawayDetail` | Jendela, ambang pintu, pegangan, tiang & kanopi: hiasan di atas 3 stud | DenahController (disembunyikan) |
| Tag `WallMount` | Barang menempel tinggi di dinding (AC, kipas dinding) | DenahController (diturunkan 6 stud) |
| Tag `NoBuild` | Area pura & sawah subak | BuildService |
| Atribut `LandmarkId` | Root model landmark | PassportService |

Jangan mengganti nama tag/atribut tanpa memperbarui kode di sisi mekanik.

## Ukuran kit (stud)

- Plot 128 × 128, menghadap jalan. Tapak gedung 48 × 40. Lantai tinggi 14. Maks 8 lantai + atap (≈ 125).
- 4 kamar per lantai, masing-masing 18 × 16, lorong tengah 12. Petak usaha 24 × 24 (6 per plot).
- Pivot setiap modul lantai di tengah bawah, supaya kode bisa menumpuk dengan `+14` per lantai.

## Anggaran performa

| Ukuran | Batas |
| --- | --- |
| Part per plot penuh (8 lantai) | ≤ 6.000 |
| Landmark LOD detail | ≤ 3.000 part / ≤ 40k segitiga |
| Landmark LOD siluet | ≤ 10% dari detail |
| Tekstur | ≤ 512 × 512, atlas bersama untuk kit |
| NPC aktif radius 200 stud | ≤ 40 |
| Partikel per efek | ≤ 20 (lihat tabel VFX di GDD Visual) |

- `StreamingEnabled` aktif; Monumen & Patung Garuda Bukit memakai model siluet `Persistent`.
- Kit jalan & dekorasi diinstans ulang dari model yang sama, bukan disalin unik.
- Gunakan `CanCollide = false` dan `CanQuery = false` untuk dekorasi kecil; `CastShadow = false` untuk detail < 2 stud.

## Lighting

- `Lighting.Technology = Future`. ClockTime mengikuti `TimeService`.
- Pagi kabut tipis (Ubud paling tebal), siang terang hangat, senja oranye, malam biru gelap dengan lampu jendela kamar terisi menyala.
- Mode Denah memakai preset pencahayaan siang terpisah + ColorCorrection lingkungan (saturasi −30%).
- Nyepi: semua lampu kota mati, tanpa NPC jalanan, langit berbintang.

## UI tampilan

- Font: Fredoka One (judul), Builder Sans (isi). Panel krem #F7F1E5, sudut 16 px, garis emas prada 2 px di atas.
- Tombol utama oranye senja, minimal 44 × 44 px; pakai `UIScale` / `UIAspectRatioConstraint`.
- Warna status selalu disertai ikon atau teks (aksesibilitas buta warna).
- Format uang: Rp1,5 jt / Rp230 jt / Rp1,15 M (fungsi `Formulas.formatRupiah`, jangan format sendiri).

## Budaya & IP (wajib)

- Landmark = interpretasi bergaya dengan nama fiksi, bukan replika arsitektural. Patung Garuda Bukit = desain original.
- Pura utuh dan tenang: tidak ada bangunan pemain, iklan, atau efek komedi di/menempel pura; pasang tag `NoBuild`.
- Kain poleng hanya pada patung penjaga & pohon keramat. Pakaian adat hanya untuk NPC, dipakai lengkap.
- Ogoh-ogoh: makhluk fiktif original. NPC preman/penghuni: tidak menggambarkan suku atau kelompok tertentu.
- Tidak ada logo/merek nyata. Tidak ada free model tanpa review lisensi dan isi script-nya.
- Desain landmark & NPC adat ditandai "perlu review budaya" sebelum rilis.
