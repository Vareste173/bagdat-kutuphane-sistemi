-- =====================================================================
-- BAG-25 | Modül 1 görünümü: v_uye_ozet
-- Modül 1 (Medine) payı; ortak dosyanın "-- ===== Modül 1 ... =====" bölümüyle aynıdır.
-- Son birleştirmede aşağıdaki bölüm sql/98_views.sql dosyasının sonuna AYNEN eklenir.
-- =====================================================================

-- ===== Modül 1 görünümleri =====

-- v_uye_ozet: üye başına tek satırda üyelik tipi, aktif kart, açık ödünç sayısı ve ödenmemiş ceza tutarı.
-- Amaç: personelin bir üyeyi sorgularken dört tabloya ayrı ayrı bakmasını gerektirmemek.
-- Üç ayrı tabloyu JOIN ile birleştirmek satırları çoğaltıp toplamları bozacağı için alt sorgular kullanılır.
-- Ödenmemiş ceza = toplam tutar - yapılan ödemeler (yalnızca 'Ödenmedi' ve 'Kısmi' cezalar).
DROP VIEW IF EXISTS v_uye_ozet;
CREATE VIEW v_uye_ozet AS
SELECT u.uye_id,
       u.ad || ' ' || u.soyad AS ad_soyad,
       t.tip_adi,
       u.durum AS uye_durumu,
       (SELECT k.barkod_no
          FROM Kutuphane_Kartlari k
         WHERE k.uye_id = u.uye_id AND k.durum = 'Aktif') AS aktif_kart_barkod,
       (SELECT COUNT(*)
          FROM Odunc_Islemleri o
         WHERE o.uye_id = u.uye_id AND o.teslim_edildigi_tarih IS NULL) AS acik_odunc_sayisi,
       (SELECT COALESCE(SUM(GREATEST(c.toplam_tutar
                 - COALESCE((SELECT SUM(co.tutar) FROM Ceza_Odemeleri co WHERE co.ceza_id = c.ceza_id), 0), 0)), 0)
          FROM Cezalar c
          JOIN Odunc_Islemleri o ON o.odunc_id = c.odunc_id
         WHERE o.uye_id = u.uye_id
           AND c.odeme_durumu IN ('Ödenmedi', 'Kısmi')) AS odenmemis_ceza_tutari
  FROM Uyeler u
  JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id;
