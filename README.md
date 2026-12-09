# TELKOM AKSES INTERNSHIP - Website Absensi

Website absensi peserta magang **TELKOM AKSES**. Frontend memakai **Bootstrap 5**
dan JavaScript modular tanpa build tool. Data disimpan di database PostgreSQL
dan foto absensi di storage cloud. Login memakai username + password biasa,
tanpa email dan tanpa auth pihak ketiga.

Seluruh website berada langsung di **root project** (tidak ada folder `website`,
`WEB`, `supabase_web`, atau `gas_push_telkom`). Versi Google Apps Script sudah
tidak dipakai.

## Struktur folder

```
/
  index.html                halaman utama
  sw.js                     service worker PWA (cache aset + offline)
  server.js                 server statis lokal
  run.bat                   jalankan website sekali klik
  migrate.bat               install + migrasi + seed + pemeriksaan
  doctor.bat                pemeriksaan sistem
  package.json
  .env                      kredensial asli (jangan di-commit)
  .env.example              contoh kredensial
  assets/
    css/styles.css
    favicon.ico             ikon tab browser (multi-size)
    favicon-32.png          ikon tab browser 32 px
    favicon-192.png         ikon PWA 192 px
    favicon-512.png         ikon PWA 512 px
    apple-touch-icon.png    ikon iOS 180 px
    site.webmanifest        metadata nama dan ikon PWA
    logo.png                logo Telkom Akses (login, sidebar, error config)
    js/
      config.js             URL + publishable key aplikasi
      app.js                entry point: sesi, dashboard, auto-refresh
      core/
        config.js           pembacaan konfigurasi
        session.js          simpan/baca/hapus token
        store.js            state aplikasi
        api.js              klien API, RPC, penanganan error
      lib/
        dom.js              escape HTML, toast, modal, tombol sibuk
        format.js           tanggal, jam, status, akun aktif
        render.js           potongan tampilan bersama
        avatar.js           emoji/warna avatar dan render inisial
        action-menu.js      menu titik-tiga untuk aksi tabel
        pagination.js       helper pembagian halaman tabel
        achievements.js     ringkasan dan lencana kehadiran peserta + aktivitas admin
        theme.js            mode terang/gelap + preferensi sistem
        charts.js           grafik batang dan proporsi berbasis CSS
        garden.js           tahap kebun, durasi, countdown, unlock plot
      services/
        photo.js            kamera, kompresi, upload, hapus foto
        location.js         GPS dan tampilan lokasi
        geofence.js         validasi radius dan akurasi GPS
        export.js           export Excel + foto tertanam
        offline-queue.js    antrean absensi offline (IndexedDB)
        pdf.js              laporan PDF lewat dialog cetak browser
      views/
        login.js            halaman login
        admin.js            entry dashboard admin
        admin/
          dashboard.js      statistik, insight, daftar absensi
          users.js          modal peserta, profil magang, filter
          settings.js       pengaturan dan export
          approvals.js      persetujuan izin dan koreksi absensi
          logs.js           log audit dengan filter dan PDF
        intern.js           dashboard intern dan absensi
        leaves.js           pengajuan izin/sakit/cuti dan koreksi
        announcements.js    pengumuman & agenda admin/peserta
        analytics.js        analitik tren kehadiran
        leaderboard.js      peringkat kehadiran admin dan peserta
        farm.js             kebun: tanam, rawat, panen, curi, dan level
        suggestions.js      kotak saran admin dan peserta
        account.js          profil, avatar, pencapaian, password
        guide.js            halaman panduan penggunaan
  scripts/
    db.js                   koneksi PostgreSQL + retry
    migrate.js              runner migrasi otomatis
    seed.js                 seed akun awal
    doctor.js               cek database, bucket, RPC, login
  supabase/
    migrations/
      0001_schema.sql
      0002_admin_accounts.sql
      0003_simple_users.sql
      0004_security_cleanup.sql
      0005_interns.sql      akun peserta magang
      0006_attendance_edit_and_checkout_limit.sql
      0007_allow_admin_clear_check_in.sql
      0008_count_only_actual_check_ins.sql
      0009_self_service_account.sql
      0010_avatar_personalization.sql
      0011_suggestion_box.sql
      0012_geofence_attendance.sql
      0013_attendance_leaderboard.sql
      0014_leave_correction_announcement.sql
      0015_admin_achievements.sql
      0016_garden_leaderboard.sql
      0017_garden_leaderboard_weekend_fix.sql
      0018_farm_system.sql
      0019_farm_leaderboard.sql
      0020_farm_steal.sql
      0021_weekday_only_attendance.sql
    ```

