-- BAG-2: Modül 1 örnek verisi. Tüm kişiler uydurmadır.
SET client_encoding = 'UTF8';

-- Tekrar çalıştırılabilsin diye tablolar boşaltılır, numaralar 1'den başlar.
-- DİKKAT: CASCADE, bu kayıtlara bağlı diğer modül verilerini de siler.
TRUNCATE Uyelik_Tipleri, Subeler, Roller, Yetkiler, Rol_Yetkileri, Kullanicilar,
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

-- Roller: 1-3 personel türleri (1 Yönetici = Admin), 4 Yazar, 5 Üye, 6 Kullanıcı. Sıra önemli (kısıtlar bu numaralara bakar).
INSERT INTO Roller (rol_adi, yetki_aciklamasi)
VALUES ('Yönetici',    'Tüm yetkiler (Admin)'),
       ('Kütüphaneci', 'Ödünç, iade ve üye işlemleri'),
       ('Görevli',     'Raf ve salon işleri'),
       ('Yazar',       'Kitap yazarı (hesabı olmayan kayıt)'),
       ('Üye',         'Kütüphane üyesi'),
       ('Kullanıcı',   'Genel kullanıcı (yalnızca okuma)');

INSERT INTO Yetkiler (yetki_adi, aciklama)
VALUES ('Create', 'Kayıt oluşturma'),
       ('Read',   'Kayıt okuma'),
       ('Update', 'Kayıt güncelleme'),
       ('Delete', 'Kayıt silme');

-- Rol-yetki matrisi: Yönetici dört yetkiye, Kütüphaneci Create/Read/Update'e, Görevli Read/Update'e,
-- Yazar, Üye ve Kullanıcı yalnızca Read'e sahiptir.
INSERT INTO Rol_Yetkileri (rol_id, yetki_id)
SELECT r.rol_id, y.yetki_id
  FROM (VALUES ('Yönetici', 'Create'), ('Yönetici', 'Read'), ('Yönetici', 'Update'), ('Yönetici', 'Delete'),
               ('Kütüphaneci', 'Create'), ('Kütüphaneci', 'Read'), ('Kütüphaneci', 'Update'),
               ('Görevli', 'Read'), ('Görevli', 'Update'),
               ('Yazar', 'Read'), ('Üye', 'Read'), ('Kullanıcı', 'Read')) AS v(rol, yetki)
  JOIN Roller r   ON r.rol_adi = v.rol
  JOIN Yetkiler y ON y.yetki_adi = v.yetki;

-- 10 ad x 5 soyad = 50 üye (CROSS JOIN her adı her soyadla eşleştirir).
-- Üyeler önce eklenir: ortak numara dizisinde 1-50 üyelere, 51-56 personele düşer (rolü Üye olan görünüm: Uyeler).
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

-- Personel: üst personel, altındakinden önce eklenir; üst personel e-postayla bulunur (numaralar artık 51'den başlar).
INSERT INTO Personel (rol_id, sube_id, ust_personel_id, ad, soyad, eposta, sifre_hash, ise_baslama_tarihi)
VALUES (1, 1, NULL, 'Selin', 'Aksoy', 'selin.aksoy@ornek.invalid', 'sahte_hash', '2020-03-02');
INSERT INTO Personel (rol_id, sube_id, ust_personel_id, ad, soyad, eposta, sifre_hash, ise_baslama_tarihi)
SELECT 2, 1, personel_id, 'Murat', 'Koç', 'murat.koc@ornek.invalid', 'sahte_hash', DATE '2021-09-13'
  FROM Personel WHERE eposta = 'selin.aksoy@ornek.invalid';
INSERT INTO Personel (rol_id, sube_id, ust_personel_id, ad, soyad, eposta, sifre_hash, ise_baslama_tarihi)
SELECT 2, 2, personel_id, 'Derya', 'Şahin', 'derya.sahin@ornek.invalid', 'sahte_hash', DATE '2022-02-07'
  FROM Personel WHERE eposta = 'selin.aksoy@ornek.invalid';
INSERT INTO Personel (rol_id, sube_id, ust_personel_id, ad, soyad, eposta, sifre_hash, ise_baslama_tarihi)
SELECT 2, 3, personel_id, 'Burak', 'Aydın', 'burak.aydin@ornek.invalid', 'sahte_hash', DATE '2023-01-16'
  FROM Personel WHERE eposta = 'selin.aksoy@ornek.invalid';
INSERT INTO Personel (rol_id, sube_id, ust_personel_id, ad, soyad, eposta, sifre_hash, ise_baslama_tarihi)
SELECT 3, 1, personel_id, 'Gizem', 'Öztürk', 'gizem.ozturk@ornek.invalid', 'sahte_hash', DATE '2024-05-20'
  FROM Personel WHERE eposta = 'murat.koc@ornek.invalid';
INSERT INTO Personel (rol_id, sube_id, ust_personel_id, ad, soyad, eposta, sifre_hash, ise_baslama_tarihi)
SELECT 3, 2, personel_id, 'Okan', 'Çetin', 'okan.cetin@ornek.invalid', 'sahte_hash', DATE '2025-10-01'
  FROM Personel WHERE eposta = 'derya.sahin@ornek.invalid';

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
