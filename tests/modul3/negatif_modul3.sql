-- BAG-28: Modül 3 negatif testleri. Her kısıt için hatalı veri REDDEDİLMELİ.
-- Önce kurulum (install.sql: tablolar, mantık, örnek veri) yüklü olmalı. Sonunda ROLLBACK yapılır.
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

-- Hazır kayıtların numaraları burada tutulur; testlerde pg_temp.n('anahtar') ile okunur.
CREATE TEMP TABLE nt (a text PRIMARY KEY, v int);
CREATE FUNCTION pg_temp.n(x text) RETURNS int LANGUAGE sql STABLE AS $$ SELECT v FROM nt WHERE a = x $$;

-- Hazır kayıtlar (kimlikleri sabit tutmak için negatif sayılar kullanıldı)
INSERT INTO Uyelik_Tipleri (uyelik_tipi_id, tip_adi, max_kitap_hakki, max_odunc_gun) VALUES (-1, 'NT_TIP', 3, 14);
INSERT INTO Subeler (sube_id, sube_adi) VALUES (-1, 'NT_SUBE');
INSERT INTO Roller (rol_id, rol_adi) VALUES (-1, 'NT_ROL');
INSERT INTO Uyeler (uye_id, uyelik_tipi_id, ad, soyad, eposta, sifre_hash) VALUES (-1, -1, 'N', 'T', 'nt@t.invalid', 'x');
INSERT INTO Uyeler (uye_id, uyelik_tipi_id, ad, soyad, eposta, sifre_hash) VALUES (-2, -1, 'N', 'T2', 'nt2@t.invalid', 'x');
INSERT INTO Personel (personel_id, rol_id, sube_id, ad, soyad, eposta, sifre_hash) VALUES (-3, (SELECT rol_id FROM Roller WHERE rol_adi = 'Görevli'), -1, 'N', 'P', 'np@t.invalid', 'x');

-- Örnek veriden iki boşta nüsha (farklı kitaplardan) seçilir; üzerlerine hazır ödünç, hasar, ceza, ödeme, rezervasyon kurulur.
DO $$
DECLARE k1 int; k2 int; kt1 int; kt2 int; o_acik int; o_iade int; h1 int; c1 int;
BEGIN
    SELECT kopya_id, kitap_id INTO k1, kt1 FROM kitap_kopyalari kk
     WHERE NOT EXISTS (SELECT 1 FROM odunc_islemleri o WHERE o.kopya_id = kk.kopya_id AND o.teslim_edildigi_tarih IS NULL)
     ORDER BY kopya_id LIMIT 1;
    SELECT kopya_id, kitap_id INTO k2, kt2 FROM kitap_kopyalari kk
     WHERE kitap_id <> kt1 AND NOT EXISTS (SELECT 1 FROM odunc_islemleri o WHERE o.kopya_id = kk.kopya_id AND o.teslim_edildigi_tarih IS NULL)
     ORDER BY kopya_id LIMIT 1;

    INSERT INTO odunc_islemleri (uye_id, kopya_id, veren_personel_id, son_teslim_tarihi)
    VALUES (-1, k1, -3, current_date + 14) RETURNING odunc_id INTO o_acik;
    INSERT INTO odunc_islemleri (uye_id, kopya_id, veren_personel_id, teslim_alan_personel_id, odunc_tarihi, son_teslim_tarihi, teslim_edildigi_tarih, durum)
    VALUES (-2, k2, -3, -3, current_date - 20, current_date - 6, current_date - 3, 'İade Edildi') RETURNING odunc_id INTO o_iade;
    INSERT INTO hasar_kayitlari (kopya_id, odunc_id, personel_id, hasar_turu)
    VALUES (k2, o_iade, -3, 'Yırtık') RETURNING hasar_id INTO h1;
    INSERT INTO cezalar (odunc_id, ceza_turu, gecikme_gun, toplam_tutar)
    VALUES (o_iade, 'Gecikme', 3, 15.00) RETURNING ceza_id INTO c1;
    INSERT INTO ceza_odemeleri (ceza_id, tutar, odeme_yontemi, makbuz_no) VALUES (c1, 5, 'Nakit', 'NT-MAKBUZ');
    INSERT INTO kitap_rezervasyonlari (uye_id, kitap_id) VALUES (-1, kt1);

    INSERT INTO nt VALUES ('k1', k1), ('k2', k2), ('kt1', kt1), ('kt2', kt2),
                          ('o_acik', o_acik), ('o_iade', o_iade), ('h1', h1), ('c1', c1);
