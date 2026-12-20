-- BAG-28: Modül 1 negatif testleri. Her kısıt için hatalı veri REDDEDİLMELİ.
-- Önce kurulum, tablolar, mantık (03_logic.sql) yüklü olmalı. Sonunda ROLLBACK yapılır.
BEGIN;

-- Yardımcı: verilen komut beklenen hata koduyla (SQLSTATE) düşmezse test başarısız olur.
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

-- Hazır kayıtlar (kimlikleri sabit tutmak için negatif sayılar kullanıldı)
INSERT INTO Uyelik_Tipleri (uyelik_tipi_id, tip_adi, max_kitap_hakki, max_odunc_gun) VALUES (-1, 'NT_TIP', 3, 14);
INSERT INTO Subeler (sube_id, sube_adi) VALUES (-1, 'NT_SUBE');
INSERT INTO Roller (rol_id, rol_adi) VALUES (-1, 'NT_ROL');
INSERT INTO Uyeler (uye_id, uyelik_tipi_id, ad, soyad, eposta, sifre_hash) VALUES (-1, -1, 'N', 'T', 'nt@t.invalid', 'x');
INSERT INTO Personel (personel_id, rol_id, sube_id, ad, soyad, eposta, sifre_hash)
VALUES (-3, (SELECT rol_id FROM Roller WHERE rol_adi = 'Görevli'), -1, 'N', 'P', 'np@t.invalid', 'x');
-- NT_ROL (-1) bir kullanıcıya bağlı olsun diye (kullanılan rol silinemez testi):
INSERT INTO Kullanicilar (kullanici_id, rol_id, ad, soyad, eposta, sifre_hash)
VALUES (-4, -1, 'N', 'R', 'nr@t.invalid', 'x');
INSERT INTO Kutuphane_Kartlari (kart_id, uye_id, barkod_no, verilme_tarihi) VALUES (-1, -1, 'NT-KART', current_date);

-- ===== UNIQUE (23505) =====
SELECT pg_temp.reddet('tip_adi tekrar', $q$INSERT INTO Uyelik_Tipleri (tip_adi,max_kitap_hakki,max_odunc_gun) VALUES ('NT_TIP',1,1)$q$, '23505');
SELECT pg_temp.reddet('sube_adi tekrar', $q$INSERT INTO Subeler (sube_adi) VALUES ('NT_SUBE')$q$, '23505');
SELECT pg_temp.reddet('rol_adi tekrar', $q$INSERT INTO Roller (rol_adi) VALUES ('NT_ROL')$q$, '23505');
SELECT pg_temp.reddet('uye eposta tekrar', $q$INSERT INTO Uyeler (uyelik_tipi_id,ad,soyad,eposta,sifre_hash) VALUES (-1,'A','B','nt@t.invalid','x')$q$, '23505');
SELECT pg_temp.reddet('personel eposta tekrar', $q$INSERT INTO Personel (rol_id,sube_id,ad,soyad,eposta,sifre_hash) VALUES (-1,-1,'A','B','np@t.invalid','x')$q$, '23505');
SELECT pg_temp.reddet('kart barkod tekrar', $q$INSERT INTO Kutuphane_Kartlari (uye_id,barkod_no,verilme_tarihi,durum) VALUES (-1,'NT-KART',current_date,'Kayıp')$q$, '23505');
SELECT pg_temp.reddet('ikinci aktif kart', $q$INSERT INTO Kutuphane_Kartlari (uye_id,barkod_no,verilme_tarihi) VALUES (-1,'NT-KART-2',current_date)$q$, '23505');

