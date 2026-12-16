-- =====================================================================
-- BAG-29 | Demo senaryosu: üyelik ve katalog adımları (Adım 1-2)  [Medine, Modül 1]
-- Son birleştirmede aşağıdaki bölüm docs/demo_senaryosu.sql dosyasının EN BAŞINA (Dolaşım adımlarından ÖNCE) eklenir.
-- Çalıştırma (depo kökünden, temiz kurulumdan sonra):  psql -d bagdat_test -f sql/01_modul1/08_demo_senaryosu.sql
-- Not: dosya veri bırakır; ikinci kez çalıştırmak için önce bash tests/run_all.sh ile temiz kurulum yapın.
-- Bu bölüm kendi demo verisini oluşturur ve Dolaşım bölümünün verisiyle (DEMO_TIP, DEMO_SUBE...) çakışmaz.
-- =====================================================================

-- ===== Üyelik ve katalog adımları (Adım 1-2) [BAG-29] =====

-- ---------------------------------------------------------------------
-- Adım 1a: yeni üye kaydı
-- ---------------------------------------------------------------------
\echo '== Adım 1a: yeni üye kaydı (öğrenci üyelik tipi)'
INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash)
SELECT uyelik_tipi_id, 'Demo', 'Uye', 'demo@ornek.invalid', 'demo-sifre-hash'
  FROM Uyelik_Tipleri WHERE tip_adi = 'Öğrenci';

SELECT u.uye_id, u.ad, u.soyad, u.eposta, t.tip_adi, t.max_kitap_hakki, t.max_odunc_gun
  FROM Uyeler u JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
 WHERE u.eposta = 'demo@ornek.invalid';
-- Beklenen çıktı: 1 satır; ad 'Demo', soyad 'Uye', eposta 'demo@ornek.invalid', tip_adi 'Öğrenci'
--                 (max_kitap_hakki ve max_odunc_gun üyelik tipi kurallarından gelir).

-- ---------------------------------------------------------------------
-- Adım 1b: aktif kütüphane kartı
-- ---------------------------------------------------------------------
\echo '== Adım 1b: üyeye aktif kütüphane kartı verilir'
INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi, gecerlilik_bitis)
SELECT uye_id, 'DEMO-KART-1', CURRENT_DATE, CURRENT_DATE + 365
  FROM Uyeler WHERE eposta = 'demo@ornek.invalid';

SELECT u.eposta, k.barkod_no, k.durum, k.verilme_tarihi, k.gecerlilik_bitis
  FROM Kutuphane_Kartlari k JOIN Uyeler u ON u.uye_id = k.uye_id
 WHERE u.eposta = 'demo@ornek.invalid';
-- Beklenen çıktı: 1 satır; barkod_no 'DEMO-KART-1', durum 'Aktif', verilme_tarihi bugün, gecerlilik_bitis bugün + 365 gün.

\echo '== Adım 1c: aynı üyeye ikinci aktif kart verilemez'
DO $$
BEGIN
    INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi, gecerlilik_bitis)
    SELECT uye_id, 'DEMO-KART-2', CURRENT_DATE, CURRENT_DATE + 365
      FROM Uyeler WHERE eposta = 'demo@ornek.invalid';
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'ENGEL (beklenen): %', SQLERRM;
END $$;
-- Beklenen çıktı: NOTICE:  ENGEL (beklenen): duplicate key value violates unique constraint "ux_kart_tek_aktif"

-- ---------------------------------------------------------------------
-- Adım 2: kitap arama (v_kitap_arama)
-- ---------------------------------------------------------------------
\echo '== Adım 2a: arama için demo kitabı ve 3 nüsha (2 rafta, 1 ödünçte) hazırlanır'
INSERT INTO Subeler (sube_adi) VALUES ('DEMO_ARAMA_SUBE');
INSERT INTO Yayinevleri (yayinevi_adi) VALUES ('DEMO_ARAMA_YAYINEVI');
INSERT INTO Kategoriler (kategori_adi) VALUES ('DEMO_ARAMA_KATEGORI');
INSERT INTO Yazarlar (ad, soyad) VALUES ('Demo', 'Yazar');
INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi)
SELECT y.yayinevi_id, k.kategori_id, 'DEMO_ARAMA_KITABI'
  FROM Yayinevleri y, Kategoriler k
 WHERE y.yayinevi_adi = 'DEMO_ARAMA_YAYINEVI' AND k.kategori_adi = 'DEMO_ARAMA_KATEGORI';
INSERT INTO Kitap_Yazar (kitap_id, yazar_id)
SELECT kt.kitap_id, ya.yazar_id
  FROM Kitaplar kt, Yazarlar ya
 WHERE kt.kitap_adi = 'DEMO_ARAMA_KITABI' AND ya.ad = 'Demo' AND ya.soyad = 'Yazar';
INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, barkod, durum)
SELECT kt.kitap_id, s.sube_id, b.barkod, b.durum
  FROM Kitaplar kt, Subeler s,
       (VALUES ('DEMO-A1', 'Rafta'), ('DEMO-A2', 'Rafta'), ('DEMO-A3', 'Ödünçte')) AS b(barkod, durum)
 WHERE kt.kitap_adi = 'DEMO_ARAMA_KITABI' AND s.sube_adi = 'DEMO_ARAMA_SUBE';

\echo '== Adım 2b: kitap adıyla arama: yazar ve mevcut kopya sayısı'
SELECT kitap_adi, yazarlar, kategori_adi, sube_adi, mevcut_kopya_sayisi
  FROM v_kitap_arama
 WHERE kitap_adi ILIKE '%arama_kitabi%';
-- Beklenen çıktı: 1 satır; kitap_adi 'DEMO_ARAMA_KITABI', yazarlar 'Demo Yazar', kategori_adi 'DEMO_ARAMA_KATEGORI',
--                 sube_adi 'DEMO_ARAMA_SUBE', mevcut_kopya_sayisi 2 (ödünçteki nüsha sayılmaz).
