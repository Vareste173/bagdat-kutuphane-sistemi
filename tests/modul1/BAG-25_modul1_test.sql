-- BAG-25 | Modül 1 testi (v_uye_ozet). Görünümü kendisi kurar; depo kökünden çalıştırılmalı.
BEGIN;
\i sql/01_modul1/05_views.sql
DO $$
DECLARE
    v_tip int; v_a int; v_b int; v_per int; v_k1 int; v_k2 int; v_o1 int; v_o2 int; v_c1 int; v_c2 int;
    r record; v_uye_sayisi int; v_satir int;
BEGIN
    SELECT personel_id INTO STRICT v_per FROM Personel ORDER BY personel_id LIMIT 1;
    SELECT uyelik_tipi_id INTO STRICT v_tip FROM Uyelik_Tipleri ORDER BY uyelik_tipi_id LIMIT 1;
    -- Açık ödüncü olmayan iki nüsha
    SELECT array_agg(kopya_id) INTO STRICT r FROM (
        SELECT k.kopya_id FROM Kitap_Kopyalari k
         WHERE NOT EXISTS (SELECT 1 FROM Odunc_Islemleri o WHERE o.kopya_id = k.kopya_id AND o.teslim_edildigi_tarih IS NULL)
         ORDER BY k.kopya_id LIMIT 2) s;
    v_k1 := (r.array_agg)[1]; v_k2 := (r.array_agg)[2];

    -- Üye A: aktif kart, bir açık ve bir iade edilmiş ödünç, kısmen ödenmiş ve ödenmiş ceza
    INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash) VALUES (v_tip, 'Ozet', 'Birinci', 'ozet-a@t.invalid', 'x') RETURNING uye_id INTO v_a;
    INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi) VALUES (v_a, 'OZET-A', current_date);
    INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi, durum) VALUES (v_a, 'OZET-A-ESKI', current_date, 'Kayıp');
    INSERT INTO Odunc_Islemleri (uye_id, kopya_id, veren_personel_id, odunc_tarihi, son_teslim_tarihi)
         VALUES (v_a, v_k1, v_per, current_date - 20, current_date - 5) RETURNING odunc_id INTO v_o1;
    INSERT INTO Odunc_Islemleri (uye_id, kopya_id, veren_personel_id, odunc_tarihi, son_teslim_tarihi, teslim_edildigi_tarih, durum)
         VALUES (v_a, v_k2, v_per, current_date - 40, current_date - 30, current_date - 28, 'İade Edildi') RETURNING odunc_id INTO v_o2;
    INSERT INTO Cezalar (odunc_id, ceza_turu, gecikme_gun, toplam_tutar, odeme_durumu) VALUES (v_o1, 'Gecikme', 5, 10.00, 'Kısmi') RETURNING ceza_id INTO v_c1;
    INSERT INTO Cezalar (odunc_id, ceza_turu, gecikme_gun, toplam_tutar, odeme_durumu) VALUES (v_o2, 'Gecikme', 2, 5.00, 'Ödendi') RETURNING ceza_id INTO v_c2;
    INSERT INTO Ceza_Odemeleri (ceza_id, tutar, odeme_yontemi, makbuz_no) VALUES (v_c1, 4.00, 'Nakit', 'OZET-M1');
    INSERT INTO Ceza_Odemeleri (ceza_id, tutar, odeme_yontemi, makbuz_no) VALUES (v_c2, 5.00, 'Nakit', 'OZET-M2');

    -- Üye B: hiçbir kaydı yok
    INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash) VALUES (v_tip, 'Ozet', 'Ikinci', 'ozet-b@t.invalid', 'x') RETURNING uye_id INTO v_b;

    SELECT * INTO r FROM v_uye_ozet WHERE uye_id = v_a;
    IF r.aktif_kart_barkod IS DISTINCT FROM 'OZET-A' THEN RAISE EXCEPTION 'TEST BASARISIZ: aktif kart yanlis (%)', r.aktif_kart_barkod; END IF;
    IF r.acik_odunc_sayisi <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: acik odunc sayisi % (beklenen 1)', r.acik_odunc_sayisi; END IF;
    IF r.odenmemis_ceza_tutari <> 6.00 THEN RAISE EXCEPTION 'TEST BASARISIZ: odenmemis ceza % (beklenen 6.00)', r.odenmemis_ceza_tutari; END IF;
    RAISE NOTICE 'OK: v_uye_ozet dolu uyede dogru (kart, 1 acik odunc, 6.00 ceza)';

    SELECT * INTO r FROM v_uye_ozet WHERE uye_id = v_b;
    IF r.aktif_kart_barkod IS NOT NULL OR r.acik_odunc_sayisi <> 0 OR r.odenmemis_ceza_tutari <> 0 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: kaydi olmayan uye sifir/bos donmeliydi';
    END IF;
    RAISE NOTICE 'OK: v_uye_ozet kaydi olmayan uyede hata vermiyor, sifir donuyor';

    SELECT COUNT(*) INTO v_uye_sayisi FROM Uyeler;
    SELECT COUNT(*) INTO v_satir FROM v_uye_ozet;
    IF v_satir <> v_uye_sayisi THEN RAISE EXCEPTION 'TEST BASARISIZ: satir sayisi % <> uye sayisi %', v_satir, v_uye_sayisi; END IF;
    RAISE NOTICE 'OK: v_uye_ozet uye basina tam bir satir (%)', v_satir;
END $$;
ROLLBACK;