### Aturan modularisasi

- `app.js` hanya mengatur alur: login, dashboard, auto-refresh, logout.
- Tampilan per halaman ada di `views/`.
- Logika yang dipakai ulang (kamera, GPS, Excel) ada di `services/`.
- Helper kecil ada di `lib/`; konfigurasi, sesi, state, dan API ada di `core/`.
- Tambah fitur baru dengan membuat modul baru lalu impor dari `app.js` atau view
  terkait. Jangan menaruh seluruh logika di satu file.
- Frontend memakai ES module (`<script type="module">`), jadi harus dibuka lewat
  HTTP (`npm run dev`), bukan `file://`.

## Prasyarat

- Node.js 18 atau lebih baru.
- Akses internet ke endpoint database/API aplikasi.
- Koneksi database langsung mungkin membutuhkan IPv6. Jika jaringan tidak mendukungnya,
  gunakan **Session Pooler** dari dashboard database (lihat Troubleshooting).

## 1. Environment

File **`.env`** (bukan `.env.local`) cukup berisi konfigurasi aplikasi:

```
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
SUPABASE_SECRET_KEY=sb_secret_...
DATABASE_URL=postgresql://postgres:<password-ter-encode>@db.<project-ref>.supabase.co:5432/postgres
```

- `SUPABASE_SECRET_KEY` hanya untuk server. Jangan pernah memasukkannya ke
  `assets/js/config.js` atau file yang di-deploy ke browser.
- Password pada `DATABASE_URL` harus di-URL-encode. Variabel `PGHOST`,
  `PGPORT`, `PGUSER`, `PGPASSWORD`, dan `PGDATABASE` hanya diperlukan jika
  memilih konfigurasi koneksi terpisah sebagai pengganti `DATABASE_URL`.
- Port server lokal default ke `5500`; variabel `PORT` hanya opsional.
- Kredensial seed dan login test tidak perlu ditaruh di `.env`.

## 2. Install dependency

```bash
npm install
```

Dependency hanya `pg` dan `dotenv`. Frontend memakai CDN, tanpa build tool.

## 3. Migrasi database

```bash
npm run migrate
npm run migrate:status
```

Migrasi berjalan berurutan, dihitung checksum SHA-256, dan dijalankan dalam
transaksi. File yang sudah sama dilewati (`SKIP`). Untuk perubahan skema baru,
buat file di `supabase/migrations/` dengan nomor berikutnya; jangan mengedit
migrasi yang sudah dipakai di production.

