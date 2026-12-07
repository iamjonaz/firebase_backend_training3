-- =====================================================================
--  Migrasi Latihan (b) — Kirim Notifikasi per Prodi
--  Tambah nilai 'prodi' ke ENUM target_type di tabel notifications.
--  Jalankan di phpMyAdmin (tab SQL, database kampus_notif) atau terminal:
--      C:\xampp\mysql\bin\mysql.exe -u root kampus_notif < migration_prodi.sql
-- =====================================================================
USE kampus_notif;

ALTER TABLE notifications
    MODIFY target_type ENUM('user', 'all', 'topic', 'prodi') NOT NULL;
