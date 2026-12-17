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

-- ===== Modül 3 performans ölçümü =====
-- Ölçülen sorgu: son teslim tarihi geçmiş ve henüz iade edilmemiş ödünçler (gecikenler).
-- Kısmi indeks yalnızca açık kayıtları kapsar. Mevcut ux_kopya_tek_acik_odunc (kopya_id, açık kayıtlar) bu sorguya
-- yardım edebileceği için ölçümün "indekssiz" kısmında geçici kaldırılır, sonunda yeniden kurulur.

-- Güvenlik: yalnızca adında "perf" geçen veritabanında çalışır.
DO $$
BEGIN
    IF current_database() NOT LIKE '%perf%' THEN
        RAISE EXCEPTION 'Bu betik yalnızca ayrı bir performans veritabanında çalışır (bagdat_perf gibi). Şu anki: %', current_database();
    END IF;
END $$;

-- Ölçüm yardımcısı (oturuma özel): sorguyu ısınma turundan sonra N kez çalıştırır.
CREATE OR REPLACE FUNCTION pg_temp.olc(sorgu TEXT, tekrar INT DEFAULT 5)
RETURNS TABLE (plan_dugumleri TEXT, medyan_ms NUMERIC, en_iyi_ms NUMERIC)
LANGUAGE plpgsql AS $$
DECLARE j JSON; sureler NUMERIC[] := '{}'; i INT;
BEGIN
    EXECUTE 'EXPLAIN (ANALYZE, FORMAT JSON) ' || sorgu INTO j;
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

\echo '== Geçici veri üretimi: 100 bin ödünç kaydı (uzatma_sayisi = 99 ile işaretli; tekrar çalıştırmada silinip yeniden üretilir)'
DELETE FROM odunc_islemleri WHERE uzatma_sayisi = 99;
WITH u AS (SELECT array_agg(uye_id ORDER BY uye_id) AS a FROM uyeler),
     p AS (SELECT array_agg(personel_id ORDER BY personel_id) AS a FROM personel),
     k AS (SELECT array_agg(kopya_id ORDER BY kopya_id) AS a FROM kitap_kopyalari),
     b AS (SELECT array_agg(kopya_id ORDER BY kopya_id) AS a FROM kitap_kopyalari
            WHERE kopya_id NOT IN (SELECT kopya_id FROM odunc_islemleri WHERE teslim_edildigi_tarih IS NULL))
INSERT INTO odunc_islemleri (uye_id, kopya_id, veren_personel_id, teslim_alan_personel_id,
                             odunc_tarihi, son_teslim_tarihi, teslim_edildigi_tarih, uzatma_sayisi, durum)
SELECT u.a[1 + g % array_length(u.a, 1)],
       CASE WHEN g <= 150 THEN b.a[g] ELSE k.a[1 + (g * 7) % array_length(k.a, 1)] END,
       p.a[1 + g % array_length(p.a, 1)],
       CASE WHEN g <= 150 THEN NULL ELSE p.a[1 + (g * 3) % array_length(p.a, 1)] END,
       CASE WHEN g <= 150 THEN CURRENT_DATE - (g % 40) ELSE CURRENT_DATE - (30 + g % 700) END,
       (CASE WHEN g <= 150 THEN CURRENT_DATE - (g % 40) ELSE CURRENT_DATE - (30 + g % 700) END) + 14,
       CASE WHEN g <= 150 THEN NULL ELSE CURRENT_DATE - (30 + g % 700) + 1 + g % 20 END,
       99,
       CASE WHEN g <= 150 THEN 'Aktif' ELSE 'İade Edildi' END
  FROM u, p, k, b, generate_series(1, 100000) AS g;
ANALYZE odunc_islemleri;
SELECT count(*) AS toplam_odunc,
       count(*) FILTER (WHERE teslim_edildigi_tarih IS NULL) AS acik,
       count(*) FILTER (WHERE teslim_edildigi_tarih IS NULL AND son_teslim_tarihi < CURRENT_DATE) AS geciken
  FROM odunc_islemleri;