Migrasi `0006_attendance_edit_and_checkout_limit.sql` menambahkan batas jam
pulang dengan nilai awal `17:00`, validasi pulang di database, dan RPC admin
untuk mengoreksi status serta jam masuk/pulang. Terapkan dengan `npm run migrate`,
lalu verifikasi dengan `npm run migrate:status`.
Migrasi `0007_allow_admin_clear_check_in.sql` memungkinkan admin mengosongkan
jam masuk. Jika jam masuk dikosongkan, jam pulang wajib ikut kosong agar catatan
tidak menyatakan intern pulang tanpa memiliki jam masuk.
Migrasi `0008_count_only_actual_check_ins.sql` memastikan catatan tanpa jam
masuk tidak terhitung sebagai hadir pada statistik admin.
Migrasi `0009_self_service_account.sql` menambahkan RPC `app_update_profile`
dan `app_change_password` agar setiap pengguna dapat mengubah nama tampilan dan
mengganti password sendiri. Setelah password berubah, sesi di perangkat lain
otomatis dikeluarkan.
Migrasi `0010_avatar_personalization.sql` menambahkan kolom `avatar_emoji` dan
`avatar_color` pada tabel `users`, RPC `app_update_avatar`, serta memperbarui
`app_bootstrap` dan `app_export_data` agar avatar ikut tersinkron.
Migrasi `0011_suggestion_box.sql` menambahkan tabel `suggestions` dan RPC kotak
saran untuk peserta maupun admin.
Migrasi `0012_geofence_attendance.sql` menyimpan koordinat/akurasi/jarak absensi,
menambahkan setting `max_accuracy_m`, dan menegakkan radius kantor serta akurasi
GPS langsung di RPC absen.
Migrasi `0013_attendance_leaderboard.sql` menambahkan RPC `app_leaderboard` untuk
klasemen kehadiran per bulan atau semua waktu.
Migrasi `0014_leave_correction_announcement.sql` menambahkan tabel `leave_requests`,
`attendance_corrections`, dan `announcements`; kolom profil magang pada `users`;
RPC pengajuan/persetujuan izin dan koreksi, pengumuman, profil magang, serta log
audit terfilter. `app_bootstrap` dan `app_export_data` ikut diperbarui.
Migrasi `0015_admin_achievements.sql` menambahkan RPC `app_admin_achievement_stats`
untuk menghitung statistik pencapaian admin: jumlah peninjauan, persetujuan,
pengumuman yang diterbitkan, aksi, dan hari aktif.
Migrasi `0016_garden_leaderboard.sql` memperbarui RPC `app_leaderboard` menjadi
sistem poin "Kebun Magang": bonus tepat waktu, pulang lengkap, catatan, durasi
kerja, streak hari kerja, dan datang awal. Setiap peserta memiliki level serta
tahap kebun yang berbeda sehingga peringkat tidak lagi seri hanya karena jumlah
kehadiran sama.
Migrasi `0017_garden_leaderboard_weekend_fix.sql` menyempurnakan perhitungan
streak agar absensi pada akhir pekan tetap dihitung dan tidak memutus streak
hari kerja.
Migrasi `0018_farm_system.sql` menambahkan sistem Kebun Magang v2: tabel bibit,
profil kebun, plot, riwayat panen, dan pembagian air/pupuk dari absensi. RPC baru
mengatur tanam, panen, penyiraman, pemupukan, level XP, serta unlock bibit/plot.
Migrasi `0019_farm_leaderboard.sql` memperbarui `app_leaderboard` agar
menampilkan poin kehadiran, poin panen, bonus panen, XP/level kebun, serta total
poin peringkat. Bonus panen dihitung maksimal sebesar poin kehadiran peserta.
Migrasi `0020_farm_steal.sql` menambahkan mekanik curi panen: daftar target,
riwayat pencurian, pengurangan hasil panen pemilik, serta poin curian pada
peringkat. Fitur terbuka di Lv. 3, maksimal 3 kali/hari, 1 kali per peserta, dan
1 kali per plot. Poin curian dibatasi maksimal 5 poin (25% hasil panen).
Migrasi `0021_weekday_only_attendance.sql` menjadikan absensi hanya untuk hari
kerja Senin-Jumat: absen masuk/pulang ditolak pada Sabtu/Minggu, statistik
"hari ini" dan "belum absen" tidak menghitung akhir pekan, dan absensi akhir
pekan tidak dihitung pada leaderboard/streak. Data akhir pekan lama tetap
tersimpan.

Migrasi `0022_admin_not_in_attendance.sql` memisahkan role admin dari data
peserta magang: admin tidak bisa absensi (check-in/check-out ditolak), data
absensi admin tidak muncul di rekap peserta, statistik kehadiran hanya
menghitung peserta, dan leaderboard hanya untuk peserta magang. Admin tetap
bisa melihat semua akun (termasuk admin lain) untuk keperluan manajemen,
approved/absensi peserta, dan export Excel.
Migrasi `0025_intern_attendance_policies.sql` menambahkan aturan absensi per
intern: admin dapat mematikan pembatasan radius kantor untuk intern yang bertugas
di luar daerah, serta mengaktifkan Sabtu dan/atau Minggu sebagai hari kerja.
Secara default radius tetap diwajibkan dan akhir pekan tetap libur. Aturan ini
diatur melalui **Peserta > Edit > Jadwal dan lokasi absensi**, lalu ditegakkan
oleh database serta dipakai untuk status absensi dan statistik hari ini.
Jika koneksi dari komputer tidak tersedia, buka SQL Editor di dashboard database,
lalu jalankan isi file migrasi terbaru yang belum diterapkan secara berurutan.
Setelah itu muat ulang aplikasi agar RPC baru terdeteksi.

