-- Status online: user dianggap online kalau aktif < 60 detik lalu
ALTER TABLE users ADD COLUMN last_seen_at DATETIME NULL;