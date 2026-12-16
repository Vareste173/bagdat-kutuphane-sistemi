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


-- ===== Modül 3 odaklı sorgular =====

-- M3-S1 | İş sorusu: Hangi üyelerin ne kadar ödenmemiş ceza borcu var ve bu üyeler hangi üyelik tipinde? (dolaşım + üyelik, alt sorgu)
-- Not: yalnızca 'Ödenmedi' ve 'Kısmi' cezalar sayılır; kalan borç = ceza tutarı - yapılan ödemeler (eksi olamaz).
SELECT u.uye_id,
       u.ad,
       u.soyad,
       ut.tip_adi,
       b.ceza_sayisi,
       b.odenmemis_toplam
  FROM Uyeler u
  JOIN Uyelik_Tipleri ut ON ut.uyelik_tipi_id = u.uyelik_tipi_id
  JOIN (
        SELECT o.uye_id,
               COUNT(*) AS ceza_sayisi,
               SUM(GREATEST(c.toplam_tutar - COALESCE(od.odenen, 0), 0)) AS odenmemis_toplam
          FROM Cezalar c
          JOIN Odunc_Islemleri o ON o.odunc_id = c.odunc_id
          LEFT JOIN (SELECT ceza_id, SUM(tutar) AS odenen
                       FROM Ceza_Odemeleri
                      GROUP BY ceza_id) od ON od.ceza_id = c.ceza_id
         WHERE c.odeme_durumu IN ('Ödenmedi', 'Kısmi')
         GROUP BY o.uye_id
       ) b ON b.uye_id = u.uye_id
 WHERE b.odenmemis_toplam > 0
 ORDER BY b.odenmemis_toplam DESC, u.uye_id;

-- M3-S2 | İş sorusu: Ayda kaç ödünç işlemi yapılmış ve bu sayı önceki aya göre ne kadar artmış ya da azalmış? (LAG)
-- Not: ödünç olmayan aylar da 0 ile gösterilir, böylece "önceki ay" gerçekten takvimdeki önceki aydır.
WITH aylar AS (
    SELECT generate_series(date_trunc('month', MIN(odunc_tarihi)::timestamp),
                           date_trunc('month', MAX(odunc_tarihi)::timestamp),
                           interval '1 month')::date AS ay
      FROM Odunc_Islemleri
), aylik AS (
    SELECT a.ay,
           COUNT(o.odunc_id) AS odunc_sayisi
      FROM aylar a
      LEFT JOIN Odunc_Islemleri o
             ON date_trunc('month', o.odunc_tarihi::timestamp)::date = a.ay
     GROUP BY a.ay
)
SELECT to_char(ay, 'YYYY-MM')                                   AS donem,
       odunc_sayisi,
       LAG(odunc_sayisi) OVER (ORDER BY ay)                     AS onceki_ay_odunc,
       odunc_sayisi - LAG(odunc_sayisi) OVER (ORDER BY ay)      AS degisim
  FROM aylik
 ORDER BY ay;