\echo '== 1) İNDEKSSİZ ölçüm (ux_kopya_tek_acik_odunc geçici kaldırıldı)'
DROP INDEX IF EXISTS ix_odunc_acik_gecikme;
DROP INDEX IF EXISTS ux_kopya_tek_acik_odunc;
ANALYZE odunc_islemleri;
EXPLAIN (ANALYZE, BUFFERS)
SELECT odunc_id, uye_id, kopya_id, son_teslim_tarihi FROM odunc_islemleri
 WHERE teslim_edildigi_tarih IS NULL AND son_teslim_tarihi < CURRENT_DATE;
SELECT 'indekssiz' AS durum, * FROM pg_temp.olc($q$SELECT odunc_id, uye_id, kopya_id, son_teslim_tarihi FROM odunc_islemleri WHERE teslim_edildigi_tarih IS NULL AND son_teslim_tarihi < CURRENT_DATE$q$);

\echo '== 2) Kısmi indeks kuruluyor'
CREATE INDEX ix_odunc_acik_gecikme ON odunc_islemleri (son_teslim_tarihi) WHERE teslim_edildigi_tarih IS NULL;
ANALYZE odunc_islemleri;
SELECT pg_size_pretty(pg_relation_size('odunc_islemleri')) AS tablo_boyutu,
       pg_size_pretty(pg_relation_size('ix_odunc_acik_gecikme')) AS indeks_boyutu;

\echo '== 3) İNDEKSLİ ölçüm'
EXPLAIN (ANALYZE, BUFFERS)
SELECT odunc_id, uye_id, kopya_id, son_teslim_tarihi FROM odunc_islemleri
 WHERE teslim_edildigi_tarih IS NULL AND son_teslim_tarihi < CURRENT_DATE;
SELECT 'indeksli' AS durum, * FROM pg_temp.olc($q$SELECT odunc_id, uye_id, kopya_id, son_teslim_tarihi FROM odunc_islemleri WHERE teslim_edildigi_tarih IS NULL AND son_teslim_tarihi < CURRENT_DATE$q$);

-- Ölçüm bitti: geçici kaldırılan mevcut indeks geri kurulur.
CREATE UNIQUE INDEX ux_kopya_tek_acik_odunc ON odunc_islemleri (kopya_id) WHERE teslim_edildigi_tarih IS NULL;
-- DELETE FROM odunc_islemleri WHERE uzatma_sayisi = 99;   -- istenirse geçici veri silinir

-- ===== Modül 4 performans ölçümü =====
-- Ölçülen sorgular: bir masanın belirli bir gündeki rezervasyonları.
--   A) tarih aralığı sorgusu (baslangic_saati aralığı, durum süzgeci yok)
--   B) çakışma sorgusu (EXCLUDE kısıtının ifadesiyle aynı: durum IN (...) AND tsrange(...) && tsrange(...))
-- Soru: mevcut EXCLUDE (GiST) indeksleri bu sorgulara yardım ediyor mu? Yardım etmiyorsa ayrı bir B-tree indeksi önerilir.
-- Yeni indeks: ix_masa_rez_masa_baslangic = B-tree (masa_id, baslangic_saati). Yalnızca bu perf veritabanında kurulur.

DO $$
BEGIN
    IF current_database() NOT LIKE '%perf%' THEN
        RAISE EXCEPTION 'Bu betik yalnızca ayrı bir performans veritabanında çalışır (bagdat_perf gibi). Şu anki: %', current_database();
    END IF;
END $$;