`0005_interns.sql` menambahkan akun peserta magang:

| Username | Password  | Nama lengkap        |
|----------|-----------|---------------------|
| nayla    | nayla123  | Nayla Rehanna       |
| cut      | cut123    | Cut Mauliza Putri   |
| nadya    | nadya123  | Nadya Gustiyani     |
| nur      | nur123    | Nur Aini Hasanah    |
| gina     | gina123   | Gina Azarifa Ane    |
| lucy     | lucy123   | Lucy Renata         |

Akun admin dan intern awal:

| Username | Password | Role   |
|----------|----------|--------|
| dhea     | dhea123  | admin  |
| jimmy    | jimmy123 | intern |

**Aturan akun peserta:** username = nama depan (huruf kecil), password = nama
depan + `123`, contoh `nayla` / `nayla123`. Password disimpan sebagai hash
bcrypt, bukan teks biasa, sehingga tidak bisa dibaca kembali dari database.

## 4. Seed akun

```bash
npm run seed
```

Seed bersifat idempotent:

- Username yang belum ada akan dibuat dengan password bcrypt.
- Username yang sudah ada akan diperbarui nama, role, dan status aktifnya.
- Password tidak direset kecuali `SEED_RESET_PASSWORDS=true`.

## 5. Pemeriksaan sistem

```bash
npm run doctor
```

Yang diperiksa: koneksi PostgreSQL, tabel utama, bucket `attendance-photos`,
RPC penting (`app_login`, `app_bootstrap`, `app_check_in`, `app_check_out`,
`app_leaderboard`, `admin_reset_password`, `app_update_profile`,
`app_change_password`, `app_update_avatar`, `app_admin_achievement_stats`), kolom password/login/avatar,
kolom geofence absensi, setting akurasi GPS, daftar akun, serta uji login memakai
`CHECK_LOGIN_*`. Status akhir harus `STATUS : OK`.

## 6. Menjalankan website

```bash
.\run.bat
```

atau:

```bash
npm run dev
```

Buka `http://localhost:5500`. Jangan membuka `index.html` lewat `file://` jika
ingin memakai kamera dan GPS; browser hanya mengizinkan keduanya pada
`localhost` atau HTTPS.

Alur pemakaian:

1. Login dengan username dan password.
2. Admin melihat statistik, insight kehadiran, daftar absensi berpaginasi,
   peringkat peserta, daftar peserta dengan modal tambah/edit, pengaturan, dan
   export Excel berisi foto.
3. Intern melihat status hari ini, form absen masuk/pulang, GPS, selfie, insight
   kehadiran bulanan, riwayat pribadi, peringkat, dan lencana pencapaian.
4. Semua pengguna dapat membuka menu **Akun** untuk mengubah nama, avatar, dan
   password sendiri.

Token sesi disimpan di `localStorage` dan berlaku 12 jam. Setiap RPC mengirim
token sebagai `p_token`; server memvalidasinya ke tabel `public.sessions`.

## 7. Tampilan dan notifikasi

- Notifikasi dan konfirmasi memakai **SweetAlert2** dengan animasi ringan.
  Jika CDN tidak tersedia, aplikasi tetap memakai notifikasi dan dialog
  cadangan yang sudah ada.
- Semua tombol aksi menampilkan status sibuk dan hasil akhir berupa toast, agar
  pengguna tahu proses sedang berjalan atau sudah selesai.
- Dashboard memakai sidebar dan header yang konsisten; di HP dan tablet sidebar
  dibuka lewat tombol menu di header, di desktop sidebar tampil permanen.
- Layout mobile-first: tabel beralih menjadi kartu di HP, grid statistik menjadi
  3 kolom di tablet, dan desktop memakai sidebar penuh dengan konten yang
  dibatasi lebarnya.
