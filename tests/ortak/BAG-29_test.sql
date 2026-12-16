-- =====================================================================
-- BAG-29 testi (ORTAK DOSYA): demo senaryosunun dolaşım bölümü temiz kurulumda hatasız çalışmalı
-- ve sonuçlar demo dosyasındaki "Beklenen çıktı" yorumlarıyla eşleşmeli (psql depo kökünden çalıştırılmalı).
-- =====================================================================
BEGIN;
\i docs/demo_senaryosu.sql
DO $$
DECLARE
    r RECORD; c RECORD; n BIGINT; odenen NUMERIC;
BEGIN
    -- Adım 1: üye ve tek aktif kart
    SELECT u.uye_id, t.tip_adi INTO r
      FROM Uyeler u JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE u.eposta = 'demo@ornek.invalid';
    IF NOT FOUND OR r.tip_adi <> 'Öğrenci' THEN
        RAISE EXCEPTION 'TEST BASARISIZ: demo üye ya da üyelik tipi beklenenden farklı (%)', r.tip_adi;
    END IF;
    SELECT COUNT(*) INTO n FROM Kutuphane_Kartlari WHERE uye_id = r.uye_id;
    IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: demo üyenin tam 1 kartı olmalı, bulunan %', n; END IF;
    SELECT COUNT(*) INTO n FROM Kutuphane_Kartlari
     WHERE uye_id = r.uye_id AND durum = 'Aktif' AND barkod_no = 'DEMO-KART-1' AND gecerlilik_bitis = CURRENT_DATE + 365;
    IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: DEMO-KART-1 aktif ve +365 gün geçerli olmalı'; END IF;
    RAISE NOTICE 'OK: demo Adım 1 (yeni üye, tek aktif kart, ikinci aktif kart engeli) beklenen sonucu veriyor';

    -- Adım 2: kitap arama
    SELECT * INTO r FROM v_kitap_arama WHERE kitap_adi = 'DEMO_ARAMA_KITABI';
    IF NOT FOUND THEN RAISE EXCEPTION 'TEST BASARISIZ: v_kitap_arama demo kitabı bulamadı'; END IF;
    IF r.yazarlar <> 'Demo Yazar' OR r.sube_adi <> 'DEMO_ARAMA_SUBE' OR r.mevcut_kopya_sayisi <> 2 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: arama beklenen (Demo Yazar, DEMO_ARAMA_SUBE, 2), bulunan (%, %, %)',
            r.yazarlar, r.sube_adi, r.mevcut_kopya_sayisi;
    END IF;
    SELECT COUNT(*) INTO n FROM v_kitap_arama WHERE kitap_adi ILIKE '%arama_kitabi%';
    IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: ILIKE araması 1 satır döndürmeliydi, bulunan %', n; END IF;
    RAISE NOTICE 'OK: demo Adım 2 (kitap arama: yazar ve mevcut kopya sayısı) beklenen sonucu veriyor';

    -- DEMO-D1: ödünç verildi ve üç kez uzatıldı
    SELECT o.*, kk.durum AS nusha_durumu INTO r
      FROM Odunc_Islemleri o JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id WHERE kk.barkod = 'DEMO-D1';
    IF NOT FOUND THEN RAISE EXCEPTION 'TEST BASARISIZ: DEMO-D1 ödünç kaydı yok'; END IF;
    IF r.durum <> 'Aktif' OR r.uzatma_sayisi <> 3 OR r.nusha_durumu <> 'Ödünçte' OR r.son_teslim_tarihi <> r.odunc_tarihi + 60 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: DEMO-D1 beklenen (Aktif, 3, Ödünçte, +60 gün), bulunan (%, %, %, %)',
            r.durum, r.uzatma_sayisi, r.nusha_durumu, r.son_teslim_tarihi - r.odunc_tarihi;
    END IF;
    SELECT count(*) INTO n FROM Odunc_Uzatmalar WHERE odunc_id = r.odunc_id;
    IF n <> 3 THEN RAISE EXCEPTION 'TEST BASARISIZ: DEMO-D1 için 3 uzatma kaydı bekleniyordu, bulunan %', n; END IF;
    RAISE NOTICE 'OK: demo Adım 3 (ödünç verme ve süre uzatma) beklenen sonucu veriyor';

    -- DEMO-D2: gecikmiş iade, 5 gün x 1,50 = 7,50 ceza, ödendi
    SELECT o.*, kk.durum AS nusha_durumu INTO r
      FROM Odunc_Islemleri o JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id WHERE kk.barkod = 'DEMO-D2';
    IF r.durum <> 'İade Edildi' OR r.nusha_durumu <> 'Rafta' THEN
        RAISE EXCEPTION 'TEST BASARISIZ: DEMO-D2 beklenen (İade Edildi, Rafta), bulunan (%, %)', r.durum, r.nusha_durumu;
    END IF;
    SELECT * INTO c FROM Cezalar WHERE odunc_id = r.odunc_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'TEST BASARISIZ: gecikme cezası oluşmadı'; END IF;
    IF c.ceza_turu <> 'Gecikme' OR c.gecikme_gun <> 5 OR c.toplam_tutar <> 7.50 OR c.odeme_durumu <> 'Ödendi' THEN
        RAISE EXCEPTION 'TEST BASARISIZ: ceza beklenen (Gecikme, 5, 7.50, Ödendi), bulunan (%, %, %, %)',
            c.ceza_turu, c.gecikme_gun, c.toplam_tutar, c.odeme_durumu;
    END IF;
    SELECT COALESCE(SUM(tutar), 0) INTO odenen FROM Ceza_Odemeleri WHERE ceza_id = c.ceza_id;
    IF odenen <> 7.50 THEN RAISE EXCEPTION 'TEST BASARISIZ: ödeme toplamı 7.50 bekleniyordu, bulunan %', odenen; END IF;
    RAISE NOTICE 'OK: demo Adım 4 (gecikmiş iade, gecikme cezası, ceza ödeme) beklenen sonucu veriyor';

    -- DEMO-D3: ceza ödenince yeniden ödünç verilebildi
    SELECT o.*, kk.durum AS nusha_durumu INTO r
      FROM Odunc_Islemleri o JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id WHERE kk.barkod = 'DEMO-D3';
    IF NOT FOUND OR r.durum <> 'Aktif' OR r.nusha_durumu <> 'Ödünçte' THEN
        RAISE EXCEPTION 'TEST BASARISIZ: ceza ödendikten sonra DEMO-D3 ödünç verilemedi';
    END IF;
    RAISE NOTICE 'OK: ceza ödendikten sonra yeni ödünç verilebiliyor';