CREATE OR REPLACE FUNCTION pg_temp.olc(sorgu TEXT, tekrar INT DEFAULT 5)
RETURNS TABLE (plan_dugumleri TEXT, medyan_ms NUMERIC, en_iyi_ms NUMERIC)
LANGUAGE plpgsql AS $$
DECLARE j JSON; sureler NUMERIC[] := '{}'; i INT;
BEGIN
    EXECUTE 'EXPLAIN (ANALYZE, FORMAT JSON) ' || sorgu INTO j;                -- ısınma turu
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

\echo '== Geçici veri üretimi: 100 bin masa rezervasyonu (2100 yılından başlar; tekrar çalıştırmada silinip yeniden üretilir)'
DELETE FROM Masa_Rezervasyonlari WHERE baslangic_saati >= TIMESTAMP '2100-01-01';
DO $$
DECLARE nu INTEGER; nm INTEGER;
BEGIN
    SELECT count(*) INTO nu FROM Uyeler WHERE durum = 'Aktif';
    SELECT count(*) INTO nm FROM Masalar;
    IF nm = 0 OR nu < nm THEN
        RAISE EXCEPTION 'Veri üretimi için en az bir masa ve masa sayısından çok aktif üye gerekir (aktif üye %, masa %)', nu, nm;
    END IF;
END $$;
-- Her masa için ardışık 1 saatlik, birbirine değen ama çakışmayan aralıklar; aynı anda farklı üyeler (kısıtlar ihlal edilmez).
WITH u AS (SELECT array_agg(uye_id ORDER BY uye_id) AS a FROM Uyeler WHERE durum = 'Aktif'),
     m AS (SELECT array_agg(masa_id ORDER BY masa_id) AS a FROM Masalar)
INSERT INTO Masa_Rezervasyonlari (uye_id, masa_id, baslangic_saati, bitis_saati, durum)
SELECT u.a[1 + g % array_length(u.a, 1)],
       m.a[1 + g % array_length(m.a, 1)],
       TIMESTAMP '2100-01-01' + (g / array_length(m.a, 1)) * INTERVAL '1 hour',
       TIMESTAMP '2100-01-01' + (g / array_length(m.a, 1)) * INTERVAL '1 hour' + INTERVAL '1 hour',
       'Aktif'
  FROM u, m, generate_series(0, 99999) AS g;
ANALYZE Masa_Rezervasyonlari;
SELECT count(*) AS toplam_rezervasyon,
       count(*) FILTER (WHERE masa_id = (SELECT min(masa_id) FROM Masalar)
                          AND baslangic_saati >= TIMESTAMP '2100-02-01' AND baslangic_saati < TIMESTAMP '2100-02-02') AS secilen_masa_gunluk_satir
  FROM Masa_Rezervasyonlari;

\echo '== 1) YALNIZCA MEVCUT İNDEKSLERLE (PRIMARY KEY + iki EXCLUDE GiST indeksi)'
DROP INDEX IF EXISTS ix_masa_rez_masa_baslangic;
ANALYZE Masa_Rezervasyonlari;
EXPLAIN (ANALYZE, BUFFERS)
SELECT rezervasyon_id, uye_id, baslangic_saati, bitis_saati FROM Masa_Rezervasyonlari
 WHERE masa_id = (SELECT min(masa_id) FROM Masalar)
   AND baslangic_saati >= TIMESTAMP '2100-02-01' AND baslangic_saati < TIMESTAMP '2100-02-02'
 ORDER BY baslangic_saati;
EXPLAIN (ANALYZE, BUFFERS)
SELECT rezervasyon_id, uye_id, baslangic_saati, bitis_saati FROM Masa_Rezervasyonlari
 WHERE masa_id = (SELECT min(masa_id) FROM Masalar)
   AND durum IN ('Aktif', 'Giriş Yapıldı')
   AND tsrange(baslangic_saati, bitis_saati) && tsrange(TIMESTAMP '2100-02-01', TIMESTAMP '2100-02-02');