- Menu **Panduan** memuat langkah penggunaan sesuai peran, Kebun Magang,
  keamanan akun, sinkronisasi, serta solusi untuk kendala GPS, kamera, dan login.

### Panduan singkat peserta

1. Login dengan username dan password yang diberikan admin.
2. Buka **Absen**, izinkan akses GPS, ambil atau unggah foto, lalu tekan
   **Absen Masuk**.
3. Tekan **Absen Pulang** mulai dari jam pulang yang ditetapkan admin (default
   **17:00**, mengikuti zona waktu aplikasi). Sebelum waktunya, tombol
   dinonaktifkan dan server juga menolak permintaan pulang lebih awal.
4. Buka **Riwayat** untuk memeriksa catatan kehadiran milik sendiri dan melihat
   insight ketepatan waktu per bulan, atau **Peringkat** untuk membandingkan poin
   dan level Kebun Magang dengan peserta lain. Halaman **Absen Hari Ini** juga
   menampilkan pengingat kebun beserta stok air/pupuk dan tanaman siap panen.
5. Buka **Kebun** untuk menanam bibit di plot, menyiram dengan air dari absen
   masuk, memberi pupuk dari absen pulang, lalu memanen saat siap. Panen memberi
   Poin Panen dan XP; bibit serta plot baru terbuka saat level naik. Mulai Lv. 3
   Anda bisa mencuri sebagian panen peserta lain (maksimal 3 kali/hari); poin
   curian masuk peringkat dan pemilik tetap bisa panen dengan hasil berkurang.
6. Buka **Kotak Saran** untuk mengirim masukan berkategori dan melihat status
   serta balasan admin.
7. Buka **Akun** untuk mengganti nama, memilih avatar emoji/warna, melihat
   lencana pencapaian, atau mengganti password. Isi password lama, password baru,
   dan konfirmasi; indikator kekuatan password membantu memilih password yang
   aman. Jika lupa password lama, minta admin melakukan reset.

### Panduan singkat admin

Admin adalah pembina/pendamping peserta magang, **bukan peserta itu sendiri**.
Oleh karena itu admin **tidak memiliki fitur absensi** dan tidak muncul di rekap
peserta, statistik kehadiran, maupun leaderboard.

1. Buka **Peserta** lalu tekan **Tambah peserta** untuk membuka modal akun.
   Gunakan pencarian, filter role, dan pagination untuk menemukan akun; tombol
   **Edit** membuka modal yang sama untuk memperbarui data.
2. Buka **Absensi** untuk mencari dan memfilter catatan peserta; gunakan
   **Export** untuk mengunduh laporan Excel dengan foto masuk/pulang tertanam.
3. Buka **Pengaturan** untuk mengatur batas telat masuk, jam mulai absen pulang,
   zona waktu, lokasi/radius kantor, dan akurasi GPS maksimal. Jam pulang default
   **17:00** dan dapat diubah oleh admin.
4. Buka **Peringkat** untuk melihat klasemen Kebun Maggan; gunakan filter bulan
   atau **Semua waktu**. Poin: hadir 10, tepat waktu +5, pulang lengkap +2,
   catatan +1, durasi +1/jam (maks 5), streak +1 s.d. +5, datang awal +3/+2/+1.
   Poin panen dan poin curian peserta menjadi bonus peringkat maksimal sebesar
   poin kehadiran. Curi panen terbuka di Lv. 3 dan dibatasi 3 kali/hari.
5. Buka **Kotak Saran** untuk membaca masukan peserta, membalas, mengubah status,
   atau menghapus saran.
6. Buka **Panduan** kapan saja untuk langkah rinci dan pemecahan masalah.

## 8. Password dan akun

- `public.users.password` berisi hash bcrypt.
- `public.users.password_updated_at` menyimpan waktu terakhir password diubah.
- `public.users.last_login_at` menyimpan waktu login terakhir.
- Setiap pengguna dapat mengganti password sendiri lewat menu **Akun** dengan
  memasukkan password lama. RPC: `app_change_password(p_token,
  p_current_password, p_new_password)`.