END $$;

DO $$
DECLARE
    v_uye INTEGER; v_uye2 INTEGER; v_masa INTEGER;
    v_yil INTEGER := EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER;
    v_ay  INTEGER := EXTRACT(MONTH FROM CURRENT_DATE)::INTEGER;
    s RECORD; n BIGINT; beklenen_kitap BIGINT; v_reddedildi BOOLEAN := FALSE;
BEGIN
    SELECT uye_id INTO v_uye  FROM Uyeler WHERE eposta = 'demo@ornek.invalid';
    SELECT uye_id INTO v_uye2 FROM Uyeler WHERE eposta = 'demo2@ornek.invalid';
    SELECT masa_id INTO v_masa FROM Masalar WHERE masa_numarasi = 'DEMO-M1';
    IF v_uye IS NULL OR v_uye2 IS NULL OR v_masa IS NULL THEN
        RAISE EXCEPTION 'TEST BASARISIZ: Adım 5-6 demo kayıtları (üyeler, masa) bulunamadı';
    END IF;

    -- Adım 5: rezervasyon tamamlandı; çakışan ikinci üyenin rezervasyonu reddedildi
    SELECT COUNT(*) INTO n FROM Masa_Rezervasyonlari
     WHERE uye_id = v_uye AND masa_id = v_masa AND durum = 'Tamamlandı'
       AND baslangic_saati = CURRENT_DATE + TIME '09:00' AND bitis_saati = CURRENT_DATE + TIME '11:00';
    IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: demo üyenin tamamlanmış masa rezervasyonu 1 olmalı, bulunan %', n; END IF;
    SELECT COUNT(*) INTO n FROM Masa_Rezervasyonlari WHERE uye_id = v_uye2;
    IF n <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: çakışan ikinci üyenin rezervasyonu kabul edilmiş (%)', n; END IF;
    RAISE NOTICE 'OK: demo Adım 5 (masa rezervasyonu, çakışma engeli) beklenen sonucu veriyor';

    -- Adım 6: istatistik, bağımsız hesapla karşılaştırılır
    SELECT * INTO s FROM Okuma_Istatistikleri WHERE uye_id = v_uye AND yil = v_yil AND ay = v_ay;
    IF NOT FOUND THEN RAISE EXCEPTION 'TEST BASARISIZ: demo üyenin aylık istatistiği yok'; END IF;
    SELECT COUNT(*) INTO beklenen_kitap FROM Odunc_Islemleri
     WHERE uye_id = v_uye
       AND odunc_tarihi >= date_trunc('month', CURRENT_DATE)::date
       AND odunc_tarihi <  (date_trunc('month', CURRENT_DATE) + INTERVAL '1 month')::date;
    IF beklenen_kitap NOT IN (2, 3) THEN
        RAISE EXCEPTION 'TEST BASARISIZ: bu ay verilen ödünç sayısı 2 ya da 3 olmalı, bulunan %', beklenen_kitap;
    END IF;
    IF s.alinan_kitap_sayisi <> beklenen_kitap OR s.zamaninda_iade_sayisi <> 0 OR s.geciken_iade_sayisi <> 1
       OR s.masa_kullanim_saati <> 2 OR s.etkinlik_katilim_sayisi <> 1
       OR s.puan <> s.alinan_kitap_sayisi * 10 - 3 + 2 + 5 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: istatistik beklenen (%, 0, 1, 2.00, 1, %), bulunan (%, %, %, %, %, %)',
            beklenen_kitap, beklenen_kitap * 10 + 4,
            s.alinan_kitap_sayisi, s.zamaninda_iade_sayisi, s.geciken_iade_sayisi,
            s.masa_kullanim_saati, s.etkinlik_katilim_sayisi, s.puan;
    END IF;
    RAISE NOTICE 'OK: demo Adım 6 (etkinlik kaydı ve aylık istatistik) beklenen sonucu veriyor';

    -- Ödüller: ödül türü başına en fazla 1 kayıt; ödülü alan, kendi ölçütünde ayın en yükseği olmalı
    IF EXISTS (SELECT 1 FROM Ayin_Odulleri a JOIN Okuma_Istatistikleri i ON i.istatistik_id = a.istatistik_id
                WHERE i.yil = v_yil AND i.ay = v_ay GROUP BY a.odul_turu HAVING COUNT(*) > 1) THEN
        RAISE EXCEPTION 'TEST BASARISIZ: bir ödül türü birden fazla kişiye verilmiş';
    END IF;
    SELECT COUNT(*) INTO n FROM Ayin_Odulleri a JOIN Okuma_Istatistikleri i ON i.istatistik_id = a.istatistik_id
     WHERE i.yil = v_yil AND i.ay = v_ay AND a.odul_turu = 'Ayın Okuru'
       AND i.alinan_kitap_sayisi = (SELECT MAX(alinan_kitap_sayisi) FROM Okuma_Istatistikleri WHERE yil = v_yil AND ay = v_ay);
    IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: Ayın Okuru ödülü ayın en çok kitap alan üyesine verilmeliydi'; END IF;
    SELECT COUNT(*) INTO n FROM Ayin_Odulleri a JOIN Okuma_Istatistikleri i ON i.istatistik_id = a.istatistik_id
     WHERE i.yil = v_yil AND i.ay = v_ay AND a.odul_turu = 'En Aktif Salon Kullanıcısı'
       AND i.masa_kullanim_saati = (SELECT MAX(masa_kullanim_saati) FROM Okuma_Istatistikleri WHERE yil = v_yil AND ay = v_ay);
    IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: En Aktif Salon Kullanıcısı ödülü en çok masa kullanan üyeye verilmeliydi'; END IF;
    SELECT COUNT(*) INTO n FROM Ayin_Odulleri a JOIN Okuma_Istatistikleri i ON i.istatistik_id = a.istatistik_id
     WHERE i.yil = v_yil AND i.ay = v_ay AND a.odul_turu = 'En Düzenli Üye'
       AND (i.geciken_iade_sayisi <> 0 OR i.zamaninda_iade_sayisi = 0
            OR i.zamaninda_iade_sayisi < (SELECT COALESCE(MAX(zamaninda_iade_sayisi), 0) FROM Okuma_Istatistikleri
                                           WHERE yil = v_yil AND ay = v_ay AND geciken_iade_sayisi = 0));
    IF n <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: En Düzenli Üye ödülü kurala uymayan üyeye verilmiş'; END IF;
    RAISE NOTICE 'OK: demo Adım 6 (ayın ödülleri) beklenen sonucu veriyor';

    -- Çakışma kuralı ayrıca yeniden denenir (önceki rezervasyon tamamlandığı için yeni bir saat dilimiyle)
    PERFORM sp_masa_rezervasyon_olustur(v_uye, v_masa, CURRENT_DATE + TIME '18:00', CURRENT_DATE + TIME '19:00');
    BEGIN
        PERFORM sp_masa_rezervasyon_olustur(v_uye2, v_masa, CURRENT_DATE + TIME '18:30', CURRENT_DATE + TIME '19:30');
    EXCEPTION WHEN exclusion_violation THEN
        v_reddedildi := TRUE;
    END;
    IF NOT v_reddedildi THEN
        RAISE EXCEPTION 'TEST BASARISIZ: çakışan masa rezervasyonu exclusion_violation ile reddedilmedi';
    END IF;
    RAISE NOTICE 'OK: çakışan masa rezervasyonu exclusion_violation ile reddedildi';
END $$;

ROLLBACK;