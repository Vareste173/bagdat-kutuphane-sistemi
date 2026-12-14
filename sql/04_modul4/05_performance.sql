-- BAGDAT-49: Modül 4 performans ölçümü
-- Önkoşul: Modül 1 ve Modül 4 DDL, seed ve logic dosyaları çalıştırılmış olmalı.
-- Çalıştırma: psql -d bagdat -v ON_ERROR_STOP=1 -f sql/04_modul4/05_performance.sql
--
-- Betik veri eklemez veya değiştirmez. ANALYZE yalnızca sorgu planlayıcısı
-- istatistiklerini yeniler; EXPLAIN ANALYZE aşağıdaki SELECT sorgularını çalıştırır.
-- Seed veri hacmi küçük olduğundan sonuçlar üretim yükünü temsil etmez.

\set ON_ERROR_STOP on
\timing on

ANALYZE Calisma_Salonlari;
ANALYZE Masalar;
ANALYZE Masa_Rezervasyonlari;
ANALYZE Etkinlikler;
ANALYZE Etkinlik_Katilimcilari;
ANALYZE Okuma_Istatistikleri;
ANALYZE Ayin_Odulleri;

\echo 'P1 - Şubedeki salon ve masa sayısı'
EXPLAIN (ANALYZE, BUFFERS, VERBOSE, COSTS, SUMMARY)
SELECT s.salon_id, s.salon_adi, COUNT(m.masa_id) AS masa_sayisi
FROM Calisma_Salonlari s
LEFT JOIN Masalar m ON m.salon_id = s.salon_id
WHERE s.sube_id = (SELECT MIN(sube_id) FROM Subeler)
GROUP BY s.salon_id, s.salon_adi
ORDER BY s.salon_id;

\echo 'P2 - Belirli bir masa ve zaman aralığındaki rezervasyon çakışmaları'
EXPLAIN (ANALYZE, BUFFERS, VERBOSE, COSTS, SUMMARY)
SELECT r.rezervasyon_id, r.uye_id, r.masa_id
FROM Masa_Rezervasyonlari r
WHERE r.masa_id = (SELECT MIN(masa_id) FROM Masalar)
  AND r.durum IN ('Aktif', 'Giriş Yapıldı')
  AND tsrange(r.baslangic_saati, r.bitis_saati)
      && tsrange(NOW() + INTERVAL '1 day', NOW() + INTERVAL '1 day 2 hours');

\echo 'P3 - Bir etkinliğin kayıtlı katılımcı sayısı'
EXPLAIN (ANALYZE, BUFFERS, VERBOSE, COSTS, SUMMARY)
SELECT e.etkinlik_id,
       COUNT(k.uye_id) FILTER (WHERE k.durum = 'Kayıtlı') AS katilimci_sayisi
FROM Etkinlikler e
LEFT JOIN Etkinlik_Katilimcilari k ON k.etkinlik_id = e.etkinlik_id
WHERE e.etkinlik_id = (SELECT MIN(etkinlik_id) FROM Etkinlikler)
GROUP BY e.etkinlik_id;

\echo 'P4 - En son dönemin okuma puanı sıralaması'
EXPLAIN (ANALYZE, BUFFERS, VERBOSE, COSTS, SUMMARY)
WITH son_donem AS (
    SELECT yil, ay
    FROM Okuma_Istatistikleri
    ORDER BY yil DESC, ay DESC
    LIMIT 1
)
SELECT u.uye_id, u.ad, u.soyad, i.puan
FROM Okuma_Istatistikleri i
JOIN Uyeler u ON u.uye_id = i.uye_id
WHERE (i.yil, i.ay) = (SELECT yil, ay FROM son_donem)
ORDER BY i.puan DESC, u.uye_id
LIMIT 10;

\echo 'P5 - En son dönemde verilen ödüller'
EXPLAIN (ANALYZE, BUFFERS, VERBOSE, COSTS, SUMMARY)
WITH son_donem AS (
    SELECT yil, ay
    FROM Okuma_Istatistikleri
    ORDER BY yil DESC, ay DESC
    LIMIT 1
)
SELECT a.odul_turu, a.verilme_tarihi, u.ad, u.soyad
FROM Ayin_Odulleri a
JOIN Okuma_Istatistikleri i ON i.istatistik_id = a.istatistik_id
JOIN Uyeler u ON u.uye_id = i.uye_id
WHERE (i.yil, i.ay) = (SELECT yil, ay FROM son_donem)
ORDER BY a.verilme_tarihi DESC, a.odul_turu;

\echo 'Ölçüm tamamlandı. Her plan için Execution Time, actual rows ve Buffers değerlerini kaydedin.'
