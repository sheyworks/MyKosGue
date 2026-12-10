# AGENTS-audio.md — Musik, ambience, SFX & suara NPC

Untuk tugas: memasang & mengatur audio, AudioController, SoundGroup, audio dinamis, daftar aset audio.
Baca `AGENTS.md` dulu. Sumber desain: **GDD Audio**.

## Arah

Chill pop tropis + instrumen Bali (rindik bambu, metalofon bergaya gamelan, suling, kendang).
Tempo 80–100 BPM. Uang harus terdengar paling memuaskan. Hening (Nyepi, malam) itu disengaja.

## Struktur

```
assets/audio/
  music/<track>.ogg         -- tema utama, 5 kawasan (siang & malam), denah, stinger, event budaya
  ambience/<kawasan>_<siang|malam>.ogg
  sfx/<kategori>/<nama>_<n>.ogg
  npc/<emosi>_<suara>_<n>.ogg
  CREDITS.md                -- sumber & lisensi SETIAP file (wajib)
src/shared/AudioIds.luau    -- satu-satunya tempat rbxassetid audio
src/client/Controllers/AudioController.luau
```

## Aturan teknis

1. **Semua ID audio hanya di `AudioIds.luau`.** Jangan menulis `rbxassetid://` di tempat lain.
2. Audio diputar di **klien**: musik & ambience lokal per pemain (tiap pemain mendengar kawasannya sendiri).
   Server hanya mengirim kejadian (mis. "ambil sewa sukses"), klien memilih bunyinya.
3. SoundGroup: `Music` 0,5 · `Ambience` 0,6 · `SFX` 0,8 · `UI` 0,7. Setiap Sound wajib punya `SoundGroup`.
   Slider volume & "Matikan musik" disimpan di profil pemain.
4. Bunyi yang sering diputar (koin, upgrade, ketukan pintu) punya 3 variasi + pitch acak ±5%.
5. Ambience 3D: `RollOffMode = InverseTapered`, `RollOffMaxDistance` ≤ 120, maks 12 sumber 3D aktif.
6. Preload (`ContentProvider:PreloadAsync`) hanya: musik kawasan saat ini, tema utama, SFX inti. Sisanya on-demand.
7. Hentikan & `Destroy()` Sound sekali pakai setelah selesai; jangan menumpuk instance Sound (cegah memory leak).
8. Loudness: musik −16 LUFS, SFX puncak −1 dBTP. Loop musik harus seamless.

## Aturan audio dinamis (implementasi di AudioController)

| Kondisi | Aksi |
| --- | --- |
| Pindah kawasan | Crossfade musik 3 detik, ganti ambience 2D |
| Siang ↔ malam (dari TimeService) | Ganti ke versi malam/siang di awal bar berikutnya; ambience dalam 5 detik |
| Mode Denah aktif | Musik versi tipis, Ambience −12 dB |
| Kartu event / tutup buku terbuka | Musik ducking −6 dB |
| Nyepi | Musik & ambience kota mati; hanya angin & jangkrik; UI −6 dB |
| Parade pengerupukan dalam 150 stud | Musik bale ganjur menguat |
| Hujan | Lapisan hujan masuk 3 detik + low-pass ringan di musik |

## Lisensi & budaya (wajib)

- Hanya audio yang diunggah akun/grup pemilik game, dipesan dengan kontrak hak pakai, atau track berlisensi dari Creator Store.
  Jangan memakai audio publik milik orang lain — bisa tidak berbunyi di experience kita karena aturan izin audio Roblox, dan bermasalah lisensi.
- Setiap file baru wajib dicatat di `CREDITS.md` (judul, pembuat, sumber, lisensi, tanggal).
- **Komposisi original saja.** Tidak memakai rekaman upacara nyata, gending sakral, atau kidung keagamaan.
- Area pura tanpa musik latar game; hanya ambience alami.
- Gong/gamelan hanya untuk momen perayaan, tidak untuk bunyi gagal, ejekan, atau lelucon.
- Seruan NPC tidak meniru logat secara mengejek. Seruan memakai "Bu kos"/"Pak kos" sesuai pilihan Mami/Papi.
- Musik & gumam NPC ditandai "perlu review budaya" sebelum rilis.

## Prioritas MVP

1. SFX inti (uang, upgrade, penghuni, tagih, kartu event, UI) — wajib untuk playtest core loop.
2. Tema utama + tema Denpasar (siang & malam), ambience Denpasar + hujan.
3. Stinger tutup buku & level up, gumam NPC 4 emosi.
4. Tema & ambience 4 kawasan lain, skuter, Mode Denah, stempel.
5. Audio event budaya: pengerupukan, Galungan, suasana Nyepi.
