-- ============================================================
-- BAĞDAT — Modül 3: Saklı yordamlar                     [BAG-11]
--   sp_odunc_ver(uye, nusha, personel)        -> yeni odunc_id
--   sp_iade_al(odunc, personel [, saat])      -> ceza_id (ceza yoksa boş)
--   sp_sure_uzat(odunc [, personel])          -> yeni son teslim tarihi
--
-- ÖNKOŞUL: 03_modul3_tablolar.sql kurulu; ayrıca Modül 1-2'den şu
-- sütunlar gerekir:
--   Uyeler          (uye_id, uyelik_tipi_id, durum, uyelik_bitis_tarihi)
--   Uyelik_Tipleri  (uyelik_tipi_id, max_kitap_hakki, max_odunc_gun,
--                    max_uzatma_sayisi, gunluk_ceza_tutari)
--   Personel        (personel_id)
--   Kitap_Kopyalari (kopya_id, kitap_id, durum)
--
-- Her fonksiyon tek işlemdir: ortasında hata çıkarsa o çağrının TÜM
-- değişiklikleri geri alınır. Kurallar (kaç kitap, kaç gün, günlük ceza)
-- koda gömülü değil, Uyelik_Tipleri tablosundan okunur.
--
-- EKİPLE NETLEŞTİRİLECEK KARARLAR (şemada karşılığı yok):
--   1. Hazır rezervasyonun alınma süresi: varsayılan 48 saat (parametre)
--   2. Uzatma süresi = üyelik tipinin max_odunc_gun değeri kadar
--   3. Süresi geçmiş veya Gecikmiş ödünç uzatılamaz; kitap için bekleyen
--      (Beklemede) rezervasyon varsa uzatılamaz
--   4. Gecikme cezasında son_odeme_tarihi boş bırakılır; günlük ceza 0 ise
--      ceza hiç oluşturulmaz
--   5. Kayıp işaretli ödünç iade alınmaz (kayıt önce düzeltilmeli)
--   6. Kitap hakkı sayılırken Kayıp ödünçler sayılmaz (onlar ceza ile
--      zaten engellenir)
-- ============================================================


-- ------------------------------------------------------------
-- 1) sp_odunc_ver: kitabı üyeye ödünç ver
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_odunc_ver(
    p_uye_id      INTEGER,
    p_kopya_id    INTEGER,
    p_personel_id INTEGER
) RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_uye_durum   VARCHAR(15);
    v_bitis       DATE;
    v_max_kitap   INTEGER;
    v_max_gun     INTEGER;
    v_acik_sayisi INTEGER;
    v_kopya_durum VARCHAR(15);
    v_rez_id      INTEGER;
    v_odunc_id    INTEGER;
BEGIN
    -- Personel var mı?
    IF NOT EXISTS (SELECT 1 FROM Personel WHERE personel_id = p_personel_id) THEN
        RAISE EXCEPTION 'Personel bulunamadı (personel_id = %)', p_personel_id;
    END IF;

    -- 1) Üyeyi KİLİTLE ve kurallarını oku
    --    (kilit: aynı üyeye aynı anda iki işlem yapılmasın)
    SELECT u.durum, u.uyelik_bitis_tarihi, t.max_kitap_hakki, t.max_odunc_gun
      INTO v_uye_durum, v_bitis, v_max_kitap, v_max_gun
      FROM Uyeler u
      JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE u.uye_id = p_uye_id
       FOR UPDATE OF u;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Üye bulunamadı (uye_id = %)', p_uye_id;
    END IF;

    -- 2) Üye ödünç alabilir mi?
    IF v_uye_durum <> 'Aktif' THEN
        RAISE EXCEPTION 'Üye aktif değil (durum: %)', v_uye_durum;
    END IF;
    IF v_bitis IS NOT NULL AND v_bitis < CURRENT_DATE THEN
        RAISE EXCEPTION 'Üyelik süresi dolmuş (bitiş: %)', v_bitis;
    END IF;

    -- 3) Ödenmemiş cezası var mı? ('Ödenmedi' ve 'Kısmi' engeller)
    IF EXISTS (SELECT 1
                 FROM Cezalar c
                 JOIN Odunc_Islemleri o ON o.odunc_id = c.odunc_id
                WHERE o.uye_id = p_uye_id
                  AND c.odeme_durumu IN ('Ödenmedi', 'Kısmi')) THEN
        RAISE EXCEPTION 'Üyenin ödenmemiş cezası var; yeni ödünç verilemez';
    END IF;

    -- 4) Kitap hakkı dolu mu?
    SELECT COUNT(*) INTO v_acik_sayisi
      FROM Odunc_Islemleri
     WHERE uye_id = p_uye_id
       AND teslim_edildigi_tarih IS NULL
       AND durum <> 'Kayıp';
    IF v_acik_sayisi >= v_max_kitap THEN
        RAISE EXCEPTION 'Kitap hakkı dolu (% / %)', v_acik_sayisi, v_max_kitap;
    END IF;

    -- 5) Nüshayı KİLİTLE ve durumuna bak
    SELECT durum INTO v_kopya_durum
      FROM Kitap_Kopyalari
     WHERE kopya_id = p_kopya_id
       FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Nüsha bulunamadı (kopya_id = %)', p_kopya_id;
    END IF;

    IF v_kopya_durum = 'Rezerve' THEN
        -- Nüsha bir rezervasyon için ayrılmış: yalnızca o üye alabilir
        SELECT kitap_rezervasyon_id INTO v_rez_id
          FROM Kitap_Rezervasyonlari
         WHERE ayrilan_kopya_id = p_kopya_id
           AND durum = 'Hazır'
           AND uye_id = p_uye_id
           AND son_alma_zamani >= NOW();
        IF v_rez_id IS NULL THEN
            RAISE EXCEPTION 'Nüsha başka bir üye için ayrılmış veya rezervasyon süresi dolmuş';
        END IF;
        UPDATE Kitap_Rezervasyonlari
           SET durum = 'Teslim Alındı'
         WHERE kitap_rezervasyon_id = v_rez_id;
    ELSIF v_kopya_durum <> 'Rafta' THEN
        RAISE EXCEPTION 'Nüsha ödünç verilemez (durum: %)', v_kopya_durum;
    END IF;

    -- 6) Ödünç kaydını aç, nüshayı "Ödünçte" yap
    INSERT INTO Odunc_Islemleri
        (uye_id, kopya_id, veren_personel_id, odunc_tarihi, son_teslim_tarihi)
    VALUES
        (p_uye_id, p_kopya_id, p_personel_id, CURRENT_DATE, CURRENT_DATE + v_max_gun)
    RETURNING odunc_id INTO v_odunc_id;

    UPDATE Kitap_Kopyalari SET durum = 'Ödünçte' WHERE kopya_id = p_kopya_id;

    RETURN v_odunc_id;
