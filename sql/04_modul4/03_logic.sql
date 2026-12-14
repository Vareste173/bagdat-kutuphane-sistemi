-- ============================================================
-- BAG-15 | Modül 4: Çalışma alanları ve okuma teşviki
--
-- İçerik:
--   sp_masa_rezervasyon_olustur
--   sp_etkinlik_kayit_ol
--   sp_aylik_istatistik_guncelle
--   sp_ayin_odullerini_ver
--
-- Ödüller:
--   Ayın Okuru: en çok kitap alan
--   En Düzenli Üye: gecikmesiz en çok iade yapan
--   En Aktif Salon Kullanıcısı: en çok masa saati kullanan üye
-- ============================================================

-- Şu anda salonda bulunan üyelerin kullandığı masaları ve koltukları gösterir.
CREATE OR REPLACE VIEW v_salon_doluluk AS
WITH anlik_doluluk AS (
    SELECT m.salon_id,
           COUNT(r.rezervasyon_id)::INTEGER AS dolu_masa_sayisi,
           COALESCE(
               SUM(m.koltuk_sayisi) FILTER (WHERE r.rezervasyon_id IS NOT NULL),
               0
           )::BIGINT AS dolu_koltuk_sayisi
      FROM Masalar m
      LEFT JOIN Masa_Rezervasyonlari r
        ON r.masa_id = m.masa_id
       AND r.durum = 'Giriş Yapıldı'
       AND r.giris_zamani IS NOT NULL
       AND CURRENT_TIMESTAMP >= r.baslangic_saati
       AND CURRENT_TIMESTAMP < r.bitis_saati
     GROUP BY m.salon_id
)
SELECT s.salon_id,
       s.sube_id,
       b.sube_adi,
       s.salon_adi,
       s.durum AS salon_durumu,
       s.kapasite,
       COALESCE(d.dolu_masa_sayisi, 0)::INTEGER AS dolu_masa_sayisi,
       COALESCE(d.dolu_koltuk_sayisi, 0)::BIGINT AS dolu_koltuk_sayisi,
       ROUND(
           100.0 * COALESCE(d.dolu_koltuk_sayisi, 0) / NULLIF(s.kapasite, 0),
           2
       ) AS doluluk_yuzdesi
  FROM Calisma_Salonlari s
  JOIN Subeler b ON b.sube_id = s.sube_id
  LEFT JOIN anlik_doluluk d ON d.salon_id = s.salon_id;


