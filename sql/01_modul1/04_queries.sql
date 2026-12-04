-- BAG-4: Modül 1 rapor sorguları. Veri değiştirmez.
SET client_encoding = 'UTF8';

-- 1) Üyelik tipine göre üye sayısı.
-- Beklenen: her tip için bir satır (üyesi olmayan tip 0 görünür).
SELECT t.tip_adi, COUNT(u.uye_id) AS uye_sayisi
FROM Uyelik_Tipleri t
LEFT JOIN Uyeler u ON u.uyelik_tipi_id = t.uyelik_tipi_id
GROUP BY t.tip_adi
ORDER BY uye_sayisi DESC, t.tip_adi;

-- 2) Şubeye göre personel sayısı.
-- Beklenen: her şube için bir satır ve çalışan sayısı.
SELECT s.sube_adi, COUNT(p.personel_id) AS personel_sayisi
FROM Subeler s
LEFT JOIN Personel p ON p.sube_id = s.sube_id
GROUP BY s.sube_adi
ORDER BY personel_sayisi DESC, s.sube_adi;

-- 3) Personel hiyerarşisi (recursive CTE): üstü olmayandan başlayıp aşağı iner.
-- Beklenen: yönetici seviye 1, ona bağlılar 2, onlara bağlılar 3.
WITH RECURSIVE hiyerarsi AS (
    SELECT personel_id, ad || ' ' || soyad AS ad_soyad, 1 AS seviye,
           (ad || ' ' || soyad)::text AS yol
    FROM Personel
    WHERE ust_personel_id IS NULL
    UNION ALL
    SELECT p.personel_id, p.ad || ' ' || p.soyad, h.seviye + 1,
           h.yol || ' > ' || p.ad || ' ' || p.soyad
    FROM Personel p
    JOIN hiyerarsi h ON p.ust_personel_id = h.personel_id
)
SELECT seviye, ad_soyad, yol
FROM hiyerarsi
ORDER BY yol;

-- 4) Önümüzdeki 1 yıl içinde süresi dolacak aktif kartlar.
-- Beklenen: bitişi en yakın olan en üstte.
SELECT u.ad, u.soyad, k.barkod_no, k.gecerlilik_bitis,
       k.gecerlilik_bitis - current_date AS kalan_gun
FROM Kutuphane_Kartlari k
JOIN Uyeler u ON u.uye_id = k.uye_id
WHERE k.durum = 'Aktif'
  AND k.gecerlilik_bitis BETWEEN current_date AND current_date + 365
ORDER BY k.gecerlilik_bitis, u.uye_id;

-- 5) Okunmamış bildirimler, üye bazında.
-- Beklenen: okunmamış bildirimi olan üyeler ve sayıları.
SELECT u.uye_id, u.ad, u.soyad, COUNT(b.bildirim_id) AS okunmamis,
       MAX(b.olusturma_zamani) AS son_bildirim
FROM Uyeler u
JOIN Bildirimler b ON b.uye_id = u.uye_id
WHERE b.okundu_mu = false
GROUP BY u.uye_id, u.ad, u.soyad
ORDER BY okunmamis DESC, u.uye_id;
