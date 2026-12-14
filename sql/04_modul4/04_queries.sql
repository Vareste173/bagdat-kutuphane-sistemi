-- ============================================================
-- Modül 4 rapor sorguları
-- ============================================================

-- S1: Çalışma salonlarının kapasitesi
SELECT salon_adi, kapasite, durum
FROM Calisma_Salonlari
ORDER BY kapasite DESC;


-- S2: Salonlara göre masa sayısı
SELECT
    s.salon_adi,
    COUNT(m.masa_id) AS masa_sayisi
FROM Calisma_Salonlari s
LEFT JOIN Masalar m ON m.salon_id = s.salon_id
GROUP BY s.salon_id, s.salon_adi
ORDER BY masa_sayisi DESC;


-- S3: Etkinliklere kayıtlı üye sayısı
SELECT
    e.baslik,
    COUNT(k.uye_id) FILTER (WHERE k.durum = 'Kayıtlı') AS katilimci_sayisi
FROM Etkinlikler e
LEFT JOIN Etkinlik_Katilimcilari k ON k.etkinlik_id = e.etkinlik_id
GROUP BY e.etkinlik_id, e.baslik
ORDER BY katilimci_sayisi DESC;


-- S4: En yüksek puanlı üyeler
SELECT
    u.uye_id,
    u.ad,
    u.soyad,
    o.puan
FROM Okuma_Istatistikleri o
JOIN Uyeler u ON u.uye_id = o.uye_id
ORDER BY o.puan DESC;


-- S5: Verilen ödüller ve ilgili üyeler
SELECT
    a.odul_turu,
    a.verilme_tarihi,
    u.ad,
    u.soyad
FROM Ayin_Odulleri a
JOIN Okuma_Istatistikleri o ON o.istatistik_id = a.istatistik_id
JOIN Uyeler u ON u.uye_id = o.uye_id
ORDER BY a.verilme_tarihi DESC;


-- S6: Salonların anlık doluluk durumu
SELECT
    sube_adi,
    salon_adi,
    salon_durumu,
    kapasite,
    dolu_masa_sayisi,
    dolu_koltuk_sayisi,
    doluluk_yuzdesi
FROM v_salon_doluluk
ORDER BY doluluk_yuzdesi DESC, salon_adi;
