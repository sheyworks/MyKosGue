# AGENTS.md — Juragan Kos Tycoon (Roblox)

File utama untuk AI coding agent (Claude Code, Codex, Cursor, dll.) di repo ini.
Baca file ini dulu, **lalu baca file khusus sesuai jenis tugas**:

| Jenis tugas | Baca juga | Sumber desain |
| --- | --- | --- |
| Logika game, data, remote, ekonomi, kamera Mode Denah, UI flow | `AGENTS-mekanik.md` | `docs/GDD-Mekanik.md` + `docs/PRD-Peta-Bali.md` |
| Model 3D, peta, landmark, material, lighting, UI tampilan, VFX | `AGENTS-visual.md` | `docs/GDD-Visual.md` + `docs/PRD-Peta-Bali.md` |
| Musik, ambience, SFX, suara NPC, SoundGroup | `AGENTS-audio.md` | `docs/GDD-Audio.md` |

Dokumen desain lengkap ada di folder `docs/`. Baca bagian yang relevan saja, jangan seluruh file kalau tidak perlu.
Saat bekerja lewat Roblox Studio MCP: cek dulu isi place (Explorer) sebelum membuat instance baru, dan pakai nama/tag/atribut persis seperti di `AGENTS-visual.md`.

Kalau tugas menyentuh lebih dari satu bidang (mis. efek level up = mekanik + VFX + SFX), baca semua file yang relevan.
Kalau kode dan dokumen desain bertentangan, **tanya dulu** — jangan menebak.

## Ringkasan game

Tycoon kos-kosan multiplayer di **Kota Dewata**, peta kota bergaya Bali (2.048 × 2.048 stud).
5 kawasan (Denpasar, Kuta, Canggu, Ubud, Jimbaran) × 2 plot = 10 plot; maksimal 8 pemain per server.
Pemain memilih kawasan sekali, membangun kos, menerima penghuni NPC, menagih sewa, menghadapi event kartu,
tutup buku tiap tanggal 1, lalu ekspansi ke usaha, lantai, dan gedung.
Kos bisa dilihat dari atas lewat **Mode Denah** (top-down 3D, atap & lantai atas disembunyikan).
Terinspirasi mekanik Papi Kos Simulator (MAHBAR). Nama, art, dan teks mereka **tidak boleh** dipakai.

## Stack & tooling (semua bidang)

- Luau `--!strict` di setiap file baru. Rojo untuk sinkronisasi (`default.project.json`), Wally untuk paket.
- Lint & format sebelum selesai: `stylua src/ && selene src/`
- Build: `rojo build -o build/test.rbxl`
- Test: `lune run tests/formulas`, `tests/server`, `tests/layout`, `tests/rules`, `tests/city`, `tests/npc` (Lune menjalankan Luau di luar Studio). Laporan balancing: `lune run tests/balance`.
- Setelah clone: `rokit install` lalu `wally install` (ProfileStore ada di `ServerPackages/`, tidak di-commit).
- Jangan menambah dependensi baru tanpa alasan tertulis di commit/PR.

## Struktur repo (ringkas)

```
src/shared/      -- Config (angka & data), Types, Formulas, Net, Palette, AudioIds
src/server/      -- Services (lihat AGENTS-mekanik.md)
src/client/      -- Controllers, UI, kamera, audio lokal
assets/models/   -- .rbxm kit gedung, landmark, NPC (lihat AGENTS-visual.md)
assets/audio/    -- sumber audio + CREDITS.md (lihat AGENTS-audio.md)
docs/            -- GDD Mekanik, GDD Visual, GDD Audio, PRD Peta Bali (sumber desain)
tests/
```

## Aturan bersama (berlaku untuk semua bidang)

1. **Server otoritatif.** Uang, XP, mood, hasil event, dan kepemilikan plot hanya diubah di server.
2. **Data terpisah dari logika.** Angka balancing, warna, dan ID aset hanya di `src/shared/Config/*`, `Palette.luau`, `AudioIds.luau`.
3. **Mobile-first.** Target FPS ≥ 30 di HP low-end, memori klien < 1.000 MB. Uji di emulator perangkat Studio.
4. **Orisinal.** Tidak menyalin teks, nama, model, gambar, atau audio dari game lain, termasuk Papi Kos.
   Tidak memakai logo atau merek nyata (bandara, maskapai, hotel, ojol).
5. **Hormat budaya Bali.** Pura tidak bisa dimasuki, dirusak, dibangun di atasnya, atau jadi lokasi lelucon/event negatif.
   Kain poleng, pakaian adat, canang sari, ogoh-ogoh, dan gamelan diperlakukan sesuai aturan di file khusus.
   Patung Garuda Bukit memakai desain sendiri (bukan replika GWK).
6. **Jangan mengubah angka balancing tanpa diminta** — usulkan di laporan.
7. **Selesai berarti terverifikasi:** lint, test, dan build lulus; laporkan hasilnya, jangan hanya mengklaim.

## Laporan akhir setiap tugas

- Apa yang berubah (file & sistem).
- Angka Config / warna / ID aset apa yang disentuh.
- Hasil lint, test, build.
- Apa yang belum selesai atau perlu keputusan manusia.