- Setelah password berubah, semua sesi lain milik pengguna tersebut dihapus;
  sesi yang sedang dipakai tetap aktif.
- Nama tampilan dapat diubah sendiri lewat menu **Akun**. RPC:
  `app_update_profile(p_token, p_name)`. Username tetap diubah oleh admin.
- Admin dapat mengganti password lewat **Peserta > Reset password** (modal
  password dengan konfirmasi) atau form **Edit**.
- RPC admin: `admin_reset_password(p_token, p_id, p_password)`.
- Semua aksi perubahan password dan profil dicatat di `public.logs`.

## 9. Fitur

- Login username + password tanpa email dan tanpa auth pihak ketiga.
- Sesi otomatis diperiksa ulang; sesi kedaluwarsa diarahkan ke login.
- Dashboard admin:
  - Statistik peserta, hadir, tepat waktu, telat, belum absen.
  - Insight harian: persentase kehadiran, rasio tepat waktu, dan jumlah peserta
    yang belum absen dalam satu kartu ringkas.
  - Filter absensi berdasarkan pencarian, tanggal, dan status; tabel berpaginasi.
  - Edit status kehadiran, jam masuk, jam pulang, serta tambah/ganti/hapus foto
    absen masuk dan pulang; admin boleh mengosongkan jam masuk. Jika jam masuk
    dikosongkan, jam pulang ikut dikosongkan untuk menjaga konsistensi absensi.
    Perubahan dicatat di log.
  - Tambah/edit peserta lewat modal, reset password, aktif/nonaktifkan akun,
    pencarian, filter role, dan pagination daftar peserta. Modal juga mengelola
    profil magang: divisi, mentor, tanggal mulai/selesai, pengecualian radius
    kantor, serta jadwal kerja Sabtu dan Minggu per intern.
  - Persetujuan izin/sakit/cuti dan koreksi absensi dengan catatan admin.
  - Pengumuman dan agenda (info, penting, agenda) dengan status aktif/nonaktif.
  - Analitik tren: kehadiran harian, proporsi tepat waktu, tren enam bulan,
    rekap per peserta, serta ekspor laporan PDF.
  - Log audit dengan filter aksi/pencarian dan ekspor laporan PDF.
  - Hapus satu absensi, hapus seluruh absensi peserta, hapus akun.
  - Pengaturan nama aplikasi, batas telat, jam mulai pulang, zona waktu, kantor,
    radius, dan akurasi GPS maksimal.
  - Peringkat Kebun Magang per bulan atau semua waktu dengan poin hadir, tepat
    waktu, pulang lengkap, catatan, durasi kerja, streak, datang awal, serta
    bonus poin panen dan curian.
  - Kotak saran: ringkasan status, pencarian, filter, balasan admin, dan hapus.
  - Export Excel (Absensi dengan foto tertanam, Akun, Izin, Koreksi, Pengumuman,
    Pengaturan, Log).
- Dashboard intern:
  - Absen masuk dan pulang.
  - Pengingat kebun di halaman absen: tanam, siram, pupuk, panen, stok air/pupuk,
    dan jumlah plot yang perlu dirawat.
  - Absen pulang dikunci sebelum jam yang ditetapkan dan dicek kembali oleh database.
  - Ambil GPS dan tampilkan akurasi.
  - Kamera browser atau upload foto; foto dikompres ke JPEG.
  - Jika koneksi terputus saat absen, data disimpan di IndexedDB dan dikirim
    otomatis saat kembali online.
  - Riwayat absensi pribadi di halaman terpisah dengan pratinjau foto (lightbox).
  - Pengajuan izin, sakit, cuti, dan koreksi absensi dengan riwayat status.
  - Pengumuman dan agenda terbaru dari admin.
  - Insight kehadiran per bulan dan filter bulan pada riwayat.
  - Peringkat Kebun Magang dengan level, tahap tanaman, misi harian, bonus panen,
    dan penanda posisi sendiri.
  - Kebun interaktif: 7 jenis bibit dengan durasi berbeda, hingga 5 plot, level
    XP, air/pupuk dari absensi, panen normal/layu, pembukaan bibit/plot, dan curi
    panen dengan kuota harian serta kabar kebun.
  - Kotak saran dengan kategori, status, dan balasan admin.
