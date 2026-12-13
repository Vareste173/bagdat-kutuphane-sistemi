BEGIN;

DO $$
DECLARE
    v_uye INTEGER;
    v_ikinci_uye INTEGER;
    v_sube INTEGER;
    v_personel INTEGER;
    v_masa INTEGER;
    v_rezervasyon INTEGER;
    v_etkinlik INTEGER;
    v_kopya INTEGER;
    v_max_saat INTEGER;
    v_istatistik_id INTEGER;
    v_reddedildi BOOLEAN;
    v_baslangic TIMESTAMP := TIMESTAMP '2098-01-04 10:00:00';
BEGIN
    -- Test için aktif, üyeliği geçerli iki üye bul
    SELECT u.uye_id, ut.max_rezervasyon_saat
      INTO STRICT v_uye, v_max_saat
      FROM Uyeler u
      JOIN Uyelik_Tipleri ut ON ut.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE u.durum = 'Aktif'
       AND (u.uyelik_bitis_tarihi IS NULL
            OR u.uyelik_bitis_tarihi >= CURRENT_DATE)
     ORDER BY ut.max_rezervasyon_saat DESC, u.uye_id
     LIMIT 1;

    SELECT uye_id INTO STRICT v_ikinci_uye
      FROM Uyeler
     WHERE uye_id <> v_uye
       AND durum = 'Aktif'
       AND (uyelik_bitis_tarihi IS NULL
            OR uyelik_bitis_tarihi >= CURRENT_DATE)
     ORDER BY uye_id
     LIMIT 1;

    SELECT MIN(sube_id) INTO v_sube FROM Subeler;
    SELECT MIN(personel_id) INTO v_personel FROM Personel;

    SELECT masa_id INTO STRICT v_masa
      FROM Masalar
     WHERE durum = 'Aktif'
     ORDER BY masa_id
     LIMIT 1;

    IF v_sube IS NULL OR v_personel IS NULL THEN
        RAISE EXCEPTION
            'TEST VERİSİ EKSİK: Şube ve personel örnek verisi gerekli';
    END IF;

    -- Test 1: Geçerli masa rezervasyonu oluşturulmalı
    v_rezervasyon := sp_masa_rezervasyon_olustur(
        v_uye,
        v_masa,
        v_baslangic,
        v_baslangic + INTERVAL '1 hour'
    );

    IF NOT EXISTS (
        SELECT 1
          FROM Masa_Rezervasyonlari
         WHERE rezervasyon_id = v_rezervasyon
           AND uye_id = v_uye
           AND durum = 'Aktif'
    ) THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Masa rezervasyonu oluşturulmadı';
    END IF;

    RAISE NOTICE 'OK: Masa rezervasyonu oluşturuldu';

    -- Test 2: Üyeliğin izin verdiğinden uzun rezervasyon reddedilmeli
    v_reddedildi := FALSE;

    BEGIN
        PERFORM sp_masa_rezervasyon_olustur(
            v_uye,
            v_masa,
            v_baslangic + INTERVAL '2 days',
            v_baslangic + INTERVAL '2 days'
                + make_interval(hours => v_max_saat + 1)
        );
    EXCEPTION WHEN raise_exception THEN
        v_reddedildi := TRUE;
    END;

    IF NOT v_reddedildi THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Uzun rezervasyon reddedilmedi';
    END IF;

    RAISE NOTICE 'OK: Rezervasyon süre sınırı çalışıyor';

    -- Test 3: Kontenjanı 1 olan çevrimiçi etkinlik oluştur
    INSERT INTO Etkinlikler (
        sube_id,
        salon_id,
        olusturan_personel_id,
        baslik,
        baslangic_zamani,
        bitis_zamani,
        kontenjan
    )
    VALUES (
        v_sube,
        NULL,
        v_personel,
        'BAG-15 test etkinliği',
        TIMESTAMP '2098-01-03 10:00:00',
        TIMESTAMP '2098-01-03 11:00:00',
        1
    )
    RETURNING etkinlik_id INTO v_etkinlik;

    -- İlk üye kaydolmalı
    PERFORM sp_etkinlik_kayit_ol(v_etkinlik, v_uye);

    -- Aynı üyenin tekrar kaydı ikinci satır oluşturmamalı
    PERFORM sp_etkinlik_kayit_ol(v_etkinlik, v_uye);

    IF (
        SELECT COUNT(*)
          FROM Etkinlik_Katilimcilari
         WHERE etkinlik_id = v_etkinlik
           AND uye_id = v_uye
           AND durum = 'Kayıtlı'
    ) <> 1 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Tekrarlı etkinlik kaydı doğru işlenmedi';
    END IF;

    RAISE NOTICE 'OK: Etkinlik kaydı ve tekrarlı kayıt kontrolü çalışıyor';

    -- Kontenjan doluyken ikinci üye reddedilmeli
    v_reddedildi := FALSE;

    BEGIN
        PERFORM sp_etkinlik_kayit_ol(v_etkinlik, v_ikinci_uye);
    EXCEPTION WHEN raise_exception THEN
        v_reddedildi := TRUE;
    END;

    IF NOT v_reddedildi THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Dolu etkinliğe kayıt kabul edildi';
    END IF;

    RAISE NOTICE 'OK: Etkinlik kontenjan sınırı çalışıyor';

    -- İstatistik hesabına girecek etkinlik katılımını tamamla
    UPDATE Etkinlikler
       SET durum = 'Tamamlandı'
     WHERE etkinlik_id = v_etkinlik;

    UPDATE Etkinlik_Katilimcilari
       SET katildi_mi = TRUE
     WHERE etkinlik_id = v_etkinlik
       AND uye_id = v_uye;

    -- İstatistik hesabına girecek masa kullanımını tamamla
    UPDATE Masa_Rezervasyonlari
       SET durum = 'Tamamlandı',
           giris_zamani = v_baslangic
     WHERE rezervasyon_id = v_rezervasyon;

    -- Açık ödünç kaydı olmayan bir nüsha bul
    SELECT k.kopya_id INTO STRICT v_kopya
      FROM Kitap_Kopyalari k
     WHERE NOT EXISTS (
         SELECT 1
           FROM Odunc_Islemleri o
          WHERE o.kopya_id = k.kopya_id
            AND o.teslim_edildigi_tarih IS NULL
     )
     ORDER BY k.kopya_id
     LIMIT 1;

    -- Ocak 2098 içinde zamanında iade edilmiş test ödüncü ekle
    INSERT INTO Odunc_Islemleri (
        uye_id,
        kopya_id,
        veren_personel_id,
        odunc_tarihi,
        son_teslim_tarihi,
        teslim_edildigi_tarih,
        durum
    )
    VALUES (
        v_uye,
        v_kopya,
        v_personel,
        DATE '2098-01-02',
        DATE '2098-01-10',
        DATE '2098-01-09',
        'İade Edildi'
    );

    -- Test 4: Aylık istatistikler ve ödüller hesaplanmalı
    PERFORM sp_aylik_istatistik_guncelle(2098, 1);

    SELECT istatistik_id INTO STRICT v_istatistik_id
      FROM Okuma_Istatistikleri
     WHERE uye_id = v_uye
       AND yil = 2098
       AND ay = 1;

    IF NOT EXISTS (
        SELECT 1
          FROM Okuma_Istatistikleri
         WHERE istatistik_id = v_istatistik_id
           AND alinan_kitap_sayisi = 1
           AND zamaninda_iade_sayisi = 1
           AND geciken_iade_sayisi = 0
           AND masa_kullanim_saati = 1
           AND etkinlik_katilim_sayisi = 1
           AND puan = 21
    ) THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Aylık istatistik değerleri yanlış';
    END IF;

    IF (
        SELECT COUNT(*)
          FROM Ayin_Odulleri
         WHERE istatistik_id = v_istatistik_id
    ) <> 3 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Üç aylık ödül üretilmedi';
    END IF;

    RAISE NOTICE 'OK: Aylık istatistikler ve ödüller hesaplandı';
    RAISE NOTICE 'BAG-15 logic testleri geçti';
END;
$$;

ROLLBACK;
