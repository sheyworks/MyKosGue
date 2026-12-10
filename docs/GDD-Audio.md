# GDD Audio — Juragan Kos Tycoon (Roblox)

> Sumber kebenaran untuk **musik, ambience, SFX**. Mekanik: `docs/GDD-Mekanik.md` · Visual: `docs/GDD-Visual.md` · Peta & event budaya: `docs/PRD-Peta-Bali.md`. Aturan kode audio ada di `AGENTS-audio.md`.

## Arah audio & pilar

Arah: **chill pop tropis + instrumen Bali** — groove lo-fi santai dihiasi bilah rindik bambu, metalofon bergaya gamelan, suling, dan kendang. Musik menemani sesi panjang tanpa melelahkan; SFX memberi rasa puas di setiap transaksi.

1. **Santai tapi hidup.** Tempo 80–100 BPM, tidak ada melodi yang menuntut perhatian terus-menerus.
2. **Tiap kawasan punya warna bunyi.** Pemain bisa menebak kawasan dengan mata tertutup.
3. **Uang harus terdengar enak.** Ambil sewa, upgrade, dan level up adalah bunyi paling memuaskan di game.
4. **Hening juga bunyi.** Nyepi dan malam hari sengaja sepi; kontras membuat momen ramai terasa lebih ramai.
5. **Semua komposisi original.** Terinspirasi musik Bali, bukan rekaman upacara atau lagu yang sudah ada.

## Musik per kawasan & situasi

Tiap kawasan punya satu tema loop 2–3 menit dengan versi siang & malam (instrumen sama, aransemen lebih tipis di malam). Pindah kawasan = crossfade 3 detik.

| Track | Durasi | Instrumen kunci | Nuansa | Dipakai |
| --- | --- | --- | --- | --- |
| Tema utama "Juragan Dewata" | 1:30 | Rindik, bass, drum ringan, suling | Ceria, penuh harapan | Menu, bandara, onboarding |
| Denpasar | 2:30 | Metalofon, gitar elektrik clean, kendang | Sibuk, urban | Kawasan Denpasar |
| Kuta | 2:30 | Ukulele/gitar akustik, rindik, shaker | Pantai, santai | Kawasan Kuta |
| Canggu | 2:30 | Synth lo-fi, rindik, beat chill | Hip, kafe | Kawasan Canggu |
| Ubud | 3:00 | Suling, gender bergaya gamelan, pad lembut | Teduh, meditatif | Kawasan Ubud |
| Jimbaran | 2:30 | Bass hangat, metalofon, angin | Terbuka, bukit | Kawasan Jimbaran |
| Mode Denah | 1:30 | Versi tipis tema kawasan, tanpa drum | Fokus | Saat Mode Denah aktif |
| Tutup buku | 0:20 | Stinger naik (untung) / turun (rugi) | Dramatis singkat | Laporan bulanan |
| Level up | 0:06 | Gong kecil + chord mayor | Perayaan | Naik level |
| Malam pengerupukan | 2:00 | Bale ganjur bergaya (kendang, cengceng, gong) | Riuh, festival | Saat parade ogoh-ogoh lewat |
| Galungan | 2:00 | Tema kawasan + lonceng & suling | Hangat, meriah | 10 hari Galungan |

## Ambience

Lapisan 3D (diletakkan di dunia) dan lapisan 2D datar per kawasan, berganti mengikuti waktu in-game.

| Kawasan / tempat | Siang | Malam |
| --- | --- | --- |
| Denpasar | Lalu lintas skuter, klakson jauh, pedagang | Jangkrik, motor sesekali, TV dari kos |
| Kuta | Ombak, angin, ramai pantai | Ombak, musik bar samar dari jauh |
| Canggu | Ombak jauh, kafe, skuter | Katak sawah, angin |
| Ubud | Burung, air sawah, angin di daun | Jangkrik, katak, tokek |
| Jimbaran | Angin bukit, ombak bawah tebing | Angin, serangga |
| Pasar Rakyat | Tawar-menawar (gumaman), kantong plastik | Tutup (sepi) |
| Hutan Wanara | Monyet bersahut, daun | Serangga, monyet sesekali |
| Bandara | Pengumuman bergumam, pesawat lepas landas | Sama, lebih sepi |
| Hujan (global) | Hujan deras di atap seng/genteng + guntur jauh | Sama |

## SFX gameplay & UI

SFX dibagi per SoundGroup. Bunyi yang sering diputar punya 3 variasi dan pitch acak ±15%.

| Kategori | Bunyi | Variasi | Catatan |
| --- | --- | --- | --- |
| Uang | Ambil sewa (koin bergemerincing, makin banyak makin panjang) | 3 | Bunyi terpenting di game |
| Uang | Bayar / beli | 2 | Lebih pendek dari ambil sewa |
| Bangun | Upgrade fasilitas (pop + kilau) | 3 | Pitch naik sesuai level fasilitas |
| Bangun | Lantai baru (palu, gergaji, rangka bambu) | 1 | 3 detik |
| Bangun | Usaha selesai dibangun (lonceng + kerumunan kecil) | 1 | |
| Penghuni | Penghuni masuk (koper diseret + pintu) | 2 | |
| Penghuni | Penghuni keluar dengan kesal (pintu dibanting) | 2 | |
| Penghuni | Tagih halus / tegas / keras (ketukan pintu makin keras) | 3 | |
| Event | Kartu event muncul (gong kecil + kertas) | 1 | |
| Event | Pilihan positif / netral / negatif | 3 | Tanda efek tanpa harus membaca |
| Jelajah | Stempel Paspor Dewata (cap stempel) | 1 | |
| Jelajah | Skuter (starter, mesin loop, klakson) | 3 | Mesin loop di-pitch sesuai kecepatan |
| Mode Denah | Masuk / keluar (whoosh atap terangkat) | 2 | |
| Mode Denah | Ganti lantai (klik kayu) | 1 | |
| UI | Tombol tekan, buka/tutup panel, tab, notifikasi lonceng | 5 | Pendek ≤ 0,2 detik |
| UI | Error / tidak cukup uang | 1 | Lembut, tidak menyakitkan |

