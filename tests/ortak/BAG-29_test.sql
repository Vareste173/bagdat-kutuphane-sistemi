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
    -- DEMO-D1: ödünç verildi ve bir kez uzatıldı
    SELECT o.*, kk.durum AS nusha_durumu INTO r
      FROM Odunc_Islemleri o JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id WHERE kk.barkod = 'DEMO-D1';
    IF NOT FOUND THEN RAISE EXCEPTION 'TEST BASARISIZ: DEMO-D1 ödünç kaydı yok'; END IF;
    IF r.durum <> 'Aktif' OR r.uzatma_sayisi <> 1 OR r.nusha_durumu <> 'Ödünçte' OR r.son_teslim_tarihi <> r.odunc_tarihi + 28 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: DEMO-D1 beklenen (Aktif, 1, Ödünçte, +28 gün), bulunan (%, %, %, %)',
            r.durum, r.uzatma_sayisi, r.nusha_durumu, r.son_teslim_tarihi - r.odunc_tarihi;
    END IF;
    SELECT count(*) INTO n FROM Odunc_Uzatmalar WHERE odunc_id = r.odunc_id;
    IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: DEMO-D1 için 1 uzatma kaydı bekleniyordu, bulunan %', n; END IF;
    RAISE NOTICE 'OK: demo Adım 3 (ödünç verme ve süre uzatma) beklenen sonucu veriyor';

    -- DEMO-D2: gecikmiş iade, 5 gün x 2,50 = 12,50 ceza, ödendi
    SELECT o.*, kk.durum AS nusha_durumu INTO r
      FROM Odunc_Islemleri o JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id WHERE kk.barkod = 'DEMO-D2';
    IF r.durum <> 'İade Edildi' OR r.nusha_durumu <> 'Rafta' THEN
        RAISE EXCEPTION 'TEST BASARISIZ: DEMO-D2 beklenen (İade Edildi, Rafta), bulunan (%, %)', r.durum, r.nusha_durumu;
    END IF;
    SELECT * INTO c FROM Cezalar WHERE odunc_id = r.odunc_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'TEST BASARISIZ: gecikme cezası oluşmadı'; END IF;
    IF c.ceza_turu <> 'Gecikme' OR c.gecikme_gun <> 5 OR c.toplam_tutar <> 12.50 OR c.odeme_durumu <> 'Ödendi' THEN
        RAISE EXCEPTION 'TEST BASARISIZ: ceza beklenen (Gecikme, 5, 12.50, Ödendi), bulunan (%, %, %, %)',
            c.ceza_turu, c.gecikme_gun, c.toplam_tutar, c.odeme_durumu;
    END IF;
    SELECT COALESCE(SUM(tutar), 0) INTO odenen FROM Ceza_Odemeleri WHERE ceza_id = c.ceza_id;
    IF odenen <> 12.50 THEN RAISE EXCEPTION 'TEST BASARISIZ: ödeme toplamı 12.50 bekleniyordu, bulunan %', odenen; END IF;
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