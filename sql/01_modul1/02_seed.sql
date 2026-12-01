-- BAG-2: Modül 1 örnek verisi. Tüm kişiler uydurmadır.
SET client_encoding = 'UTF8';

-- Tekrar çalıştırılabilsin diye tablolar boşaltılır, numaralar 1'den başlar.
-- DİKKAT: CASCADE, bu kayıtlara bağlı diğer modül verilerini de siler.
TRUNCATE Uyelik_Tipleri, Subeler, Roller, Uyeler, Personel,
         Kutuphane_Kartlari, Bildirimler, Denetim_Loglari RESTART IDENTITY CASCADE;

INSERT INTO Uyelik_Tipleri
  (tip_adi, max_kitap_hakki, max_odunc_gun, max_uzatma_sayisi, max_rezervasyon_saat, gunluk_ceza_tutari)
VALUES ('Öğrenci',      3, 15, 3, 4, 1.50),
       ('Akademisyen', 10, 30, 5, 6, 1.00),
       ('Misafir',      2,  7, 0, 2, 2.00);

INSERT INTO Subeler (sube_adi, sehir, acilis_saati, kapanis_saati)
VALUES ('Merkez Kütüphane', 'Bursa',    '08:00', '22:00'),
       ('Kampüs Şubesi',    'Bursa',    '09:00', '20:00'),
       ('Çarşı Şubesi',     'İstanbul', '09:00', '18:00');

INSERT INTO Roller (rol_adi, yetki_aciklamasi)
VALUES ('Yönetici',    'Tüm yetkiler'),
       ('Kütüphaneci', 'Ödünç, iade ve üye işlemleri'),
       ('Görevli',     'Raf ve salon işleri');

-- Sıra önemli: üst personel, altındakinden önce eklenir.
INSERT INTO Personel (rol_id, sube_id, ust_personel_id, ad, soyad, eposta, sifre_hash, ise_baslama_tarihi)
VALUES (1, 1, NULL, 'Selin',  'Aksoy', 'selin.aksoy@ornek.invalid',  'sahte_hash', '2020-03-02'),
       (2, 1, 1,    'Murat',  'Koç',   'murat.koc@ornek.invalid',    'sahte_hash', '2021-09-13'),
       (2, 2, 1,    'Derya',  'Şahin', 'derya.sahin@ornek.invalid',  'sahte_hash', '2022-02-07'),
       (2, 3, 1,    'Burak',  'Aydın', 'burak.aydin@ornek.invalid',  'sahte_hash', '2023-01-16'),
       (3, 1, 2,    'Gizem',  'Öztürk','gizem.ozturk@ornek.invalid', 'sahte_hash', '2024-05-20'),
       (3, 2, 3,    'Okan',   'Çetin', 'okan.cetin@ornek.invalid',   'sahte_hash', '2025-10-01');

-- 10 ad x 5 soyad = 50 üye (CROSS JOIN her adı her soyadla eşleştirir).
INSERT INTO Uyeler (uyelik_tipi_id, kayit_sube_id, ad, soyad, eposta, sifre_hash, kayit_tarihi)
SELECT (a.no + s.no) % 3 + 1,
       (a.no + s.no * 2) % 3 + 1,
       a.ad,
       s.soyad,
       'uye' || ((s.no - 1) * 10 + a.no) || '@ornek.invalid',
       'sahte_hash',
       DATE '2025-09-01' + (s.no - 1) * 10 + a.no
FROM (VALUES (1,'Ayşe'), (2,'Mehmet'), (3,'Zeynep'), (4,'Ali'), (5,'Elif'),
             (6,'Can'), (7,'Şeyma'), (8,'Emre'), (9,'İlayda'), (10,'Ömer')) AS a(no, ad)
CROSS JOIN (VALUES (1,'Yılmaz'), (2,'Kaya'), (3,'Demir'), (4,'Çelik'), (5,'Güneş')) AS s(no, soyad)
ORDER BY s.no, a.no;

-- Her üyeye bir aktif kart.
INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi, gecerlilik_bitis)
SELECT uye_id, 'KART-' || (1000 + uye_id), kayit_tarihi, kayit_tarihi + 730
FROM Uyeler
ORDER BY uye_id;

-- İlk 5 üyenin eski (kaybolmuş) kartı da var.
INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi, durum)
SELECT uye_id, 'ESKI-' || (1000 + uye_id), kayit_tarihi, 'Kayıp'
FROM Uyeler
WHERE uye_id <= 5;

-- 24 bildirim; çift numaralı üyelerinki okunmuş.
INSERT INTO Bildirimler (uye_id, tur, baslik, mesaj, kanal, okundu_mu)
SELECT uye_id, 'Genel', 'Hoş geldiniz', 'Kütüphane üyeliğiniz oluşturuldu.', 'E-posta', uye_id % 2 = 0
FROM Uyeler
WHERE uye_id <= 24;
