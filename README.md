# Notification API + Web Admin (Python Flask + MySQL)

Backend untuk **Materi 8 (API Fundamental)**, **Materi 9 (Flutter + API)**, dan **Materi 10 (Pengembangan Fitur Web Admin & API)**.
Satu aplikasi Flask yang melayani dua client:

```
 Web Admin (browser) ──fetch + X-API-Key──────────┐
                                                  ▼
                                         Flask  /api/...  ──► MySQL (kampus_notif)
                                                  ▲       └─► FCM ──► HP
 Aplikasi Flutter ──http + Bearer Firebase ID token┘
```

## Struktur Proyek

```
notification_api/
├── app.py              ← titik masuk: daftar blueprint, error handler JSON
├── config.py           ← membaca .env
├── db.py               ← koneksi MySQL (PyMySQL) + query_all / query_one / execute
├── auth.py             ← @require_api_key (web admin) & @require_firebase_user (Flutter)
├── fcm.py              ← kirim ke FCM HTTP v1 (service account)
├── responses.py        ← format JSON seragam {success, message, data}
├── routes/
│   ├── admin_api.py    ← /api/users, /api/devices, /api/notifications, /api/stats,
│   │                     /api/users/<id>/notifications (latihan c)
│   ├── mobile_api.py   ← /api/me/...  (profil, device, kotak masuk)
│   ├── helpers.py      ← validasi profil & fungsi bantu
│   └── web.py          ← halaman HTML web admin
├── templates/          ← send, users, devices, history (data diambil via fetch)
├── static/api.js       ← fungsi api() untuk memanggil API dari browser
├── schema.sql          ← struktur database
├── seed.sql            ← data contoh (opsional)
├── migration_prodi.sql ← latihan (b): tambah 'prodi' ke ENUM target_type
├── screenshot/         ← dokumentasi screenshot hasil pengujian
├── Dockerfile, docker-compose.yml  ← alternatif menjalankan dengan Docker
└── week10_postman_collection.json  ← collection Postman (isi variabel dulu)
```

## Cara Menjalankan

Versi XAMPP (di laptop ini; di materi tertulis Laragon, langkahnya sama — yang
penting MySQL jalan di port 3306).

1. **MySQL**: buka XAMPP Control Panel → *Start* MySQL. Import `schema.sql`, lalu
   `seed.sql` (opsional), lewat phpMyAdmin (tab *Import*), atau terminal:
   ```bat
   C:\xampp\mysql\bin\mysql.exe -u root < schema.sql
   C:\xampp\mysql\bin\mysql.exe -u root < seed.sql
   ```
   Lalu jalankan migrasi latihan (b) di tab SQL phpMyAdmin (database `kampus_notif`):
   ```sql
   ALTER TABLE notifications MODIFY target_type ENUM('user', 'all', 'topic', 'prodi') NOT NULL;
   ```
   Cek: `SELECT COUNT(*) FROM users;` → harus **5**.
2. **Konfigurasi**: salin `.env.example` menjadi `.env`, lalu isi `ADMIN_API_KEY`
   dengan teks acak yang panjang.
3. **Service account**: taruh `service-account.json` di folder ini (dipakai otomatis).
   File ini **jangan di-commit** (sudah ada di `.gitignore`).
4. **Install & jalankan**:
   ```bat
   cd notification_api
   python -m venv venv
   venv\Scripts\activate
   pip install -r requirements.txt
   python app.py
   ```
5. Buka http://localhost:5000, isi **API Key** di kanan atas, lalu klik **Simpan**.

## Daftar Endpoint

| Untuk | Header | Endpoint |
|---|---|---|
| Umum | – | `GET /api/health` |
| Web admin | `X-API-Key` | `GET /api/stats`, `GET/PUT/DELETE /api/users[/<id>]`, `GET /api/users/<id>/notifications`, `GET /api/prodi`, `GET/DELETE /api/devices[/<id>]`, `GET/POST /api/notifications`, `GET /api/notifications/<id>` |
| Aplikasi | `Authorization: Bearer <Firebase ID token>` | `POST /api/me/login`, `GET/PUT /api/me`, `POST/DELETE /api/me/devices`, `GET /api/me/notifications`, `PATCH /api/me/notifications/<id>/read`, `PATCH /api/me/notifications/read-all` |