END $$;

-- ===== UNIQUE / KISMİ UNIQUE (23505) =====
SELECT pg_temp.reddet('ayni kopya icin ikinci acik odunc', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi) VALUES (-2,pg_temp.n('k1'),-3,current_date+14)$q$, '23505');
SELECT pg_temp.reddet('ayni odunc icin ikinci gecikme cezasi', $q$INSERT INTO cezalar (odunc_id,ceza_turu,gecikme_gun,toplam_tutar) VALUES (pg_temp.n('o_iade'),'Gecikme',1,5)$q$, '23505');
SELECT pg_temp.reddet('makbuz_no tekrar', $q$INSERT INTO ceza_odemeleri (ceza_id,tutar,odeme_yontemi,makbuz_no) VALUES (pg_temp.n('c1'),1,'Nakit','NT-MAKBUZ')$q$, '23505');
SELECT pg_temp.reddet('ayni uye ayni kitap ikinci aktif rezervasyon', $q$INSERT INTO kitap_rezervasyonlari (uye_id,kitap_id) VALUES (-1,pg_temp.n('kt1'))$q$, '23505');

-- ===== CHECK (23514): odunc_islemleri =====
SELECT pg_temp.reddet('odunc durum gecersiz', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi,durum) VALUES (-2,pg_temp.n('k2'),-3,current_date+14,'Bekliyor')$q$, '23514');
SELECT pg_temp.reddet('teslim tarihi dolu ama durum Aktif', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi,teslim_edildigi_tarih) VALUES (-2,pg_temp.n('k2'),-3,current_date+14,current_date)$q$, '23514');
SELECT pg_temp.reddet('durum Iade Edildi ama teslim tarihi bos', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi,durum) VALUES (-2,pg_temp.n('k2'),-3,current_date+14,'İade Edildi')$q$, '23514');
SELECT pg_temp.reddet('son teslim < odunc tarihi', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,odunc_tarihi,son_teslim_tarihi) VALUES (-2,pg_temp.n('k2'),-3,current_date,current_date-1)$q$, '23514');
SELECT pg_temp.reddet('uzatma_sayisi < 0', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi,uzatma_sayisi) VALUES (-2,pg_temp.n('k2'),-3,current_date+14,-1)$q$, '23514');

-- ===== CHECK (23514): odunc_uzatmalar, hasar_kayitlari =====
SELECT pg_temp.reddet('uzatma yeni tarih = eski tarih', $q$INSERT INTO odunc_uzatmalar (odunc_id,eski_son_tarih,yeni_son_tarih) VALUES (pg_temp.n('o_acik'),current_date+14,current_date+14)$q$, '23514');
SELECT pg_temp.reddet('uzatma yeni tarih < eski tarih', $q$INSERT INTO odunc_uzatmalar (odunc_id,eski_son_tarih,yeni_son_tarih) VALUES (pg_temp.n('o_acik'),current_date+14,current_date+7)$q$, '23514');
SELECT pg_temp.reddet('hasar tazminat < 0', $q$INSERT INTO hasar_kayitlari (kopya_id,odunc_id,personel_id,hasar_turu,tazminat_tutari) VALUES (pg_temp.n('k2'),pg_temp.n('o_iade'),-3,'Yırtık',-1)$q$, '23514');
SELECT pg_temp.reddet('hasar_turu gecersiz', $q$INSERT INTO hasar_kayitlari (kopya_id,odunc_id,personel_id,hasar_turu) VALUES (pg_temp.n('k2'),pg_temp.n('o_iade'),-3,'Yanik')$q$, '23514');