-- ===== CHECK (23514) =====
SELECT pg_temp.reddet('max_kitap_hakki = 0', $q$INSERT INTO Uyelik_Tipleri (tip_adi,max_kitap_hakki,max_odunc_gun) VALUES ('X1',0,1)$q$, '23514');
SELECT pg_temp.reddet('max_odunc_gun = 0', $q$INSERT INTO Uyelik_Tipleri (tip_adi,max_kitap_hakki,max_odunc_gun) VALUES ('X2',1,0)$q$, '23514');
SELECT pg_temp.reddet('max_uzatma_sayisi < 0', $q$INSERT INTO Uyelik_Tipleri (tip_adi,max_kitap_hakki,max_odunc_gun,max_uzatma_sayisi) VALUES ('X3',1,1,-1)$q$, '23514');
SELECT pg_temp.reddet('max_rezervasyon_saat = 0', $q$INSERT INTO Uyelik_Tipleri (tip_adi,max_kitap_hakki,max_odunc_gun,max_rezervasyon_saat) VALUES ('X4',1,1,0)$q$, '23514');
SELECT pg_temp.reddet('gunluk_ceza_tutari < 0', $q$INSERT INTO Uyelik_Tipleri (tip_adi,max_kitap_hakki,max_odunc_gun,gunluk_ceza_tutari) VALUES ('X5',1,1,-0.5)$q$, '23514');
SELECT pg_temp.reddet('kapanis <= acilis', $q$INSERT INTO Subeler (sube_adi,acilis_saati,kapanis_saati) VALUES ('X6','18:00','09:00')$q$, '23514');
SELECT pg_temp.reddet('uye durum gecersiz', $q$INSERT INTO Uyeler (uyelik_tipi_id,ad,soyad,eposta,sifre_hash,durum) VALUES (-1,'A','B','x7@t.invalid','x','Pasif')$q$, '23514');
SELECT pg_temp.reddet('uyelik bitis < kayit', $q$UPDATE Uyeler SET uyelik_bitis_tarihi = kayit_tarihi - 1 WHERE uye_id = -1$q$, '23514');
SELECT pg_temp.reddet('personel durum gecersiz', $q$INSERT INTO Personel (rol_id,sube_id,ad,soyad,eposta,sifre_hash,durum) VALUES (-1,-1,'A','B','x9@t.invalid','x','Tatil')$q$, '23514');
SELECT pg_temp.reddet('personel kendi ustu', $q$UPDATE Personel SET ust_personel_id = personel_id WHERE personel_id = -3$q$, '23514');
SELECT pg_temp.reddet('kart durum gecersiz', $q$INSERT INTO Kutuphane_Kartlari (uye_id,barkod_no,verilme_tarihi,durum) VALUES (-1,'X10',current_date,'Bozuk')$q$, '23514');
SELECT pg_temp.reddet('kart bitis < verilme', $q$INSERT INTO Kutuphane_Kartlari (uye_id,barkod_no,verilme_tarihi,gecerlilik_bitis,durum) VALUES (-1,'X11',current_date,current_date-1,'İptal')$q$, '23514');
SELECT pg_temp.reddet('bildirim tur gecersiz', $q$INSERT INTO Bildirimler (uye_id,tur,mesaj) VALUES (-1,'Reklam','m')$q$, '23514');
SELECT pg_temp.reddet('bildirim kanal gecersiz', $q$INSERT INTO Bildirimler (uye_id,tur,mesaj,kanal) VALUES (-1,'Genel','m','Fax')$q$, '23514');
SELECT pg_temp.reddet('log islem_turu gecersiz', $q$INSERT INTO Denetim_Loglari (tablo_adi,islem_turu) VALUES ('t','SELECT')$q$, '23514');

-- ===== NOT NULL (23502) =====
SELECT pg_temp.reddet('uye eposta bos', $q$INSERT INTO Uyeler (uyelik_tipi_id,ad,soyad,eposta,sifre_hash) VALUES (-1,'A','B',NULL,'x')$q$, '23514');
SELECT pg_temp.reddet('uye sifre_hash bos', $q$INSERT INTO Uyeler (uyelik_tipi_id,ad,soyad,eposta,sifre_hash) VALUES (-1,'A','B','x12@t.invalid',NULL)$q$, '23514');
SELECT pg_temp.reddet('personel rol bos', $q$INSERT INTO Personel (rol_id,sube_id,ad,soyad,eposta,sifre_hash) VALUES (NULL,-1,'A','B','x13@t.invalid','x')$q$, '23502');
SELECT pg_temp.reddet('kart barkod bos', $q$INSERT INTO Kutuphane_Kartlari (uye_id,barkod_no,verilme_tarihi) VALUES (-1,NULL,current_date)$q$, '23502');
SELECT pg_temp.reddet('bildirim mesaj bos', $q$INSERT INTO Bildirimler (uye_id,tur,mesaj) VALUES (-1,'Genel',NULL)$q$, '23502');

