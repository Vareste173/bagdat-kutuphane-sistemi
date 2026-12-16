-- =====================================================================
-- BAG-27 | Modül 1 performans ölçümü (AYRI veritabanında çalıştırılır; install.sql'e dahil DEĞİL)
-- Çalıştırma (depo kökünden):
--   dropdb --if-exists bagdat_perf && createdb -T template0 -E UTF8 bagdat_perf
--   psql -d bagdat_perf -v ON_ERROR_STOP=1 -q -f sql/install.sql
--   psql -d bagdat_perf -f sql/01_modul1/07_perf.sql > perf_cikti.txt
-- Modül 1 (Medine) payı; ortak dosyanın "-- ===== Modül 1 ... =====" bölümüyle aynıdır.
-- Son birleştirmede aşağıdaki bölüm sql/96_perf.sql dosyasının sonuna AYNEN eklenir.
-- =====================================================================

-- ===== Modül 1 performans ölçümü =====
-- Ölçülen sorgular: (1) bir üyenin okunmamış bildirimleri, (2) bir kaydın denetim geçmişi.
-- İndeksler: (1) Bildirimler üzerinde kısmi indeks (yalnızca okunmamış satırlar), (2) Denetim_Loglari (tablo_adi, kayit_id).
-- Not: Uyeler.eposta zaten UNIQUE indeksli olduğu için ölçüme alınmadı.

-- Güvenlik: yalnızca adında "perf" geçen veritabanında çalışır (ana veritabanını kirletmesin).
DO $$
BEGIN
    IF current_database() NOT LIKE '%perf%' THEN
        RAISE EXCEPTION 'Bu betik yalnızca ayrı bir performans veritabanında çalışır (bagdat_perf gibi). Şu anki: %', current_database();
    END IF;
END $$;

-- Ölçüm yardımcısı (Modül 2 bölümündekiyle aynı; bu bölüm tek başına da çalışsın diye yeniden tanımlanır).
CREATE OR REPLACE FUNCTION pg_temp.olc(sorgu TEXT, tekrar INT DEFAULT 5)
RETURNS TABLE (plan_dugumleri TEXT, medyan_ms NUMERIC, en_iyi_ms NUMERIC)
LANGUAGE plpgsql AS $$
DECLARE j JSON; sureler NUMERIC[] := '{}'; i INT;
BEGIN
    EXECUTE 'EXPLAIN (ANALYZE, FORMAT JSON) ' || sorgu INTO j;                -- ısınma turu (önbellek)
    FOR i IN 1..tekrar LOOP
        EXECUTE 'EXPLAIN (ANALYZE, FORMAT JSON) ' || sorgu INTO j;
        sureler := sureler || (j->0->>'Execution Time')::NUMERIC;
    END LOOP;
    plan_dugumleri := (SELECT string_agg(DISTINCT m[1], ', ')
                         FROM regexp_matches(j::text, '"Node Type": *"([^"]+)"', 'g') AS m);
    SELECT (percentile_cont(0.5) WITHIN GROUP (ORDER BY x))::NUMERIC(12,3), (min(x))::NUMERIC(12,3)
      INTO medyan_ms, en_iyi_ms FROM unnest(sureler) AS x;
    RETURN NEXT;
END $$;

\echo '== Modül 1: geçici veri üretimi (200 bin bildirim, 200 bin denetim kaydı)'
-- Bildirimler: başlığı PERF olanlar tekrar çalıştırmada silinip yeniden üretilir.
DELETE FROM Bildirimler WHERE baslik = 'PERF';
INSERT INTO Bildirimler (uye_id, tur, baslik, mesaj, kanal, okundu_mu)
SELECT (SELECT a FROM (SELECT array_agg(uye_id ORDER BY uye_id) AS a FROM Uyeler) u)[1 + g % (SELECT COUNT(*) FROM Uyeler)],
       'Genel', 'PERF', 'Performans ölçümü için üretilen bildirim', 'Uygulama', (g * 7919) % 100 >= 2   -- yaklaşık %2 okunmamış
  FROM generate_series(1, 200000) AS g;
-- Denetim_Loglari: tetikleyici silmeyi engellediği için silinemez; veri yalnızca bir kez üretilir (tablo_adi perf_ ile başlar).
INSERT INTO Denetim_Loglari (tablo_adi, kayit_id, islem_turu)
SELECT (ARRAY['perf_personel','perf_uyeler','perf_uyelik_tipleri','perf_kartlar'])[1 + g % 4],
       1 + (g * 7919) % 50000, 'UPDATE'
  FROM generate_series(1, 200000) AS g
 WHERE NOT EXISTS (SELECT 1 FROM Denetim_Loglari WHERE tablo_adi LIKE 'perf\_%');
ANALYZE Bildirimler;
ANALYZE Denetim_Loglari;

\echo '== Modül 1 | İNDEKSSİZ ölçüm'
DROP INDEX IF EXISTS ix_bildirim_okunmamis;
DROP INDEX IF EXISTS ix_log_tablo_kayit;
ANALYZE Bildirimler;
ANALYZE Denetim_Loglari;
EXPLAIN (ANALYZE, BUFFERS) SELECT bildirim_id, tur, baslik FROM Bildirimler WHERE uye_id = 7 AND okundu_mu = false;
EXPLAIN (ANALYZE, BUFFERS) SELECT log_id, islem_turu FROM Denetim_Loglari WHERE tablo_adi = 'perf_personel' AND kayit_id = 1234;
SELECT 'indekssiz' AS durum, 'okunmamış bildirimler' AS sorgu, * FROM pg_temp.olc($q$SELECT bildirim_id, tur, baslik FROM Bildirimler WHERE uye_id = 7 AND okundu_mu = false$q$)
UNION ALL
SELECT 'indekssiz', 'denetim geçmişi', * FROM pg_temp.olc($q$SELECT log_id, islem_turu FROM Denetim_Loglari WHERE tablo_adi = 'perf_personel' AND kayit_id = 1234$q$);

\echo '== Modül 1 | indeksler kuruluyor'
CREATE INDEX ix_bildirim_okunmamis ON Bildirimler (uye_id) WHERE okundu_mu = false;
CREATE INDEX ix_log_tablo_kayit ON Denetim_Loglari (tablo_adi, kayit_id);
ANALYZE Bildirimler;
ANALYZE Denetim_Loglari;
SELECT pg_size_pretty(pg_relation_size('bildirimler')) AS bildirim_tablo,
       pg_size_pretty(pg_relation_size('ix_bildirim_okunmamis')) AS kismi_indeks,
       pg_size_pretty(pg_relation_size('denetim_loglari')) AS log_tablo,
       pg_size_pretty(pg_relation_size('ix_log_tablo_kayit')) AS log_indeks;

\echo '== Modül 1 | İNDEKSLİ ölçüm'
EXPLAIN (ANALYZE, BUFFERS) SELECT bildirim_id, tur, baslik FROM Bildirimler WHERE uye_id = 7 AND okundu_mu = false;
EXPLAIN (ANALYZE, BUFFERS) SELECT log_id, islem_turu FROM Denetim_Loglari WHERE tablo_adi = 'perf_personel' AND kayit_id = 1234;
SELECT 'indeksli' AS durum, 'okunmamış bildirimler' AS sorgu, * FROM pg_temp.olc($q$SELECT bildirim_id, tur, baslik FROM Bildirimler WHERE uye_id = 7 AND okundu_mu = false$q$)
UNION ALL
SELECT 'indeksli', 'denetim geçmişi', * FROM pg_temp.olc($q$SELECT log_id, islem_turu FROM Denetim_Loglari WHERE tablo_adi = 'perf_personel' AND kayit_id = 1234$q$);