-- ===== CHECK (23514): cezalar =====
SELECT pg_temp.reddet('ceza_turu gecersiz', $q$INSERT INTO cezalar (odunc_id,ceza_turu,gecikme_gun,toplam_tutar) VALUES (pg_temp.n('o_acik'),'Diger',1,5)$q$, '23514');
SELECT pg_temp.reddet('ceza toplam_tutar < 0', $q$INSERT INTO cezalar (odunc_id,ceza_turu,gecikme_gun,toplam_tutar) VALUES (pg_temp.n('o_acik'),'Gecikme',1,-1)$q$, '23514');
SELECT pg_temp.reddet('gecikme_gun < 0', $q$INSERT INTO cezalar (odunc_id,ceza_turu,gecikme_gun,toplam_tutar) VALUES (pg_temp.n('o_acik'),'Gecikme',-1,5)$q$, '23514');
SELECT pg_temp.reddet('gecikme cezasinda gecikme_gun = 0', $q$INSERT INTO cezalar (odunc_id,ceza_turu,gecikme_gun,toplam_tutar) VALUES (pg_temp.n('o_acik'),'Gecikme',0,5)$q$, '23514');
SELECT pg_temp.reddet('gecikme cezasinda gecikme_gun bos', $q$INSERT INTO cezalar (odunc_id,ceza_turu,toplam_tutar) VALUES (pg_temp.n('o_acik'),'Gecikme',5)$q$, '23514');
SELECT pg_temp.reddet('gecikme cezasina hasar baglanamaz', $q$INSERT INTO cezalar (odunc_id,hasar_id,ceza_turu,gecikme_gun,toplam_tutar) VALUES (pg_temp.n('o_iade'),pg_temp.n('h1'),'Gecikme',2,5)$q$, '23514');
SELECT pg_temp.reddet('hasar cezasi hasar_id olmadan', $q$INSERT INTO cezalar (odunc_id,ceza_turu,toplam_tutar) VALUES (pg_temp.n('o_acik'),'Hasar',5)$q$, '23514');
SELECT pg_temp.reddet('odeme_durumu gecersiz', $q$INSERT INTO cezalar (odunc_id,ceza_turu,gecikme_gun,toplam_tutar,odeme_durumu) VALUES (pg_temp.n('o_acik'),'Gecikme',1,5,'Bekliyor')$q$, '23514');
SELECT pg_temp.reddet('son_odeme_tarihi < olusma_tarihi', $q$INSERT INTO cezalar (odunc_id,ceza_turu,gecikme_gun,toplam_tutar,olusma_tarihi,son_odeme_tarihi) VALUES (pg_temp.n('o_acik'),'Gecikme',1,5,current_date,current_date-1)$q$, '23514');

-- ===== CHECK (23514): ceza_odemeleri =====
SELECT pg_temp.reddet('odeme tutari = 0', $q$INSERT INTO ceza_odemeleri (ceza_id,tutar,odeme_yontemi,makbuz_no) VALUES (pg_temp.n('c1'),0,'Nakit','NT-M1')$q$, '23514');
SELECT pg_temp.reddet('odeme tutari < 0', $q$INSERT INTO ceza_odemeleri (ceza_id,tutar,odeme_yontemi,makbuz_no) VALUES (pg_temp.n('c1'),-5,'Nakit','NT-M2')$q$, '23514');
SELECT pg_temp.reddet('odeme_yontemi gecersiz', $q$INSERT INTO ceza_odemeleri (ceza_id,tutar,odeme_yontemi,makbuz_no) VALUES (pg_temp.n('c1'),5,'Cek','NT-M3')$q$, '23514');

