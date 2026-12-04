-- BAG-4 testleri. Depo kök klasöründen çalıştırılır. Örnek veri yüklü olmalıdır.
BEGIN;
-- 5 sorgunun tamamı hatasız çalışmalı
\i sql/01_modul1/04_queries.sql

-- Her sorgunun sonucu boş olmamalı
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Uyelik_Tipleri t JOIN Uyeler u USING (uyelik_tipi_id)) THEN
        RAISE EXCEPTION 'TEST BASARISIZ: sorgu 1 bos';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Subeler s JOIN Personel p USING (sube_id)) THEN
        RAISE EXCEPTION 'TEST BASARISIZ: sorgu 2 bos';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Personel a JOIN Personel u ON a.ust_personel_id = u.personel_id) THEN
        RAISE EXCEPTION 'TEST BASARISIZ: sorgu 3 hiyerarsi yok';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Kutuphane_Kartlari WHERE durum = 'Aktif'
                   AND gecerlilik_bitis BETWEEN current_date AND current_date + 365) THEN
        RAISE EXCEPTION 'TEST BASARISIZ: sorgu 4 bos';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Bildirimler WHERE okundu_mu = false) THEN
        RAISE EXCEPTION 'TEST BASARISIZ: sorgu 5 bos';
    END IF;
    RAISE NOTICE 'OK: 5 sorgu calisti ve sonuc donduruyor';
END $$;
ROLLBACK;
