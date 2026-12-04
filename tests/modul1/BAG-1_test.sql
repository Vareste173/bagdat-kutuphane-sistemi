-- BAG-1 testleri. Sonunda ROLLBACK yapılır, veritabanı kirlenmez.
BEGIN;

-- 8 tablonun hepsi var mı?
DO $$
BEGIN
  IF (SELECT count(*) FROM information_schema.tables
      WHERE table_schema = 'public' AND table_name IN
        ('uyelik_tipleri','subeler','roller','uyeler','personel',
         'kutuphane_kartlari','bildirimler','denetim_loglari')) <> 8 THEN
    RAISE EXCEPTION 'TEST BASARISIZ: 8 tablo bulunamadi';
  END IF;
END $$;

-- Olumlu: geçerli üyelik tipi ve üye eklenebilmeli
INSERT INTO Uyelik_Tipleri (tip_adi, max_kitap_hakki, max_odunc_gun, max_uzatma_sayisi,
                            max_rezervasyon_saat, gunluk_ceza_tutari)
VALUES ('TEST_TIP', 5, 14, 2, 4, 1.50);

INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash)
SELECT uyelik_tipi_id, 'Test', 'Üye', 'test@ornek.invalid', 'sahte_hash'
FROM Uyelik_Tipleri WHERE tip_adi = 'TEST_TIP';

-- Olumsuz: aynı e-posta reddedilmeli
DO $$
BEGIN
  INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash)
  SELECT uyelik_tipi_id, 'İkinci', 'Üye', 'test@ornek.invalid', 'x'
  FROM Uyelik_Tipleri WHERE tip_adi = 'TEST_TIP';
  RAISE EXCEPTION 'TEST BASARISIZ: ayni e-posta kabul edildi';
EXCEPTION WHEN unique_violation THEN
  RAISE NOTICE 'OK: ayni e-posta reddedildi';
END $$;

-- Olumsuz: negatif kitap hakkı reddedilmeli
DO $$
BEGIN
  INSERT INTO Uyelik_Tipleri (tip_adi, max_kitap_hakki, max_odunc_gun)
  VALUES ('HATALI_TIP', -1, 14);
  RAISE EXCEPTION 'TEST BASARISIZ: negatif max_kitap_hakki kabul edildi';
EXCEPTION WHEN check_violation THEN
  RAISE NOTICE 'OK: negatif max_kitap_hakki reddedildi';
END $$;

-- Olumsuz: var olmayan üyelik tipi reddedilmeli
DO $$
BEGIN
  INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash)
  VALUES (-999, 'A', 'B', 'fk@ornek.invalid', 'x');
  RAISE EXCEPTION 'TEST BASARISIZ: olmayan uyelik_tipi_id kabul edildi';
EXCEPTION WHEN foreign_key_violation THEN
  RAISE NOTICE 'OK: olmayan uyelik tipi reddedildi';
END $$;

-- Olumsuz: üyelik bitişi kayıt tarihinden önce olamaz
DO $$
BEGIN
  UPDATE Uyeler SET uyelik_bitis_tarihi = kayit_tarihi - 1
  WHERE eposta = 'test@ornek.invalid';
  RAISE EXCEPTION 'TEST BASARISIZ: gecersiz bitis tarihi kabul edildi';
EXCEPTION WHEN check_violation THEN
  RAISE NOTICE 'OK: gecersiz bitis tarihi reddedildi';
END $$;

ROLLBACK;
