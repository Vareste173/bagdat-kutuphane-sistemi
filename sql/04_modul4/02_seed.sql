-- =====================================================================
-- BAG-14 | Modül 4 örnek veri
-- Bağımlılık: BAG-13 (DDL), BAG-2 (Subeler), BAG-1 (Uyeler, Personel)
-- =====================================================================

TRUNCATE Ayin_Odulleri,
         Okuma_Istatistikleri,
         Etkinlik_Katilimcilari,
         Etkinlikler,
         Masa_Rezervasyonlari,
         Masalar,
         Calisma_Salonlari
RESTART IDENTITY CASCADE;

-- Çalışma salonları
INSERT INTO Calisma_Salonlari
(sube_id, salon_adi, kat, kapasite, sessiz_mi, grup_calismasi_mi, durum)
VALUES
(1, 'Sessiz Salon A', 1, 40, TRUE, FALSE, 'Açık'),
(1, 'Grup Çalışma Salonu', 2, 25, FALSE, TRUE, 'Açık'),
(2, 'Sessiz Salon B', 1, 35, TRUE, FALSE, 'Açık'),
(3, 'Araştırma Salonu', 2, 20, TRUE, FALSE, 'Açık');

-- Masalar
INSERT INTO Masalar
(salon_id, masa_numarasi, koltuk_sayisi, priz_var_mi, durum)
VALUES
(1, 'M-01', 1, TRUE, 'Aktif'),
(1, 'M-02', 1, TRUE, 'Aktif'),
(1, 'M-03', 2, FALSE, 'Aktif'),
(2, 'G-01', 4, TRUE, 'Aktif'),
(2, 'G-02', 6, TRUE, 'Aktif'),
(3, 'M-04', 1, TRUE, 'Aktif'),
(4, 'A-01', 8, TRUE, 'Aktif');

-- Çakışmayan masa rezervasyonları
INSERT INTO Masa_Rezervasyonlari
(uye_id, masa_id, baslangic_saati, bitis_saati, giris_zamani, durum)
VALUES
(1, 1, NOW() + INTERVAL '1 day',
       NOW() + INTERVAL '1 day 2 hour',
       NULL, 'Aktif'),
(2, 2, NOW() + INTERVAL '1 day',
       NOW() + INTERVAL '1 day 3 hour',
       NULL, 'Aktif'),
(3, 4, NOW() - INTERVAL '2 hour',
       NOW() + INTERVAL '1 hour',
       NOW() - INTERVAL '1 hour', 'Giriş Yapıldı');

-- Etkinlikler
INSERT INTO Etkinlikler
(sube_id, salon_id, olusturan_personel_id,
 baslik, aciklama, baslangic_zamani, bitis_zamani,
 kontenjan, durum)
VALUES
(1, 2, (SELECT personel_id FROM Personel WHERE eposta = 'selin.aksoy@ornek.invalid'),
 'Verimli Ders Çalışma Teknikleri',
 'Üniversite öğrencilerine yönelik seminer',
 NOW() + INTERVAL '7 day',
 NOW() + INTERVAL '7 day 2 hour',
 25, 'Planlandı'),
(2, 3, (SELECT personel_id FROM Personel WHERE eposta = 'murat.koc@ornek.invalid'),
 'Aylık Okuma Kulübü',
 'Kitap değerlendirme etkinliği',
 NOW() + INTERVAL '10 day',
 NOW() + INTERVAL '10 day 2 hour',
 20, 'Planlandı');

-- Etkinlik katılımcıları
INSERT INTO Etkinlik_Katilimcilari
(etkinlik_id, uye_id, kayit_zamani, durum, katildi_mi)
VALUES
(1, 1, NOW(), 'Kayıtlı', FALSE),
(1, 2, NOW(), 'Kayıtlı', FALSE),
(1, 3, NOW(), 'Kayıtlı', FALSE),
(2, 4, NOW(), 'Kayıtlı', FALSE),
(2, 5, NOW(), 'Kayıtlı', FALSE);

-- Örnek aylık okuma istatistikleri
INSERT INTO Okuma_Istatistikleri
(uye_id, yil, ay, alinan_kitap_sayisi, zamaninda_iade_sayisi,
 geciken_iade_sayisi, masa_kullanim_saati, etkinlik_katilim_sayisi, puan)
VALUES
(1, 2026, 12, 8, 8, 0, 15.5, 2, 146),
(2, 2026, 12, 6, 5, 1, 10.0, 1, 97),
(3, 2026, 12, 10, 10, 0, 20.0, 3, 185),
(4, 2026, 12, 5, 4, 1, 8.0, 1, 80),
(5, 2026, 12, 7, 7, 0, 12.0, 2, 127);

-- Ayın ödülleri
INSERT INTO Ayin_Odulleri
(istatistik_id, odul_turu, verilme_tarihi, aciklama)
VALUES
(3, 'Ayın Okuru', CURRENT_DATE, 'En yüksek puana sahip üye'),
(3, 'En Düzenli Üye', CURRENT_DATE, 'Tüm kitaplarını zamanında teslim etti');