END;
$$;


-- ------------------------------------------------------------
-- 2) sp_iade_al: kitabı geri al
--    Geç kalındıysa gecikme cezası yazar; kitap için sırada bekleyen
--    rezervasyon varsa nüshayı ona ayırır, yoksa rafa koyar.
--    p_rezervasyon_saat: ayrılan nüshanın kaç saat bekletileceği
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_iade_al(
    p_odunc_id         INTEGER,
    p_personel_id      INTEGER,
    p_rezervasyon_saat INTEGER DEFAULT 48
) RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_odunc    Odunc_Islemleri%ROWTYPE;
    v_kitap_id INTEGER;
    v_gunluk   DECIMAL(6,2);
    v_gecikme  INTEGER;
    v_tutar    DECIMAL(8,2);
    v_ceza_id  INTEGER;
    v_rez_id   INTEGER;
BEGIN
    IF p_rezervasyon_saat IS NULL OR p_rezervasyon_saat <= 0 THEN
        RAISE EXCEPTION 'Rezervasyon bekleme süresi 0''dan büyük olmalı';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Personel WHERE personel_id = p_personel_id) THEN
        RAISE EXCEPTION 'Personel bulunamadı (personel_id = %)', p_personel_id;
    END IF;

    -- 1) Ödünç kaydını KİLİTLE ve kontrol et
    SELECT * INTO v_odunc
      FROM Odunc_Islemleri
     WHERE odunc_id = p_odunc_id
       FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ödünç kaydı bulunamadı (odunc_id = %)', p_odunc_id;
    END IF;
    IF v_odunc.teslim_edildigi_tarih IS NOT NULL THEN
        RAISE EXCEPTION 'Bu ödünç zaten iade edilmiş (odunc_id = %)', p_odunc_id;
    END IF;
    IF v_odunc.durum = 'Kayıp' THEN
        RAISE EXCEPTION 'Kayıp işaretli ödünç iade alınamaz; önce kayıt düzeltilmeli';
    END IF;

    -- 2) Kaydı kapat
    UPDATE Odunc_Islemleri
       SET teslim_edildigi_tarih   = CURRENT_DATE,
           teslim_alan_personel_id = p_personel_id,
           durum                   = 'İade Edildi'
     WHERE odunc_id = p_odunc_id;

    -- 3) Geç kalındıysa gecikme cezası yaz
    v_gecikme := GREATEST(CURRENT_DATE - v_odunc.son_teslim_tarihi, 0);
    IF v_gecikme > 0 THEN
        SELECT t.gunluk_ceza_tutari INTO v_gunluk
          FROM Uyeler u
          JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
         WHERE u.uye_id = v_odunc.uye_id;

        v_tutar := v_gecikme * v_gunluk;
        IF v_tutar > 0 THEN
            INSERT INTO Cezalar (odunc_id, hasar_id, ceza_turu, gecikme_gun, toplam_tutar)
            VALUES (p_odunc_id, NULL, 'Gecikme', v_gecikme, v_tutar)
            RETURNING ceza_id INTO v_ceza_id;
        END IF;
    END IF;

    -- 4) Nüshayı sıradaki rezervasyona ver, yoksa rafa koy
    SELECT kitap_id INTO v_kitap_id
      FROM Kitap_Kopyalari
     WHERE kopya_id = v_odunc.kopya_id
       FOR UPDATE;

    SELECT kitap_rezervasyon_id INTO v_rez_id
      FROM Kitap_Rezervasyonlari
     WHERE kitap_id = v_kitap_id
       AND durum = 'Beklemede'
     ORDER BY talep_zamani, kitap_rezervasyon_id
     LIMIT 1
       FOR UPDATE;

    IF v_rez_id IS NOT NULL THEN
        UPDATE Kitap_Rezervasyonlari
           SET durum            = 'Hazır',
               ayrilan_kopya_id = v_odunc.kopya_id,
               son_alma_zamani  = NOW() + make_interval(hours => p_rezervasyon_saat)
         WHERE kitap_rezervasyon_id = v_rez_id;
        UPDATE Kitap_Kopyalari SET durum = 'Rezerve' WHERE kopya_id = v_odunc.kopya_id;
    ELSE
        UPDATE Kitap_Kopyalari SET durum = 'Rafta' WHERE kopya_id = v_odunc.kopya_id;
    END IF;

    RETURN v_ceza_id;   -- ceza yazılmadıysa boş döner