- Menu **Akun** untuk semua pengguna:
  - Ringkasan akun: role, status, login terakhir, dan waktu password diubah.
  - Ubah nama tampilan.
  - Avatar emoji + warna yang tampil di sidebar, header, dan daftar peserta.
  - Kartu pencapaian berisi lencana dan streak kehadiran pribadi untuk peserta,
    serta lencana aktivitas peninjauan/pengumuman untuk admin.
  - Ubah password dengan verifikasi password lama, indikator kekuatan, dan
    daftar syarat interaktif; sesi perangkat lain otomatis dikeluarkan.
- Panduan penggunaan bawaan untuk intern dan admin.
- Credit aplikasi tampil di halaman login dan footer dashboard.
- Auto-refresh data setiap 30 detik saat tab aktif.
- Mode gelap/terang tersimpan di perangkat dan mengikuti preferensi sistem.
- PWA: service worker menyimpan aset agar aplikasi tetap terbuka saat offline;
  indikator koneksi dan jumlah absensi yang menunggu sinkron tampil di header.
- Aksesibilitas: skip link, fokus terlihat, label ARIA pada grafik dan tombol aksi.
- Tampilan responsif mobile, tablet, dan desktop dengan tema pink TELKOM AKSES.

## 10. Update data dan kode

- **Skema database**: tambah file migrasi baru lalu `npm run migrate`.
- **Akun seed**: jalankan `npm run seed`; tinjau akun default di
  `scripts/seed.js` sebelum menjalankannya pada database sebenarnya.
- **Frontend**: edit modul terkait di `assets/js/`.
  - Halaman/login: `views/`
  - Kamera/GPS/Excel: `services/`
  - Helper: `lib/`
  - API/sesi/state: `core/`
- **Kredensial**: edit `.env` lalu jalankan ulang perintah database.
- **Publishable key**: edit `assets/js/config.js` dan `.env`.

## 11. Keamanan

- `.env` masuk `.gitignore`; jangan commit file ini.
- `SUPABASE_SECRET_KEY` dan password database tidak boleh ada di frontend.
- RLS aktif di semua tabel. `users` dan `sessions` tidak dapat dibaca langsung
  dari browser; akses hanya lewat RPC `security definer`.
- Semua RPC memvalidasi token sesi. RPC admin memeriksa role admin.
- Bucket foto bersifat publik untuk kemudahan tampilan; path memakai UUID user.
- Segera rotate `SUPABASE_SECRET_KEY` dan password database jika pernah
  terekspos di chat, screenshot, atau repositori.
- Tidak perlu mengaktifkan provider auth pihak ketiga di dashboard.

## 12. Peran Admin vs Peserta

Aplikasi ini memisahkan role **admin** (pembina/pendamping) dan **peserta magang**
(intern) secara ketat:

### Admin (Pembina)

- **Tidak bisa absensi**: tombol check-in/check-out tidak tersedia. Jika admin
  mencoba absensi (misalnya via API atau offline queue), sistem menolak dengan
  pesan "Akun admin tidak dapat melakukan absensi. Admin bukan peserta magang."
- **Tidak muncul di rekap peserta**: data absensi admin tidak tercampur dengan
  data absensi peserta magang di menu Absensi admin.
- **Tidak muncul di statistik kehadiran**: jumlah hadir, tepat waktu, telat,
  dan belum absen hanya dihitung dari absensi peserta magang.
- **Tidak muncul di leaderboard**: peringkat hanya untuk peserta magang.
- **Bisa kelola peserta**: melihat semua akun, menambah/edit/nonaktifkan peserta,
  reset password.
- **Bisa koreksi absensi**: edit status tepat waktu/telat, jam masuk/pulang.
- **Bisa export Excel**: unduh rekap absensi lengkap dengan foto.
- **Bisa atur pengaturan**: jam masuk/pulang, radius GPS, zona waktu.
- **Bisa melihat log audit**: riwayat aktivitas sistem.

### Peserta Magang (Intern)

