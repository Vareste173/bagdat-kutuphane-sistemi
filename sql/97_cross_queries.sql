-- =====================================================================
-- BAG-26 | Çapraz modül rapor sorguları (ORTAK DOSYA; install.sql'e dahil DEĞİLDİR, elle çalıştırılır)
-- Çalıştırma (depo kökünden):  psql -d bagdat_test -f sql/97_cross_queries.sql
-- Her alt görev sahibi kendi bölümünü "-- ===== Modül X odaklı sorgular =====" başlığıyla sona ekler.
-- Her sorgunun üstünde iş sorusu Türkçe tek cümleyle yazılıdır.
-- =====================================================================

-- ===== Modül 2 odaklı sorgular =====

-- M2-S1 | İş sorusu: Kütüphanede en çok ödünç alınan 10 kitap hangileri ve hangi kategoriye aittir? (katalog + dolaşım)
-- Not: sıra (RANK) eşitlikleri korur; eşit kitaplar aynı sırayı alır, liste kitap adına göre sıralanıp 10 satırla sınırlanır.
SELECT RANK() OVER (ORDER BY COUNT(*) DESC) AS sira,
       k.kitap_adi,
       kat.kategori_adi,
       COUNT(*) AS odunc_sayisi
  FROM Odunc_Islemleri o
  JOIN Kitap_Kopyalari kk ON kk.kopya_id    = o.kopya_id
  JOIN Kitaplar        k  ON k.kitap_id     = kk.kitap_id
  JOIN Kategoriler     kat ON kat.kategori_id = k.kategori_id
 GROUP BY k.kitap_id, k.kitap_adi, kat.kategori_adi
 ORDER BY odunc_sayisi DESC, k.kitap_adi
 LIMIT 10;

-- M2-S2 | İş sorusu: Hangi şubede nüshaların yüzde kaçı şu anda ödünçte (şube doluluk oranı)? [CTE]
-- Nüshası olmayan şube için oran 0 gösterilir (sıfıra bölme yok).
WITH sube_nusha AS (
    SELECT s.sube_id,
           s.sube_adi,
           COUNT(kk.kopya_id)                                   AS toplam_nusha,
           COUNT(kk.kopya_id) FILTER (WHERE kk.durum = 'Ödünçte') AS oduncte_nusha
      FROM Subeler s
      LEFT JOIN Kitap_Kopyalari kk ON kk.sube_id = s.sube_id
     GROUP BY s.sube_id, s.sube_adi
)
SELECT sube_adi,
       toplam_nusha,
       oduncte_nusha,
       CASE WHEN toplam_nusha = 0 THEN 0
            ELSE ROUND(100.0 * oduncte_nusha / toplam_nusha, 1) END AS doluluk_yuzdesi
  FROM sube_nusha
 ORDER BY doluluk_yuzdesi DESC, sube_adi;