Rincian tiap endpoint ada di docstring `routes/admin_api.py` dan `routes/mobile_api.py`,
dan contoh request ada di `week10_postman_collection.json`.

> ⚠️ `.env` dan `service-account.json` berisi rahasia. Keduanya sudah ada di `.gitignore`, jadi jangan dibagikan.

## Hasil Pengerjaan & Pengujian Latihan

### 1. Testing Filterisasi Angkatan (Web Data User)

Menambahkan dropdown `<select id="angkatan">` pada halaman **Data User**
(`templates/users.html`) dan mengirimkan parameter query `?angkatan=...` melalui
`loadUsers()` ke endpoint `GET /api/users` untuk menyaring data mahasiswa
berdasarkan tahun angkatan. API-nya sendiri sudah mendukung parameter ini sejak awal.

Pengujian: pilih angkatan **2022** → hanya **Andi Wijaya** dan **Rina Lestari** yang
tampil (Budi & Sari angkatan 2023, Dr. Hendra tanpa angkatan). Cek di tab
**Network** browser: URL mengandung `?angkatan=2022`.

![Testing Filterisasi Angkatan di Web Data User](screenshot/01-filter-angkatan.png)

### 2. Bukti Pengiriman Notifikasi per Prodi & Notifikasi Masuk di Aplikasi

Pengujian pengiriman notifikasi dengan target **Per prodi** (`Sistem Informasi`)
beserta *data payload* tambahan (`kategori=pengumuman`) melalui Web Admin,
serta verifikasi notifikasi yang berhasil diterima pada aplikasi mobile Flutter.

Yang dikerjakan (latihan b):
- Database: `ALTER TABLE notifications MODIFY target_type ENUM('user','all','topic','prodi')`
  (file `migration_prodi.sql`).
- Backend (`routes/admin_api.py`): `target_type` `"prodi"` ditambahkan ke validasi,
  field `prodi` wajib diisi (kosong → 422), penerima diambil dengan
  `SELECT id FROM users WHERE prodi = %s AND is_active = 1`.
- Web (`templates/send.html`): opsi *Per prodi* di `#targetType` + dropdown prodi
  dari `GET /api/prodi`; (`templates/history.html`): label `prodi: ...` di `targetLabel()`.

Hasil Postman: `POST /api/notifications` ke prodi **Sistem Informasi** →
`recipient_count` **2** (Andi & Rina), status **201 Created**.

- **Pengiriman Notifikasi per Prodi & Request `POST /api/notifications` (Web Admin):**

  ![Bukti Kirim Notifikasi per Prodi di Web Admin](screenshot/02-kirim-per-prodi+recipient_count2.png)

- **Detail Notifikasi & Payload Masuk di Aplikasi Flutter:**

  ![Bukti Notifikasi Masuk di Aplikasi Flutter](screenshot/03-notif-di-hp.png)


### 3. Riwayat Notifikasi & Status Push FCM

Halaman **Riwayat Notifikasi** (`templates/history.html`) menampilkan log notifikasi
yang telah dikirim beserta label tujuan per prodi (`prodi: Sistem Informasi`),
status pengiriman **Push FCM** (`ok` / `gagal`), dan jumlah penerima yang telah membaca.

Latihan (c): endpoint baru `GET /api/users/<id>/notifications` mengembalikan
daftar notifikasi yang diterima seorang user beserta status bacanya (JOIN
`notification_recipients` dengan `notifications`, 404 jika user tidak ada).
Hasilnya juga ditampilkan di form **Ubah User** pada halaman Data User.

![Riwayat Notifikasi dan Status Push FCM](screenshot/04-riwayat.png)