- **Wajib absensi** setiap hari kerja (Senin-Jumat) dengan GPS dan foto.
- **Hanya melihat absensi sendiri** di riwayat dan rekap pribadi.
- **Terlihat di leaderboard** dan rekap peserta yang dikelola admin.
- **Bisa mengajukan izin/sakit/cuti/koreksi** absensi.
- **Punya fitur Kebun Magang** berbasis kehadiran.

### Pembeda di Backend

- Fungsi `app_check_in` dan `app_check_out` mengecek `v_user.role = 'admin'`
  dan menolak absensi admin.
- Fungsi `app_bootstrap` (untuk admin) memfilter attendance: hanya data
  `u.role = 'intern'` yang ditampilkan di rekap.
- Fungsi `app_bootstrap` stats hanya menghitung absensi peserta.
- Fungsi `app_leaderboard` sudah memfilter `where u.role = 'intern'`.
- RPC admin (`admin_update_attendance`, `app_delete_attendance`) memakai
  `require_admin()` untuk memastikan hanya admin yang bisa melakukan aksi.
- Frontend juga memiliki defense-in-depth: `refreshQueueCount()`,
  `flushOfflineAttendance()`, dan `handleAttendanceSubmit()` mem-bypass
  atau menolak aksi absensi dari admin.

### Jika Admin Ingin Test Fitur Absensi

Buat akun peserta khusus (misalnya "test") melalui menu Peserta, lalu login
dengan akun tersebut untuk mencoba fitur absensi. Jangan menggunakan akun admin
untuk keperluan testing absensi.

## 13. Troubleshooting

### `getaddrinfo ENOTFOUND db.<ref>.supabase.co`

Host database langsung mungkin hanya memiliki record IPv6. Gunakan **Session Pooler**:

1. Buka dashboard database > **Project Settings > Database**.
2. Salin connection string **Session Pooler**.
3. Ganti `DATABASE_URL` dengan connection string **Session Pooler** sesuai project.

Migrator akan mencoba ulang untuk kegagalan sementara. Kesalahan DNS atau
jaringan IPv6 langsung diberi petunjuk tanpa menunggu semua percobaan ulang.
Session Pooler memakai host yang mendukung jaringan IPv4; gunakan string
lengkap yang disalin dari dashboard karena nama host dan user berbeda menurut
region/project.

### Port 5501 sudah dipakai

Jalankan server dengan variabel `PORT` diatur ke angka lain (misalnya `5502`),
lalu jalankan `run.bat` atau `npm run dev`. Jika tidak disetel, port default
adalah `5500`.

### Login gagal / `fetch failed`

- Pastikan `SUPABASE_URL` benar dan project tidak sedang paused.
- Jalankan `npm run migrate:status` dan `npm run doctor`.
- Coba buka endpoint REST API project di browser.
- Jaringan tertentu sempat memblokir sementara Cloudflare; coba lagi.

### Kamera atau GPS tidak muncul

- Jalankan lewat `http://localhost:5501`, bukan `file://`.
- Izinkan kamera/lokasi di browser.
- Untuk deployment, gunakan HTTPS.

### Halaman kosong setelah update

- Pastikan membuka lewat server (`npm run dev`), karena frontend memakai ES
  module.
- Buka konsol browser; kesalahan impor modul akan terlihat di sana.
- Pastikan `assets/js/config.js` berisi URL dan publishable key yang benar.

## 14. Deploy frontend

Konfigurasi [Vercel](./vercel.json) menggunakan preset **Other**, menjalankan
`npm run build`, lalu menerbitkan folder `dist/`. Build hanya menyalin:

```
index.html
assets/
```

Impor repository ke Vercel dengan root directory `/`; pengaturan build dan
output sudah didefinisikan di `vercel.json`. Frontend memakai URL API dan
publishable key dari `assets/js/config.js`, jadi tidak perlu menambahkan
`SUPABASE_SECRET_KEY`, `DATABASE_URL`, atau `PGPASSWORD` ke environment
deployment frontend. Jangan deploy `.env`, `scripts/`, `supabase/`,
`node_modules/`, workbook database, atau file `.bat`.

Untuk platform statis lain, deploy hanya `index.html` dan `assets/`.
