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
ROLLBACK;