-- ===== CHECK (23514): kitap_rezervasyonlari =====
SELECT pg_temp.reddet('rezervasyon durum gecersiz', $q$INSERT INTO kitap_rezervasyonlari (uye_id,kitap_id,durum) VALUES (-2,pg_temp.n('kt1'),'Bekliyor')$q$, '23514');
SELECT pg_temp.reddet('Hazir ama kopya bos', $q$INSERT INTO kitap_rezervasyonlari (uye_id,kitap_id,durum,son_alma_zamani) VALUES (-2,pg_temp.n('kt1'),'Hazır',now()+interval '1 day')$q$, '23514');
SELECT pg_temp.reddet('Hazir ama son_alma_zamani bos', $q$INSERT INTO kitap_rezervasyonlari (uye_id,kitap_id,durum,ayrilan_kopya_id) VALUES (-2,pg_temp.n('kt1'),'Hazır',pg_temp.n('k1'))$q$, '23514');
SELECT pg_temp.reddet('Beklemede ama kopya dolu', $q$INSERT INTO kitap_rezervasyonlari (uye_id,kitap_id,durum,ayrilan_kopya_id) VALUES (-2,pg_temp.n('kt1'),'Beklemede',pg_temp.n('k1'))$q$, '23514');

-- ===== NOT NULL (23502) =====
SELECT pg_temp.reddet('odunc uye_id bos', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi) VALUES (NULL,pg_temp.n('k2'),-3,current_date+14)$q$, '23502');
SELECT pg_temp.reddet('odunc kopya_id bos', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi) VALUES (-2,NULL,-3,current_date+14)$q$, '23502');
SELECT pg_temp.reddet('odunc veren personel bos', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi) VALUES (-2,pg_temp.n('k2'),NULL,current_date+14)$q$, '23502');
SELECT pg_temp.reddet('odunc son_teslim_tarihi bos', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi) VALUES (-2,pg_temp.n('k2'),-3,NULL)$q$, '23502');
SELECT pg_temp.reddet('uzatma eski_son_tarih bos', $q$INSERT INTO odunc_uzatmalar (odunc_id,eski_son_tarih,yeni_son_tarih) VALUES (pg_temp.n('o_acik'),NULL,current_date+7)$q$, '23502');
SELECT pg_temp.reddet('hasar_turu bos', $q$INSERT INTO hasar_kayitlari (kopya_id,odunc_id,personel_id,hasar_turu) VALUES (pg_temp.n('k2'),pg_temp.n('o_iade'),-3,NULL)$q$, '23502');
SELECT pg_temp.reddet('ceza toplam_tutar bos', $q$INSERT INTO cezalar (odunc_id,ceza_turu,gecikme_gun,toplam_tutar) VALUES (pg_temp.n('o_acik'),'Gecikme',1,NULL)$q$, '23502');
SELECT pg_temp.reddet('odeme makbuz_no bos', $q$INSERT INTO ceza_odemeleri (ceza_id,tutar,odeme_yontemi,makbuz_no) VALUES (pg_temp.n('c1'),5,'Nakit',NULL)$q$, '23502');

