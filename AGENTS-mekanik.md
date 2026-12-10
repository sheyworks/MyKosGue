# AGENTS-mekanik.md — Logika game, data & sistem

Untuk tugas: ekonomi, penghuni, event, level, kawasan, plot, Mode Denah (kamera & interaksi), navigasi,
save data, monetisasi, UI flow. Baca `AGENTS.md` dulu.
Sumber desain: **GDD Mekanik** (sumber kebenaran mekanik) dan **PRD Peta Kota Bali & Mode Denah**.

## Struktur kode

```
src/shared/
  Config/
    Economy.luau        -- harga, gaji, pajak, pinjaman, waktu in-game (1 hari = 30 dtk)
    Facilities.luau     -- fasilitas kamar & bersama
    Businesses.luau     -- 8 usaha MVP
    Levels.luau         -- kurva XP (80 × n^1.5), gelar, syarat, unlock
    Districts.luau      -- 5 kawasan: pengali sewa/lahan, campuran penghuni, usaha laris, risiko
    Plots.luau          -- 10 plot: id, kawasan, CFrame asal
    Landmarks.luau      -- 10 landmark: id, posisi, radius stempel, halte terdekat
    Calendar.luau       -- 12 bulan: musim, Nyepi, Galungan, musim turis, panen
    Events/             -- event kartu (data saja), satu file per kelompok
    Tenants.luau        -- pekerjaan, sifat, rentang budget
    Products.luau       -- ID Developer Product & Game Pass
  Types.luau            -- PlayerData, Room, Tenant, District, ...
  Formulas.luau         -- fungsi murni: harga pasar, XP, pajak, pemasukan usaha
  Net.luau              -- definisi Remote
src/server/Services/
  DataService           -- ProfileStore, load/save, migrasi
  PlotService           -- assign plot sesuai kawasan profil, spawn gedung
  TimeService           -- jam, hari, bulan, musim, kalender budaya
  TenantService         -- calon, penghuni, mood, hutang
  EconomyService        -- sewa, tutup buku, pinjaman, pajak, sita aset
  BuildService          -- fasilitas, lantai, gedung, usaha, lahan
  EventService          -- pilih & selesaikan event (termasuk event khas kawasan)
  LevelService          -- XP, level up, syarat
  PassportService       -- stempel Paspor Dewata
  TravelService         -- halte bus & teleport "Kunjungi"
  ShopService           -- ProcessReceipt, Game Pass
  OfflineService        -- progres offline
src/client/Controllers/
  DenahController       -- kamera Mode Denah & Mode Kota, pemilih lantai, overlay, tap kamar
  ScooterController     -- panggil & kendarai skuter
  InteractionController -- ProximityPrompt (kotak sewa, kamar, NPC)
```

## Aturan arsitektur

1. Client hanya mengirim niat (`RequestUpgrade(roomId, facility)`); server memvalidasi biaya, level, kepemilikan plot, dan jarak.
2. **Cek jarak:** aksi di dunia = jarak ke objek; aksi dari Mode Denah = karakter ≤ 80 stud dari plot sendiri. Plot orang lain = lihat saja.
3. Aksi dari Mode Denah memakai remote yang sama dengan aksi di dunia (jangan bikin remote duplikat).
4. Semua rumus di `Formulas.luau` murni dan ber-unit-test. Pengali kawasan dan musim diterapkan di sana, urutannya:
   `dasar × okupansi × reputasi × musim × kawasan`.
5. Event = data. Event khas kawasan memakai `requires.district`. Event budaya diatur `Calendar.luau`, bukan di-hardcode.
   **Pura tidak boleh jadi lokasi event negatif.**
6. Satu sumber waktu: `TimeService`. Saat Nyepi: tidak ada event, tidak ada calon baru, skuter tidak bisa dipanggil, sewa tetap masuk.
7. Remote: didefinisikan di `Net.luau`, validasi tipe argumen di server, rate limit default 10 panggilan/detik per remote.

## Plot & kawasan

- Kawasan disimpan di profil (`district`), dipilih sekali saat onboarding.
- `PlotService` memberi plot kosong di kawasan pemain. Kalau kedua plot kawasan penuh (jarang, 10 plot / 8 pemain),
  tawarkan plot cadangan di kawasan lain dengan konfirmasi; modifier ekonomi tetap mengikuti kawasan profil.
- Lahan usaha tidak bisa dibeli di area pura dan sawah subak (cek tag `NoBuild`).

## Mode Denah (sisi kode)

- `Camera.CameraType = Scriptable`; pitch 55–90° (default 65°), yaw bebas, zoom 40–220 stud, geser dibatasi plot + 16 stud.
  Zoom > 220 → Mode Kota (tinggi 900 stud).
- Sembunyikan atap & lantai atas dengan `LocalTransparencyModifier` pada instance ber-tag `Roof` / `Floor_N` (CollectionService).
- Pilih kamar: raycast ke `RoomHitbox`. Overlay: set warna `RoomTint` di klien dari status yang direplikasi server.
- Kunci gerakan karakter dengan meng-anchor `HumanoidRootPart` di klien selama mode aktif (ContextActionService sedang dipensiunkan Roblox); tutup otomatis saat mati/teleport.
- Kontrol: HP (seret = geser, cubit = zoom, 2 jari = putar), PC (klik kanan seret = putar, scroll = zoom, WASD = geser, M = toggle).

## Data & save

- ProfileStore + session lock; autosave 60 detik, `PlayerRemoving`, `BindToClose`.
- Field profil baru dari PRD: `district`, `passportStamps`. Setiap perubahan skema: naikkan `version` + fungsi migrasi + test migrasi.
- Uang = integer Rupiah. Leaderboard: OrderedDataStore total aset; kenaikan > 10× dalam 1 jam ditahan.
- Nama kos lewat `TextService:FilterStringAsync`.

## Monetisasi

- `ProcessReceipt` idempoten (simpan `PurchaseId`), `PurchaseGranted` hanya setelah data tersimpan.
- ID produk hanya di `Config/Products.luau`. Fitur inti tidak dikunci Robux.

## Testing

- Unit test: semua `Formulas.luau`, setiap migrasi, pengali kawasan.
- Simulasi 12 bulan **per kawasan** dengan profil awal: tidak ada NaN/error; selisih total aset antar-kawasan
  setelah 12 bulan ≤ 15% (indikator keseimbangan); pemain pasif wajar capai Lv10 dalam ± 2 jam.
- Uji Mode Denah: temukan kamar nunggak ≤ 15 detik di playtest.

## Scope MVP

- Kota Dewata greybox → final: 5 kawasan, 10 plot, cincin jalan, halte, skuter.
- Mode Denah + Mode Kota, overlay Status (Mood/Sewa/Kebersihan menyusul).
- 1 gedung sampai 4 lantai, Lv1–20, fasilitas kasur/lemari/meja/AC/kamar mandi (Lv0–5).
- Staf: cleaning service, penjaga kos, satpam; WiFi; brosur.
- 8 usaha, 20 event (termasuk event khas kawasan), mood, tagih hutang, chat.
- Tutup buku, pinjaman bank & pinjol, sita aset (minus 3 bulan).
- Onboarding bandara, Paspor Dewata, Nyepi & Galungan, musim, progres offline, leaderboard, monetisasi dasar.

**Belum:** gedung 2–3, apartemen, perumahan keluarga, aset besar (hotel tepi danau), pajak (Lv35), rebirth, pindah kawasan.