-- ===== FOREIGN KEY (23503) =====
SELECT pg_temp.reddet('uye: olmayan tip', $q$INSERT INTO Uyeler (uyelik_tipi_id,ad,soyad,eposta,sifre_hash) VALUES (-999,'A','B','x14@t.invalid','x')$q$, '23503');
SELECT pg_temp.reddet('uye: olmayan sube', $q$INSERT INTO Uyeler (uyelik_tipi_id,kayit_sube_id,ad,soyad,eposta,sifre_hash) VALUES (-1,-999,'A','B','x15@t.invalid','x')$q$, '23503');
SELECT pg_temp.reddet('personel: olmayan rol', $q$INSERT INTO Personel (rol_id,sube_id,ad,soyad,eposta,sifre_hash) VALUES (-999,-1,'A','B','x16@t.invalid','x')$q$, '23503');
SELECT pg_temp.reddet('personel: olmayan sube', $q$INSERT INTO Personel (rol_id,sube_id,ad,soyad,eposta,sifre_hash) VALUES (-1,-999,'A','B','x17@t.invalid','x')$q$, '23503');
SELECT pg_temp.reddet('personel: olmayan ust', $q$INSERT INTO Personel (rol_id,sube_id,ust_personel_id,ad,soyad,eposta,sifre_hash) VALUES (-1,-1,-999,'A','B','x18@t.invalid','x')$q$, '23503');
SELECT pg_temp.reddet('kart: olmayan uye', $q$INSERT INTO Kutuphane_Kartlari (uye_id,barkod_no,verilme_tarihi,durum) VALUES (-999,'X19',current_date,'İptal')$q$, '23503');
SELECT pg_temp.reddet('bildirim: olmayan uye', $q$INSERT INTO Bildirimler (uye_id,tur,mesaj) VALUES (-999,'Genel','m')$q$, '23503');
SELECT pg_temp.reddet('log: olmayan personel', $q$INSERT INTO Denetim_Loglari (personel_id,tablo_adi,islem_turu) VALUES (-999,'t','INSERT')$q$, '23503');

-- ===== ON DELETE RESTRICT (23503): kullanımdaki kayıt silinemez =====
SELECT pg_temp.reddet('kullanilan uyelik tipi silinemez', $q$DELETE FROM Uyelik_Tipleri WHERE uyelik_tipi_id = -1$q$, '23503');
SELECT pg_temp.reddet('kullanilan rol silinemez', $q$DELETE FROM Roller WHERE rol_id = -1$q$, '23503');
SELECT pg_temp.reddet('personeli olan sube silinemez', $q$DELETE FROM Subeler WHERE sube_id = -1$q$, '23503');
INSERT INTO Denetim_Loglari (personel_id, tablo_adi, islem_turu) VALUES (-3, 'test', 'INSERT');
SELECT pg_temp.reddet('logu olan personel silinemez', $q$DELETE FROM Personel WHERE personel_id = -3$q$, '23503');

-- ===== Denetim kayıtları değiştirilemez (tetikleyici, P0001) =====
SELECT pg_temp.reddet('log guncellenemez', $q$UPDATE Denetim_Loglari SET tablo_adi = 'x' WHERE personel_id = -3$q$, 'P0001');
SELECT pg_temp.reddet('log silinemez', $q$DELETE FROM Denetim_Loglari WHERE personel_id = -3$q$, 'P0001');

ROLLBACK;