END;
$$;


-- ------------------------------------------------------------
-- 3) sp_sure_uzat: ödünç süresini uzat
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_sure_uzat(
    p_odunc_id    INTEGER,
    p_personel_id INTEGER DEFAULT NULL    -- üye kendisi yaptıysa boş
) RETURNS DATE
LANGUAGE plpgsql
AS $$
DECLARE
    v_odunc      Odunc_Islemleri%ROWTYPE;
    v_max_uzatma INTEGER;
    v_max_gun    INTEGER;
    v_kitap_id   INTEGER;
    v_yeni       DATE;
BEGIN
    IF p_personel_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Personel WHERE personel_id = p_personel_id) THEN
        RAISE EXCEPTION 'Personel bulunamadı (personel_id = %)', p_personel_id;
    END IF;

    -- 1) Ödünç kaydını KİLİTLE ve kontrol et
    SELECT * INTO v_odunc
      FROM Odunc_Islemleri
     WHERE odunc_id = p_odunc_id
       FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ödünç kaydı bulunamadı (odunc_id = %)', p_odunc_id;
    END IF;
    IF v_odunc.teslim_edildigi_tarih IS NOT NULL THEN
        RAISE EXCEPTION 'İade edilmiş ödünç uzatılamaz (odunc_id = %)', p_odunc_id;
    END IF;
    IF v_odunc.durum <> 'Aktif' THEN
        RAISE EXCEPTION 'Yalnızca durumu Aktif olan ödünç uzatılabilir (durum: %)', v_odunc.durum;
    END IF;
    IF v_odunc.son_teslim_tarihi < CURRENT_DATE THEN
        RAISE EXCEPTION 'Süresi geçmiş ödünç uzatılamaz (son teslim: %)', v_odunc.son_teslim_tarihi;
    END IF;

    -- 2) Üyelik tipinin kuralları
    SELECT t.max_uzatma_sayisi, t.max_odunc_gun
      INTO v_max_uzatma, v_max_gun
      FROM Uyeler u
      JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE u.uye_id = v_odunc.uye_id;

    IF v_odunc.uzatma_sayisi >= v_max_uzatma THEN
        RAISE EXCEPTION 'Uzatma hakkı dolu (% / %)', v_odunc.uzatma_sayisi, v_max_uzatma;
    END IF;

    -- 3) Kitap için sırada bekleyen biri var mı?
    SELECT kitap_id INTO v_kitap_id
      FROM Kitap_Kopyalari
     WHERE kopya_id = v_odunc.kopya_id;

    IF EXISTS (SELECT 1 FROM Kitap_Rezervasyonlari
                WHERE kitap_id = v_kitap_id AND durum = 'Beklemede') THEN
        RAISE EXCEPTION 'Bu kitap için bekleyen rezervasyon var; süre uzatılamaz';
    END IF;

    -- 4) Uzat: geçmişe yaz, ödünç kaydını güncelle
    v_yeni := v_odunc.son_teslim_tarihi + v_max_gun;

    INSERT INTO Odunc_Uzatmalar (odunc_id, personel_id, eski_son_tarih, yeni_son_tarih)
    VALUES (p_odunc_id, p_personel_id, v_odunc.son_teslim_tarihi, v_yeni);

    UPDATE Odunc_Islemleri
       SET son_teslim_tarihi = v_yeni,
           uzatma_sayisi     = uzatma_sayisi + 1
     WHERE odunc_id = p_odunc_id;

    RETURN v_yeni;
END;
$$;
