-- =====================================================================
-- BAG-8 | Modül 2 rapor sorguları (5 adet)
-- Sorumlu: Hayrunnisa Sarı
-- =====================================================================

-- S1: Kategoriye göre kitap sayısı (en az 2 kitabı olan kategoriler). [JOIN + GROUP BY + HAVING]
-- Ne işe yarar: koleksiyonun hangi alanlarda yoğunlaştığını gösterir.
-- Beklenen: yaprak kategoriler (ör. Türk Romanı en üstte), kitap sayısına göre azalan.
SELECT kat.kategori_adi, COUNT(*) AS kitap_sayisi
  FROM Kategoriler kat
  JOIN Kitaplar k ON k.kategori_id = kat.kategori_id
 GROUP BY kat.kategori_id, kat.kategori_adi
HAVING COUNT(*) >= 2
 ORDER BY kitap_sayisi DESC, kat.kategori_adi;

-- S2: Yazara göre kitap sayısı (ilk 10).
-- Ne işe yarar: katalogda en çok eseri bulunan yazarları listeler.
-- Beklenen: en fazla 10 satır; çok kitaplı yazarlar (ör. Orhan Pamuk) başta.
SELECT y.ad || ' ' || y.soyad AS yazar, COUNT(*) AS kitap_sayisi
  FROM Yazarlar y
  JOIN Kitap_Yazar ky ON ky.yazar_id = y.yazar_id
 GROUP BY y.yazar_id, y.ad, y.soyad
 ORDER BY kitap_sayisi DESC, yazar
 LIMIT 10;

-- S3: Şubeye göre mevcut ('Rafta') ve toplam kopya sayısı.
-- Ne işe yarar: şubelerin ödünç verilebilir stoğunu karşılaştırır.
-- Beklenen: her şube için bir satır; mevcut <= toplam.
SELECT s.sube_adi,
       COUNT(kk.kopya_id) FILTER (WHERE kk.durum = 'Rafta') AS mevcut_kopya,
       COUNT(kk.kopya_id) AS toplam_kopya
  FROM Subeler s
  LEFT JOIN Kitap_Kopyalari kk ON kk.sube_id = s.sube_id
 GROUP BY s.sube_id, s.sube_adi
 ORDER BY mevcut_kopya DESC, s.sube_adi;

-- S4: Hiç kopyası olmayan kitaplar. [alt sorgu: NOT EXISTS]
-- Ne işe yarar: katalogda kayıtlı ama rafta fiziksel nüshası bulunmayan (sipariş bekleyen) kitapları bulur.
-- Beklenen: örnek veride 3 kitap (Vakıf serisi).
SELECT k.kitap_id, k.kitap_adi, k.isbn
  FROM Kitaplar k
 WHERE NOT EXISTS (SELECT 1 FROM Kitap_Kopyalari kk WHERE kk.kitap_id = k.kitap_id)
 ORDER BY k.kitap_adi;

-- S5: Yayınevine göre kitap dağılımı ve yüzdesi. [pencere fonksiyonu]
-- Ne işe yarar: katalogun yayınevleri arasındaki dengesini gösterir.
-- Beklenen: 10 yayınevi; yüzdelerin toplamı yaklaşık 100.
SELECT y.yayinevi_adi,
       COUNT(k.kitap_id) AS kitap_sayisi,
       ROUND(100.0 * COUNT(k.kitap_id) / SUM(COUNT(k.kitap_id)) OVER (), 1) AS yuzde
  FROM Yayinevleri y
  LEFT JOIN Kitaplar k ON k.yayinevi_id = y.yayinevi_id
 GROUP BY y.yayinevi_id, y.yayinevi_adi
 ORDER BY kitap_sayisi DESC, y.yayinevi_adi;