-- 1) Masa rezervasyonu oluştur
CREATE OR REPLACE FUNCTION sp_masa_rezervasyon_olustur(
    p_uye_id INTEGER,
    p_masa_id INTEGER,
    p_baslangic TIMESTAMP,
    p_bitis TIMESTAMP
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_rezervasyon_id INTEGER;
    v_uye_durum VARCHAR(15);
    v_uyelik_bitis DATE;
    v_max_saat INTEGER;
    v_masa_durum VARCHAR(15);
BEGIN
    IF p_baslangic IS NULL OR p_bitis IS NULL OR p_bitis <= p_baslangic THEN
        RAISE EXCEPTION 'Bitiş zamanı başlangıç zamanından büyük olmalıdır';
    END IF;

    SELECT u.durum, u.uyelik_bitis_tarihi, ut.max_rezervasyon_saat
      INTO v_uye_durum, v_uyelik_bitis, v_max_saat
      FROM Uyeler u
      JOIN Uyelik_Tipleri ut ON ut.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE u.uye_id = p_uye_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Üye bulunamadı';
    END IF;

    IF v_uye_durum <> 'Aktif' THEN
        RAISE EXCEPTION 'Aktif olmayan üye rezervasyon yapamaz';
    END IF;

    IF v_uyelik_bitis IS NOT NULL AND v_uyelik_bitis < CURRENT_DATE THEN
        RAISE EXCEPTION 'Üyelik süresi dolmuş (bitiş: %)', v_uyelik_bitis;
    END IF;

    IF p_bitis - p_baslangic > make_interval(hours => v_max_saat) THEN
        RAISE EXCEPTION 'Rezervasyon süresi üyelik sınırını aşamaz (% saat)',
            v_max_saat;
    END IF;

    SELECT durum
      INTO v_masa_durum
      FROM Masalar
     WHERE masa_id = p_masa_id
       FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Masa bulunamadı';
    END IF;

    IF v_masa_durum <> 'Aktif' THEN
        RAISE EXCEPTION 'Aktif olmayan masa rezerve edilemez';
    END IF;

    INSERT INTO Masa_Rezervasyonlari (
        uye_id, masa_id, baslangic_saati, bitis_saati, durum
    )
    VALUES (
        p_uye_id, p_masa_id, p_baslangic, p_bitis, 'Aktif'
    )
    RETURNING rezervasyon_id INTO v_rezervasyon_id;

    RETURN v_rezervasyon_id;
END;
$$;


-- 2) Etkinliğe kayıt ol
CREATE OR REPLACE FUNCTION sp_etkinlik_kayit_ol(
    p_etkinlik_id INTEGER,
    p_uye_id INTEGER
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_kontenjan INTEGER;
    v_kayit_sayisi INTEGER;
    v_etkinlik_durumu VARCHAR(15);
    v_uye_durumu VARCHAR(15);
    v_uyelik_bitis DATE;
BEGIN
    SELECT kontenjan, durum
      INTO v_kontenjan, v_etkinlik_durumu
      FROM Etkinlikler
     WHERE etkinlik_id = p_etkinlik_id
       FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Etkinlik bulunamadı';
    END IF;

    IF v_etkinlik_durumu <> 'Planlandı' THEN
        RAISE EXCEPTION 'Yalnızca planlanan etkinliğe kayıt yapılabilir';
    END IF;

    SELECT durum, uyelik_bitis_tarihi
      INTO v_uye_durumu, v_uyelik_bitis
      FROM Uyeler
     WHERE uye_id = p_uye_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Üye bulunamadı';
    END IF;

    IF v_uye_durumu <> 'Aktif'
       OR (v_uyelik_bitis IS NOT NULL AND v_uyelik_bitis < CURRENT_DATE) THEN
        RAISE EXCEPTION 'Yalnızca aktif üyeler etkinliğe kayıt olabilir';
    END IF;

    SELECT COUNT(*)
      INTO v_kayit_sayisi
      FROM Etkinlik_Katilimcilari
     WHERE etkinlik_id = p_etkinlik_id
       AND durum = 'Kayıtlı'
       AND uye_id <> p_uye_id;

    IF v_kontenjan IS NOT NULL AND v_kayit_sayisi >= v_kontenjan THEN
        RAISE EXCEPTION 'Etkinlik kontenjanı dolmuştur';
    END IF;

    INSERT INTO Etkinlik_Katilimcilari (
        etkinlik_id, uye_id, kayit_zamani, durum, katildi_mi
    )
    VALUES (
        p_etkinlik_id, p_uye_id, NOW(), 'Kayıtlı', FALSE
    )
    ON CONFLICT (etkinlik_id, uye_id)
    DO UPDATE SET
        kayit_zamani = EXCLUDED.kayit_zamani,
        durum = 'Kayıtlı',
        katildi_mi = FALSE;
END;
$$;


-- 3) Aylık ödülleri ver
CREATE OR REPLACE FUNCTION sp_ayin_odullerini_ver(
    p_yil INTEGER,
    p_ay INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_eklenen INTEGER;
    v_verilme_tarihi DATE;
BEGIN
    IF p_yil IS NULL OR p_yil < 1 OR p_ay IS NULL OR p_ay NOT BETWEEN 1 AND 12 THEN
        RAISE EXCEPTION 'Yıl pozitif, ay 1 ile 12 arasında olmalıdır';
    END IF;

    v_verilme_tarihi :=
        (make_date(p_yil, p_ay, 1) + INTERVAL '1 month - 1 day')::DATE;

    DELETE FROM Ayin_Odulleri a
    USING Okuma_Istatistikleri i
    WHERE a.istatistik_id = i.istatistik_id
      AND i.yil = p_yil
      AND i.ay = p_ay;

    WITH adaylar AS (
        (
            SELECT istatistik_id, 'Ayın Okuru'::VARCHAR(40) AS odul_turu
              FROM Okuma_Istatistikleri
             WHERE yil = p_yil
               AND ay = p_ay
               AND alinan_kitap_sayisi > 0
             ORDER BY alinan_kitap_sayisi DESC, puan DESC, uye_id
             LIMIT 1
        )
        UNION ALL
        (
            SELECT istatistik_id, 'En Düzenli Üye'::VARCHAR(40)
              FROM Okuma_Istatistikleri
             WHERE yil = p_yil
               AND ay = p_ay
               AND zamaninda_iade_sayisi > 0
               AND geciken_iade_sayisi = 0
             ORDER BY zamaninda_iade_sayisi DESC, uye_id
             LIMIT 1
        )
        UNION ALL
        (
            SELECT istatistik_id, 'En Aktif Salon Kullanıcısı'::VARCHAR(40)
              FROM Okuma_Istatistikleri
             WHERE yil = p_yil
               AND ay = p_ay
               AND masa_kullanim_saati > 0
             ORDER BY masa_kullanim_saati DESC, uye_id
             LIMIT 1
        )
    )
    INSERT INTO Ayin_Odulleri (istatistik_id, odul_turu, verilme_tarihi)
    SELECT istatistik_id, odul_turu, v_verilme_tarihi
      FROM adaylar;

    GET DIAGNOSTICS v_eklenen = ROW_COUNT;
    RETURN v_eklenen;
END;
$$;


-- 4) Aylık istatistikleri hesapla ve ödülleri güncelle
-- Puan = kitap*10 + zamanında*5 - geciken*3 + ROUND(masa saati) + etkinlik*5.
CREATE OR REPLACE FUNCTION sp_aylik_istatistik_guncelle(
    p_yil INTEGER,
    p_ay INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_baslangic DATE;
    v_bitis DATE;
    v_guncellenen INTEGER;
BEGIN
    IF p_yil IS NULL OR p_yil < 1 OR p_ay IS NULL OR p_ay NOT BETWEEN 1 AND 12 THEN
        RAISE EXCEPTION 'Yıl pozitif, ay 1 ile 12 arasında olmalıdır';
    END IF;

    v_baslangic := make_date(p_yil, p_ay, 1);
    v_bitis := (v_baslangic + INTERVAL '1 month')::DATE;

    WITH odunc AS (
        SELECT uye_id,
               COUNT(*) FILTER (
                   WHERE odunc_tarihi >= v_baslangic
                     AND odunc_tarihi < v_bitis
               )::INTEGER AS alinan_kitap_sayisi,
               COUNT(*) FILTER (
                   WHERE teslim_edildigi_tarih >= v_baslangic
                     AND teslim_edildigi_tarih < v_bitis
                     AND teslim_edildigi_tarih <= son_teslim_tarihi
               )::INTEGER AS zamaninda_iade_sayisi,
               COUNT(*) FILTER (
                   WHERE teslim_edildigi_tarih >= v_baslangic
                     AND teslim_edildigi_tarih < v_bitis
                     AND teslim_edildigi_tarih > son_teslim_tarihi
               )::INTEGER AS geciken_iade_sayisi
          FROM Odunc_Islemleri
         WHERE (odunc_tarihi >= v_baslangic AND odunc_tarihi < v_bitis)
            OR (teslim_edildigi_tarih >= v_baslangic
                AND teslim_edildigi_tarih < v_bitis)
         GROUP BY uye_id
    ),
    masa AS (
        SELECT uye_id,
               SUM(EXTRACT(EPOCH FROM (bitis_saati - baslangic_saati)) / 3600.0)
                   AS masa_kullanim_saati
          FROM Masa_Rezervasyonlari
         WHERE durum = 'Tamamlandı'
           AND baslangic_saati >= v_baslangic
           AND baslangic_saati < v_bitis
         GROUP BY uye_id
    ),
    etkinlik AS (
        SELECT k.uye_id, COUNT(*)::INTEGER AS etkinlik_katilim_sayisi
          FROM Etkinlik_Katilimcilari k
          JOIN Etkinlikler e ON e.etkinlik_id = k.etkinlik_id
         WHERE k.durum = 'Kayıtlı'
           AND k.katildi_mi
           AND e.durum = 'Tamamlandı'
           AND e.baslangic_zamani >= v_baslangic
           AND e.baslangic_zamani < v_bitis
         GROUP BY k.uye_id
    )
    INSERT INTO Okuma_Istatistikleri (
        uye_id, yil, ay, alinan_kitap_sayisi, zamaninda_iade_sayisi,
        geciken_iade_sayisi, masa_kullanim_saati, etkinlik_katilim_sayisi, puan
    )
    SELECT u.uye_id,
           p_yil,
           p_ay,
           COALESCE(o.alinan_kitap_sayisi, 0),
           COALESCE(o.zamaninda_iade_sayisi, 0),
           COALESCE(o.geciken_iade_sayisi, 0),
           ROUND(COALESCE(m.masa_kullanim_saati, 0)::NUMERIC, 2),
           COALESCE(e.etkinlik_katilim_sayisi, 0),
           ROUND(
               COALESCE(o.alinan_kitap_sayisi, 0) * 10
             + COALESCE(o.zamaninda_iade_sayisi, 0) * 5
             - COALESCE(o.geciken_iade_sayisi, 0) * 3
             + COALESCE(m.masa_kullanim_saati, 0)
             + COALESCE(e.etkinlik_katilim_sayisi, 0) * 5
           )::INTEGER
      FROM Uyeler u
      LEFT JOIN odunc o ON o.uye_id = u.uye_id
      LEFT JOIN masa m ON m.uye_id = u.uye_id
      LEFT JOIN etkinlik e ON e.uye_id = u.uye_id
    ON CONFLICT (uye_id, yil, ay)
    DO UPDATE SET
        alinan_kitap_sayisi = EXCLUDED.alinan_kitap_sayisi,
        zamaninda_iade_sayisi = EXCLUDED.zamaninda_iade_sayisi,
        geciken_iade_sayisi = EXCLUDED.geciken_iade_sayisi,
        masa_kullanim_saati = EXCLUDED.masa_kullanim_saati,
        etkinlik_katilim_sayisi = EXCLUDED.etkinlik_katilim_sayisi,
        puan = EXCLUDED.puan;

    GET DIAGNOSTICS v_guncellenen = ROW_COUNT;

    PERFORM sp_ayin_odullerini_ver(p_yil, p_ay);
    RETURN v_guncellenen;
END;
$$;