-- ===== FOREIGN KEY (23503) =====
SELECT pg_temp.reddet('odunc: olmayan uye', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi) VALUES (-999,pg_temp.n('k2'),-3,current_date+14)$q$, '23503');
SELECT pg_temp.reddet('odunc: olmayan kopya', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi) VALUES (-2,-999,-3,current_date+14)$q$, '23503');
SELECT pg_temp.reddet('odunc: olmayan veren personel', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,son_teslim_tarihi) VALUES (-2,pg_temp.n('k2'),-999,current_date+14)$q$, '23503');
SELECT pg_temp.reddet('odunc: olmayan teslim alan personel', $q$INSERT INTO odunc_islemleri (uye_id,kopya_id,veren_personel_id,teslim_alan_personel_id,son_teslim_tarihi) VALUES (-2,pg_temp.n('k2'),-3,-999,current_date+14)$q$, '23503');
SELECT pg_temp.reddet('uzatma: olmayan odunc', $q$INSERT INTO odunc_uzatmalar (odunc_id,eski_son_tarih,yeni_son_tarih) VALUES (-999,current_date+14,current_date+21)$q$, '23503');
SELECT pg_temp.reddet('uzatma: olmayan personel', $q$INSERT INTO odunc_uzatmalar (odunc_id,personel_id,eski_son_tarih,yeni_son_tarih) VALUES (pg_temp.n('o_acik'),-999,current_date+14,current_date+21)$q$, '23503');
SELECT pg_temp.reddet('hasar: olmayan kopya', $q$INSERT INTO hasar_kayitlari (kopya_id,personel_id,hasar_turu) VALUES (-999,-3,'Yırtık')$q$, '23503');
SELECT pg_temp.reddet('hasar: olmayan personel', $q$INSERT INTO hasar_kayitlari (kopya_id,personel_id,hasar_turu) VALUES (pg_temp.n('k2'),-999,'Yırtık')$q$, '23503');
SELECT pg_temp.reddet('hasar: odunc baska kopyaya ait (bilesik FK)', $q$INSERT INTO hasar_kayitlari (kopya_id,odunc_id,personel_id,hasar_turu) VALUES (pg_temp.n('k2'),pg_temp.n('o_acik'),-3,'Yırtık')$q$, '23503');
SELECT pg_temp.reddet('ceza: olmayan odunc', $q$INSERT INTO cezalar (odunc_id,ceza_turu,gecikme_gun,toplam_tutar) VALUES (-999,'Gecikme',1,5)$q$, '23503');
SELECT pg_temp.reddet('ceza: baska oduncun hasari (bilesik FK)', $q$INSERT INTO cezalar (odunc_id,hasar_id,ceza_turu,toplam_tutar) VALUES (pg_temp.n('o_acik'),pg_temp.n('h1'),'Hasar',5)$q$, '23503');
SELECT pg_temp.reddet('odeme: olmayan ceza', $q$INSERT INTO ceza_odemeleri (ceza_id,tutar,odeme_yontemi,makbuz_no) VALUES (-999,5,'Nakit','NT-M4')$q$, '23503');
SELECT pg_temp.reddet('odeme: olmayan personel', $q$INSERT INTO ceza_odemeleri (ceza_id,personel_id,tutar,odeme_yontemi,makbuz_no) VALUES (pg_temp.n('c1'),-999,5,'Nakit','NT-M5')$q$, '23503');
SELECT pg_temp.reddet('rezervasyon: olmayan uye', $q$INSERT INTO kitap_rezervasyonlari (uye_id,kitap_id) VALUES (-999,pg_temp.n('kt1'))$q$, '23503');
SELECT pg_temp.reddet('rezervasyon: olmayan kitap', $q$INSERT INTO kitap_rezervasyonlari (uye_id,kitap_id) VALUES (-2,-999)$q$, '23503');
SELECT pg_temp.reddet('rezervasyon: ayrilan kopya baska kitaba ait (bilesik FK)', $q$INSERT INTO kitap_rezervasyonlari (uye_id,kitap_id,durum,ayrilan_kopya_id) VALUES (-2,pg_temp.n('kt1'),'Teslim Alındı',pg_temp.n('k2'))$q$, '23503');

-- ===== Bağlı kaydı olan kayıt silinemez (23503) =====
SELECT pg_temp.reddet('cezasi olan odunc silinemez', $q$DELETE FROM odunc_islemleri WHERE odunc_id = pg_temp.n('o_iade')$q$, '23503');
SELECT pg_temp.reddet('odemesi olan ceza silinemez', $q$DELETE FROM cezalar WHERE ceza_id = pg_temp.n('c1')$q$, '23503');

ROLLBACK;