## Suara NPC

Tanpa voice acting kata per kata. NPC bergumam dengan suara pendek bernada (gaya "bahasa gumam") berintonasi Indonesia, plus beberapa seruan nyata yang singkat.

| Jenis | Isi | Jumlah klip |
| --- | --- | --- |
| Gumam ngobrol | Netral, senang, kesal, ragu | 4 emosi × 3 suara (anak muda, dewasa, tua) × 2 gender |
| Seruan | "Bu kos!" / "Pak kos!", "Aduh!", "Makasih!", "Sabar ya" | 8 |
| Pedagang pasar | Teriakan menawarkan barang (gumam) | 3 |
| Monyet | Pekikan, cekikikan saat mencuri | 4 |
| Kerumunan | Pantai, pasar, parade | 3 loop |

Gelembung chat penghuni memicu satu gumam pendek sesuai mood. Seruan memakai "Bu kos" atau "Pak kos" sesuai pilihan Mami/Papi pemain.

## Aturan audio dinamis

| Kondisi | Yang terjadi |
| --- | --- |
| Pindah kawasan | Crossfade musik 3 detik ke tema kawasan baru; ambience 2D ikut berganti |
| Siang → malam | Musik pindah ke versi malam di awal bar berikutnya; ambience berganti dalam 5 detik |
| Mode Denah aktif | Musik turun ke versi tipis, ambience dunia −12 dB, SFX kamar tetap penuh |
| Kartu event / tutup buku | Musik ducking −6 dB selama popup terbuka |
| Nyepi | Semua musik & ambience kota mati; hanya angin, jangkrik, dan napas malam. SFX UI tetap ada tapi −6 dB |
| Malam pengerupukan | Musik bale ganjur menguat saat parade dalam radius 150 stud |
| Hujan | Lapisan hujan masuk dalam 3 detik; musik low-pass ringan |
| Kas minus di tutup buku | Stinger rugi + musik turun 1 semitone sampai kas positif lagi (opsional, uji dulu) |

## Mixing & teknis Roblox

**SoundGroup** (masing-masing punya slider volume di Pengaturan):

| Grup | Volume awal | Isi |
| --- | --- | --- |
| Music | 0,5 | Semua track musik |
| Ambience | 0,6 | Lapisan 2D & 3D lingkungan |
| SFX | 0,8 | Gameplay, NPC, skuter |
| UI | 0,7 | Tombol, panel, notifikasi |

**Aturan teknis**

- Semua audio diunggah oleh akun atau grup pemilik game, atau memakai track berlisensi dari Creator Store. Audio milik orang lain bisa tidak berbunyi karena aturan izin audio Roblox.
- Format OGG atau MP3, 44,1 kHz. Loop musik harus seamless (potong di zero crossing, cek di Studio).
- Loudness target: musik −16 LUFS, SFX puncak −1 dBTP. Uang dan level up boleh paling menonjol.
- Ambience 3D memakai `RollOffMode = InverseTapered`, jarak maks 120 stud; maksimal 12 sumber 3D aktif sekaligus.
- Preload hanya musik kawasan saat ini, tema utama, dan SFX inti lewat `ContentProvider:PreloadAsync`; sisanya dimuat saat dibutuhkan.
- Musik diputar di klien (lokal), bukan dari server, supaya tiap pemain mendengar kawasannya sendiri.
- Sediakan opsi "Matikan musik" yang tersimpan di profil pemain.

## Aset MVP

1. SFX uang, upgrade, penghuni masuk/keluar, tagih, kartu event, UI dasar (± 30 klip).
2. Tema utama + tema Denpasar (siang & malam).
3. Ambience Denpasar siang/malam + hujan.
4. Stinger tutup buku untung/rugi + level up.
5. Gumam NPC 4 emosi + seruan "Bu kos!"/"Pak kos!".
6. Tema 4 kawasan lain + ambience-nya.
7. Skuter, Mode Denah, stempel Paspor Dewata.
8. Event budaya: musik pengerupukan, Galungan, suasana Nyepi.

Item 1–5 wajib ada di playtest core loop (minggu 3–4); item 6–8 sebelum rilis MVP.

## Kepekaan budaya & lisensi

- **Komposisi original saja.** Jangan memakai rekaman upacara nyata, gending sakral pura, atau kidung keagamaan. Instrumen dan tangga nada Bali boleh dipakai sebagai warna dalam komposisi baru.
- Area pura tidak memakai musik latar game; hanya ambience alami (angin, air, burung) supaya terasa hormat.
- Gong dan bunyi gamelan dipakai untuk momen perayaan (level up, event), bukan untuk bunyi gagal, ejekan, atau lelucon.
- Seruan NPC tidak meniru logat secara mengejek.
- Semua aset audio harus jelas haknya: dibuat sendiri, dipesan dengan kontrak yang menyerahkan hak pakai, atau berlisensi dari Creator Store. Catat sumber setiap file di `assets/audio/CREDITS.md`.
- Musik dan gumam dicek oleh orang Bali atau musisi gamelan sebelum rilis.
