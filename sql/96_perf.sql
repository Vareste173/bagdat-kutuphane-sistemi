-- =====================================================================
-- BAG-27 | İndeksler ve EXPLAIN ANALYZE ile performans ölçümü (ORTAK DOSYA; install.sql'e dahil DEĞİLDİR)
-- Çalıştırma: AYRI bir veritabanında, depo kökünden:
--   dropdb --if-exists bagdat_perf && createdb -T template0 -E UTF8 bagdat_perf
--   psql -d bagdat_perf -v ON_ERROR_STOP=1 -q -f sql/install.sql
--   psql -d bagdat_perf -f sql/96_perf.sql > perf_cikti.txt      (perf_cikti.txt depoya KONMAZ)
-- Geçici büyük veri bu dosyada üretilir (depoya yalnızca betik girer, veri girmez).
-- Her alt görev sahibi kendi bölümünü "-- ===== Modül X performans ölçümü =====" başlığıyla sona ekler;
-- her bölüm kendi başına çalışabilir (güvenlik kontrolü ve ölçüm fonksiyonunu kendisi tanımlar).
-- =====================================================================

-- ===== Modül 2 performans ölçümü =====
-- Ölçülen sorgu: kitap adında alt metin araması (ILIKE '%...%'). Sıradan B-tree indeksi baştan eşleşmeyen aramaya yardım etmez;
-- pg_trgm GIN indeksi yardım eder. Mevcut ix_kitap_adi_trgm (BAG-7) ölçümün "indekssiz" kısmı için geçici kaldırılır, sonunda yeniden kurulur.

-- Güvenlik: yalnızca adında "perf" geçen veritabanında çalışır (ana veritabanını kirletmesin).
DO $$
BEGIN
    IF current_database() NOT LIKE '%perf%' THEN
        RAISE EXCEPTION 'Bu betik yalnızca ayrı bir performans veritabanında çalışır (bagdat_perf gibi). Şu anki: %', current_database();
    END IF;
END $$;

-- Ölçüm yardımcısı (oturuma özel, kalıcı nesne bırakmaz): sorguyu ısınma turundan sonra N kez çalıştırır.
-- Döndürür: plan düğümleri, medyan süre (ms), en iyi süre (ms).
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

\echo '== Geçici veri üretimi: 100 bin kitap (dil = PERF ile işaretli; tekrar çalıştırmada silinip yeniden üretilir)'
DELETE FROM Kitaplar WHERE dil = 'PERF';
WITH y AS (SELECT array_agg(yayinevi_id ORDER BY yayinevi_id) AS a FROM Yayinevleri),
     k AS (SELECT array_agg(kategori_id ORDER BY kategori_id) AS a FROM Kategoriler),
     w AS (SELECT ARRAY['Sessiz','Kızıl','Uzak','Gizli','Eski','Mavi','Derin','Yalnız','Parlak','Soğuk',
                        'Sıcak','Büyük','Küçük','Karanlık','Altın','Gümüş','Yeni','Son','İlk','Vahşi'] AS a1,
                  ARRAY['Deniz','Orman','Şehir','Dağ','Nehir','Gece','Yıldız','Bahçe','Yol','Ada',
                        'Köy','Rüzgar','Kule','Liman','Çöl','Kapı','Gölge','Saat','Mevsim','Mektup'] AS a2,
                  ARRAY['Hikayesi','Günlüğü','Romanı','Kitabı','Masalı','Anıları','Öyküleri','Şiirleri','Yolculuğu','Sırrı'] AS a3)
INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi, basim_yili, sayfa_sayisi, dil)
SELECT y.a[1 + g % array_length(y.a, 1)],
       k.a[1 + (g * 7) % array_length(k.a, 1)],
       w.a1[1 + (g * 7) % 20] || ' ' || w.a2[1 + (g * 13) % 20] || ' ' || w.a3[1 + (g * 31) % 10] || ' ' || (g % 997),
       1950 + g % 75, 100 + g % 600, 'PERF'
  FROM y, k, w, generate_series(1, 100000) AS g;
ANALYZE Kitaplar;
SELECT count(*) AS toplam_kitap,
       count(*) FILTER (WHERE kitap_adi ILIKE '%zerd%')  AS nadir_eslesme,
       count(*) FILTER (WHERE kitap_adi ILIKE '%deniz%') AS yaygin_eslesme
  FROM Kitaplar;

\echo '== 1) İNDEKSSİZ ölçüm (ix_kitap_adi_trgm geçici kaldırıldı)'
DROP INDEX IF EXISTS ix_kitap_adi_trgm;
ANALYZE Kitaplar;
EXPLAIN (ANALYZE, BUFFERS) SELECT kitap_id, kitap_adi FROM Kitaplar WHERE kitap_adi ILIKE '%zerd%';
EXPLAIN (ANALYZE, BUFFERS) SELECT kitap_id, kitap_adi FROM Kitaplar WHERE kitap_adi ILIKE '%deniz%';
SELECT 'indekssiz' AS durum, 'nadir (%zerd%)' AS sorgu, * FROM pg_temp.olc($q$SELECT kitap_id, kitap_adi FROM Kitaplar WHERE kitap_adi ILIKE '%zerd%'$q$)
UNION ALL
SELECT 'indekssiz', 'yaygın (%deniz%)', * FROM pg_temp.olc($q$SELECT kitap_id, kitap_adi FROM Kitaplar WHERE kitap_adi ILIKE '%deniz%'$q$);

\echo '== 2) pg_trgm GIN indeksi kuruluyor'
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE INDEX ix_kitap_adi_trgm ON Kitaplar USING gin (kitap_adi gin_trgm_ops);
ANALYZE Kitaplar;
SELECT pg_size_pretty(pg_relation_size('kitaplar')) AS tablo_boyutu,
       pg_size_pretty(pg_relation_size('ix_kitap_adi_trgm')) AS indeks_boyutu;

\echo '== 3) İNDEKSLİ ölçüm'
EXPLAIN (ANALYZE, BUFFERS) SELECT kitap_id, kitap_adi FROM Kitaplar WHERE kitap_adi ILIKE '%zerd%';
EXPLAIN (ANALYZE, BUFFERS) SELECT kitap_id, kitap_adi FROM Kitaplar WHERE kitap_adi ILIKE '%deniz%';
SELECT 'indeksli' AS durum, 'nadir (%zerd%)' AS sorgu, * FROM pg_temp.olc($q$SELECT kitap_id, kitap_adi FROM Kitaplar WHERE kitap_adi ILIKE '%zerd%'$q$)
UNION ALL
SELECT 'indeksli', 'yaygın (%deniz%)', * FROM pg_temp.olc($q$SELECT kitap_id, kitap_adi FROM Kitaplar WHERE kitap_adi ILIKE '%deniz%'$q$);

-- Ölçüm bitti: üretilen geçici veri istenirse silinir (perf veritabanı zaten ayrıdır, silmek zorunlu değildir).
-- DELETE FROM Kitaplar WHERE dil = 'PERF';
