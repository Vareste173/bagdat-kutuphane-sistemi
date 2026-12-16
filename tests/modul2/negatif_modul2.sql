-- BAG-28: Modül 2 negatif testleri. Her hatalı veri REDDEDİLMELİ. Sonunda ROLLBACK yapılır.
BEGIN;

CREATE FUNCTION pg_temp.reddet(aciklama text, komut text, beklenen text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE komut;
    EXCEPTION WHEN OTHERS THEN
        IF SQLSTATE = beklenen THEN
            RAISE NOTICE 'OK: %', aciklama;
            RETURN;
        END IF;
        RAISE EXCEPTION 'TEST BASARISIZ: % (beklenen %, gelen % %)', aciklama, beklenen, SQLSTATE, SQLERRM;
    END;
    RAISE EXCEPTION 'TEST BASARISIZ: % kabul edildi', aciklama;
END $$;

-- Hazır kayıtlar
INSERT INTO Subeler (sube_id, sube_adi) VALUES (-1,'NT2_SUBE1'), (-2,'NT2_SUBE2'), (-3,'NT2_SUBE3');
INSERT INTO Yayinevleri (yayinevi_id, yayinevi_adi) VALUES (-1,'NT_YAYIN');
INSERT INTO Kategoriler (kategori_id, ust_kategori_id, kategori_adi) VALUES (-1,NULL,'NT_KOK'), (-2,-1,'NT_ALT');
INSERT INTO Yazarlar (yazar_id, ad, soyad) VALUES (-1,'N','Y'), (-2,'N','Z');
INSERT INTO Kitaplar (kitap_id, yayinevi_id, kategori_id, kitap_adi, isbn) VALUES (-1,-1,-2,'NT_KITAP','NT-ISBN');
INSERT INTO Kitap_Yazar (kitap_id, yazar_id) VALUES (-1,-1);
INSERT INTO Raflar (raf_id, sube_id, raf_kodu) VALUES (-1,-1,'NT-R1'), (-2,-2,'NT-R2');
INSERT INTO Kitap_Kopyalari (kopya_id, kitap_id, sube_id, raf_id, barkod)
VALUES (-1,-1,-1,-1,'NT-BARKOD'), (-2,-1,-3,NULL,'NT-BARKOD-3');

-- ===== UNIQUE / PK (23505) =====
SELECT pg_temp.reddet('yayinevi adi tekrar', $q$INSERT INTO Yayinevleri (yayinevi_adi) VALUES ('NT_YAYIN')$q$, '23505');
SELECT pg_temp.reddet('alt kategori adi tekrar', $q$INSERT INTO Kategoriler (ust_kategori_id,kategori_adi) VALUES (-1,'NT_ALT')$q$, '23505');
SELECT pg_temp.reddet('kok kategori adi tekrar', $q$INSERT INTO Kategoriler (kategori_adi) VALUES ('NT_KOK')$q$, '23505');
SELECT pg_temp.reddet('isbn tekrar', $q$INSERT INTO Kitaplar (yayinevi_id,kategori_id,kitap_adi,isbn) VALUES (-1,-2,'X','NT-ISBN')$q$, '23505');
SELECT pg_temp.reddet('kitap-yazar tekrar', $q$INSERT INTO Kitap_Yazar (kitap_id,yazar_id) VALUES (-1,-1)$q$, '23505');
SELECT pg_temp.reddet('ayni subede raf kodu tekrar', $q$INSERT INTO Raflar (sube_id,raf_kodu) VALUES (-1,'NT-R1')$q$, '23505');
SELECT pg_temp.reddet('barkod tekrar', $q$INSERT INTO Kitap_Kopyalari (kitap_id,sube_id,barkod) VALUES (-1,-1,'NT-BARKOD')$q$, '23505');

-- ===== CHECK (23514) =====
SELECT pg_temp.reddet('kategori kendi ustu', $q$UPDATE Kategoriler SET ust_kategori_id = kategori_id WHERE kategori_id = -2$q$, '23514');
SELECT pg_temp.reddet('olum yili < dogum yili', $q$INSERT INTO Yazarlar (ad,soyad,dogum_yili,olum_yili) VALUES ('A','B',1900,1800)$q$, '23514');
SELECT pg_temp.reddet('basim yili cok eski', $q$UPDATE Kitaplar SET basim_yili = 1449 WHERE kitap_id = -1$q$, '23514');
SELECT pg_temp.reddet('basim yili cok ileri', $q$UPDATE Kitaplar SET basim_yili = 2101 WHERE kitap_id = -1$q$, '23514');
SELECT pg_temp.reddet('sayfa sayisi 0', $q$UPDATE Kitaplar SET sayfa_sayisi = 0 WHERE kitap_id = -1$q$, '23514');
SELECT pg_temp.reddet('baski no 0', $q$UPDATE Kitaplar SET baski_no = 0 WHERE kitap_id = -1$q$, '23514');
SELECT pg_temp.reddet('yazar sirasi 0', $q$INSERT INTO Kitap_Yazar (kitap_id,yazar_id,yazar_sirasi) VALUES (-1,-2,0)$q$, '23514');
SELECT pg_temp.reddet('katki turu gecersiz', $q$INSERT INTO Kitap_Yazar (kitap_id,yazar_id,katki_turu) VALUES (-1,-2,'Çizer')$q$, '23514');
SELECT pg_temp.reddet('raf kapasitesi 0', $q$INSERT INTO Raflar (sube_id,raf_kodu,kapasite) VALUES (-1,'NT-R9',0)$q$, '23514');
SELECT pg_temp.reddet('nusha durumu gecersiz', $q$UPDATE Kitap_Kopyalari SET durum = 'Satıldı' WHERE kopya_id = -1$q$, '23514');
SELECT pg_temp.reddet('edinme turu gecersiz', $q$UPDATE Kitap_Kopyalari SET edinme_turu = 'Kira' WHERE kopya_id = -1$q$, '23514');
SELECT pg_temp.reddet('fiyat negatif', $q$UPDATE Kitap_Kopyalari SET fiyat = -1 WHERE kopya_id = -1$q$, '23514');

-- ===== NOT NULL (23502) =====
SELECT pg_temp.reddet('yayinevi adi bos', $q$INSERT INTO Yayinevleri (yayinevi_adi) VALUES (NULL)$q$, '23502');
SELECT pg_temp.reddet('kategori adi bos', $q$INSERT INTO Kategoriler (kategori_adi) VALUES (NULL)$q$, '23502');
SELECT pg_temp.reddet('yazar adi bos', $q$INSERT INTO Yazarlar (ad,soyad) VALUES (NULL,'B')$q$, '23502');
SELECT pg_temp.reddet('yazar soyadi bos', $q$INSERT INTO Yazarlar (ad,soyad) VALUES ('A',NULL)$q$, '23502');
SELECT pg_temp.reddet('kitap adi bos', $q$INSERT INTO Kitaplar (yayinevi_id,kategori_id,kitap_adi) VALUES (-1,-2,NULL)$q$, '23502');
SELECT pg_temp.reddet('kitap yayinevi bos', $q$INSERT INTO Kitaplar (yayinevi_id,kategori_id,kitap_adi) VALUES (NULL,-2,'X')$q$, '23502');
SELECT pg_temp.reddet('kitap kategori bos', $q$INSERT INTO Kitaplar (yayinevi_id,kategori_id,kitap_adi) VALUES (-1,NULL,'X')$q$, '23502');
SELECT pg_temp.reddet('kitap-yazar kitap bos', $q$INSERT INTO Kitap_Yazar (kitap_id,yazar_id) VALUES (NULL,-2)$q$, '23502');
SELECT pg_temp.reddet('kitap-yazar yazar bos', $q$INSERT INTO Kitap_Yazar (kitap_id,yazar_id) VALUES (-1,NULL)$q$, '23502');
SELECT pg_temp.reddet('raf sube bos', $q$INSERT INTO Raflar (sube_id,raf_kodu) VALUES (NULL,'X')$q$, '23502');
SELECT pg_temp.reddet('raf kodu bos', $q$INSERT INTO Raflar (sube_id,raf_kodu) VALUES (-1,NULL)$q$, '23502');
SELECT pg_temp.reddet('nusha kitap bos', $q$INSERT INTO Kitap_Kopyalari (kitap_id,sube_id,barkod) VALUES (NULL,-1,'X')$q$, '23502');
SELECT pg_temp.reddet('nusha sube bos', $q$INSERT INTO Kitap_Kopyalari (kitap_id,sube_id,barkod) VALUES (-1,NULL,'X')$q$, '23502');
SELECT pg_temp.reddet('barkod bos', $q$INSERT INTO Kitap_Kopyalari (kitap_id,sube_id,barkod) VALUES (-1,-1,NULL)$q$, '23502');
SELECT pg_temp.reddet('nusha durumu bos', $q$UPDATE Kitap_Kopyalari SET durum = NULL WHERE kopya_id = -1$q$, '23502');

-- ===== FOREIGN KEY (23503) =====
SELECT pg_temp.reddet('olmayan ust kategori', $q$INSERT INTO Kategoriler (ust_kategori_id,kategori_adi) VALUES (-999,'X')$q$, '23503');
SELECT pg_temp.reddet('olmayan yayinevi', $q$INSERT INTO Kitaplar (yayinevi_id,kategori_id,kitap_adi) VALUES (-999,-2,'X')$q$, '23503');
SELECT pg_temp.reddet('olmayan kategori', $q$INSERT INTO Kitaplar (yayinevi_id,kategori_id,kitap_adi) VALUES (-1,-999,'X')$q$, '23503');
SELECT pg_temp.reddet('kitap-yazar olmayan kitap', $q$INSERT INTO Kitap_Yazar (kitap_id,yazar_id) VALUES (-999,-2)$q$, '23503');
SELECT pg_temp.reddet('kitap-yazar olmayan yazar', $q$INSERT INTO Kitap_Yazar (kitap_id,yazar_id) VALUES (-1,-999)$q$, '23503');
SELECT pg_temp.reddet('raf olmayan sube', $q$INSERT INTO Raflar (sube_id,raf_kodu) VALUES (-999,'X')$q$, '23503');
SELECT pg_temp.reddet('nusha olmayan kitap', $q$INSERT INTO Kitap_Kopyalari (kitap_id,sube_id,barkod) VALUES (-999,-1,'X1')$q$, '23503');
SELECT pg_temp.reddet('nusha olmayan sube', $q$INSERT INTO Kitap_Kopyalari (kitap_id,sube_id,barkod) VALUES (-1,-999,'X2')$q$, '23503');
SELECT pg_temp.reddet('nusha olmayan raf', $q$INSERT INTO Kitap_Kopyalari (kitap_id,sube_id,raf_id,barkod) VALUES (-1,-1,-999,'X3')$q$, '23503');
SELECT pg_temp.reddet('farkli subenin rafi', $q$INSERT INTO Kitap_Kopyalari (kitap_id,sube_id,raf_id,barkod) VALUES (-1,-1,-2,'X4')$q$, '23503');

-- ===== ON DELETE RESTRICT (23503) =====
SELECT pg_temp.reddet('alt kategorili kategori silinemez', $q$DELETE FROM Kategoriler WHERE kategori_id = -1$q$, '23503');
SELECT pg_temp.reddet('kitapli kategori silinemez', $q$DELETE FROM Kategoriler WHERE kategori_id = -2$q$, '23503');
SELECT pg_temp.reddet('kitapli yayinevi silinemez', $q$DELETE FROM Yayinevleri WHERE yayinevi_id = -1$q$, '23503');
SELECT pg_temp.reddet('kitapli yazar silinemez', $q$DELETE FROM Yazarlar WHERE yazar_id = -1$q$, '23503');
SELECT pg_temp.reddet('nushali kitap silinemez', $q$DELETE FROM Kitaplar WHERE kitap_id = -1$q$, '23503');
SELECT pg_temp.reddet('nushali raf silinemez', $q$DELETE FROM Raflar WHERE raf_id = -1$q$, '23503');
SELECT pg_temp.reddet('rafli sube silinemez', $q$DELETE FROM Subeler WHERE sube_id = -2$q$, '23503');
SELECT pg_temp.reddet('nushali sube silinemez', $q$DELETE FROM Subeler WHERE sube_id = -3$q$, '23503');

-- ===== Bileşik UNIQUE: PK bozulmadan ihlal edilemez, varlığı kontrol edilir =====
DO $$
BEGIN
    ASSERT (SELECT count(*) FROM pg_constraint
             WHERE conname IN ('uq_raf_id_sube','uq_kopya_id_kitap') AND contype = 'u') = 2,
           'TEST BASARISIZ: bileşik UNIQUE eksik';
    RAISE NOTICE 'OK: bilesik UNIQUE kisitlari tanimli';
END $$;

ROLLBACK;
