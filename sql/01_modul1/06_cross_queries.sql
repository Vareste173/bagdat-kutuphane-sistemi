-- =====================================================================
-- BAG-26 | Modül 1 odaklı çapraz modül sorguları (M1-S1, M1-S2)
-- Modül 1 (Medine) payı; ortak dosyanın "-- ===== Modül 1 ... =====" bölümüyle aynıdır.
-- Son birleştirmede aşağıdaki bölüm sql/97_cross_queries.sql dosyasının sonuna AYNEN eklenir.
-- =====================================================================

-- ===== Modül 1 odaklı sorgular =====

-- M1-S1 | İş sorusu: Üyelik tiplerinden hangisinin üyeleri, üye başına en çok ödünç alıyor? (üyelik + dolaşım) [CTE]
-- Not: üyesi olmayan tip de listelenir (üye başına ödünç NULL, sıfıra bölme yok); eşit değerler aynı sırayı alır.
WITH tip_ozet AS (
    SELECT t.uyelik_tipi_id,
           t.tip_adi,
           COUNT(DISTINCT u.uye_id) AS uye_sayisi,
           COUNT(o.odunc_id)        AS odunc_sayisi
      FROM Uyelik_Tipleri t
      LEFT JOIN Uyeler           u ON u.uyelik_tipi_id = t.uyelik_tipi_id
      LEFT JOIN Odunc_Islemleri  o ON o.uye_id         = u.uye_id
     GROUP BY t.uyelik_tipi_id, t.tip_adi
)
SELECT RANK() OVER (ORDER BY COALESCE(odunc_sayisi::numeric / NULLIF(uye_sayisi, 0), 0) DESC) AS sira,
       tip_adi,
       uye_sayisi,
       odunc_sayisi,
       ROUND(odunc_sayisi::numeric / NULLIF(uye_sayisi, 0), 2) AS uye_basina_odunc
  FROM tip_ozet
 ORDER BY sira, tip_adi;

-- M1-S2 | İş sorusu: En çok ödünç verme işlemi yapan 5 personel kimdir; hangi şubede ve hangi rolde çalışıyor? (personel + dolaşım)
SELECT p.ad || ' ' || p.soyad AS personel,
       r.rol_adi,
       s.sube_adi,
       COUNT(o.odunc_id)      AS verilen_odunc
  FROM Odunc_Islemleri o
  JOIN Personel p ON p.personel_id = o.veren_personel_id
  JOIN Roller   r ON r.rol_id      = p.rol_id
  JOIN Subeler  s ON s.sube_id     = p.sube_id
 GROUP BY p.personel_id, p.ad, p.soyad, r.rol_adi, s.sube_adi
 ORDER BY verilen_odunc DESC, personel
 LIMIT 5;