SELECT 'mevcut indeksler' AS durum, 'A: tarih araligi' AS sorgu, * FROM pg_temp.olc($q$SELECT rezervasyon_id, uye_id, baslangic_saati, bitis_saati FROM Masa_Rezervasyonlari WHERE masa_id = (SELECT min(masa_id) FROM Masalar) AND baslangic_saati >= TIMESTAMP '2100-02-01' AND baslangic_saati < TIMESTAMP '2100-02-02' ORDER BY baslangic_saati$q$)
UNION ALL
SELECT 'mevcut indeksler', 'B: cakisma (tsrange)', * FROM pg_temp.olc($q$SELECT rezervasyon_id, uye_id, baslangic_saati, bitis_saati FROM Masa_Rezervasyonlari WHERE masa_id = (SELECT min(masa_id) FROM Masalar) AND durum IN ('Aktif', 'Giriş Yapıldı') AND tsrange(baslangic_saati, bitis_saati) && tsrange(TIMESTAMP '2100-02-01', TIMESTAMP '2100-02-02')$q$);

\echo '== 2) Yeni B-tree indeksi kuruluyor: (masa_id, baslangic_saati)'
CREATE INDEX ix_masa_rez_masa_baslangic ON Masa_Rezervasyonlari (masa_id, baslangic_saati);
ANALYZE Masa_Rezervasyonlari;
SELECT pg_size_pretty(pg_relation_size('masa_rezervasyonlari')) AS tablo_boyutu,
       pg_size_pretty(pg_relation_size('ix_masa_rez_masa_baslangic')) AS yeni_btree_boyutu,
       pg_size_pretty(pg_relation_size('ex_masa_rezervasyon_cakismaz')) AS exclude_gist_boyutu;

\echo '== 3) YENİ İNDEKSLE'
EXPLAIN (ANALYZE, BUFFERS)
SELECT rezervasyon_id, uye_id, baslangic_saati, bitis_saati FROM Masa_Rezervasyonlari
 WHERE masa_id = (SELECT min(masa_id) FROM Masalar)
   AND baslangic_saati >= TIMESTAMP '2100-02-01' AND baslangic_saati < TIMESTAMP '2100-02-02'
 ORDER BY baslangic_saati;
EXPLAIN (ANALYZE, BUFFERS)
SELECT rezervasyon_id, uye_id, baslangic_saati, bitis_saati FROM Masa_Rezervasyonlari
 WHERE masa_id = (SELECT min(masa_id) FROM Masalar)
   AND durum IN ('Aktif', 'Giriş Yapıldı')
   AND tsrange(baslangic_saati, bitis_saati) && tsrange(TIMESTAMP '2100-02-01', TIMESTAMP '2100-02-02');
SELECT 'yeni indeksle' AS durum, 'A: tarih araligi' AS sorgu, * FROM pg_temp.olc($q$SELECT rezervasyon_id, uye_id, baslangic_saati, bitis_saati FROM Masa_Rezervasyonlari WHERE masa_id = (SELECT min(masa_id) FROM Masalar) AND baslangic_saati >= TIMESTAMP '2100-02-01' AND baslangic_saati < TIMESTAMP '2100-02-02' ORDER BY baslangic_saati$q$)
UNION ALL
SELECT 'yeni indeksle', 'B: cakisma (tsrange)', * FROM pg_temp.olc($q$SELECT rezervasyon_id, uye_id, baslangic_saati, bitis_saati FROM Masa_Rezervasyonlari WHERE masa_id = (SELECT min(masa_id) FROM Masalar) AND durum IN ('Aktif', 'Giriş Yapıldı') AND tsrange(baslangic_saati, bitis_saati) && tsrange(TIMESTAMP '2100-02-01', TIMESTAMP '2100-02-02')$q$);

-- Ölçüm bitti: üretilen geçici veri istenirse silinir (perf veritabanı zaten ayrıdır).
-- DELETE FROM Masa_Rezervasyonlari WHERE baslangic_saati >= TIMESTAMP '2100-01-01';