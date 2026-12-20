-- =====================================================================
-- BAG-7 | Nüsha kısıtları, arama görünümü ve indeksler (Modül 2)
-- Sorumlu: Hayrunnisa Sarı | Bağımlılık: BAG-5
-- Not: Kitap_Kopyalari.durum CHECK kısıtı (ck_kopya_durum) BAG-5 DDL'inde tanımlı;
-- burada tekrar eklenmez, test dosyası onu doğrular.
-- 'Rafta' durumu "mevcut" anlamına gelir.
-- =====================================================================

-- Arama ve birleştirme için indeksler (neden: kitap adı/yazar araması ve şube bazlı sayım hızlansın).
CREATE INDEX IF NOT EXISTS ix_kitap_adi_lower      ON Kitaplar (lower(kitap_adi) text_pattern_ops);
CREATE INDEX IF NOT EXISTS ix_yazar_soyad_ad_lower ON Kullanicilar (lower(soyad), lower(ad)) WHERE rol_id = 4;
CREATE INDEX IF NOT EXISTS ix_kitap_kategori       ON Kitaplar (kategori_id);
CREATE INDEX IF NOT EXISTS ix_kitap_yazar_yazar    ON Kitap_Yazar (yazar_id);
CREATE INDEX IF NOT EXISTS ix_kopya_kitap_sube_durum ON Kitap_Kopyalari (kitap_id, sube_id, durum);

-- pg_trgm kuruluysa (00_setup.sql, BAG-18) benzerlik/ILIKE araması için trigram indeksleri eklenir;
-- kurulu değilse atlanır ve install.sql hata vermez.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_trgm') THEN
        EXECUTE 'CREATE INDEX IF NOT EXISTS ix_kitap_adi_trgm ON Kitaplar USING gin (kitap_adi gin_trgm_ops)';
        EXECUTE 'CREATE INDEX IF NOT EXISTS ix_yazar_ad_trgm  ON Kullanicilar USING gin ((ad || '' '' || soyad) gin_trgm_ops) WHERE rol_id = 4';
    ELSE
        RAISE NOTICE 'pg_trgm kurulu değil: trigram indeksleri atlandı';
    END IF;
END $$;

-- v_kategori_agaci: kategori ağacını kökten yapraklara sıralı listeler (recursive CTE).
-- Kolonlar: seviye (kök=1), yol ("Edebiyat > Roman > Türk Romanı"), sira_yolu (sıralama anahtarı).
DROP VIEW IF EXISTS v_kategori_agaci;
CREATE VIEW v_kategori_agaci AS
WITH RECURSIVE agac AS (
    SELECT kategori_id, ust_kategori_id, kategori_adi,
           1 AS seviye,
           kategori_adi::text AS yol,
           ARRAY[kategori_id] AS sira_yolu
      FROM Kategoriler
     WHERE ust_kategori_id IS NULL
    UNION ALL
    SELECT c.kategori_id, c.ust_kategori_id, c.kategori_adi,
           a.seviye + 1,
           a.yol || ' > ' || c.kategori_adi,
           a.sira_yolu || c.kategori_id
      FROM Kategoriler c
      JOIN agac a ON c.ust_kategori_id = a.kategori_id
)
SELECT kategori_id, ust_kategori_id, kategori_adi, seviye, yol, sira_yolu
  FROM agac
 ORDER BY sira_yolu;

-- v_kitap_arama: kitap adı, yazarlar (tek hücre), kategori ve şube bazında mevcut ('Rafta') kopya sayısı.
-- Hiç kopyası olmayan kitap sube_id/sube_adi NULL ve mevcut_kopya_sayisi = 0 ile görünür.
DROP VIEW IF EXISTS v_kitap_arama;
CREATE VIEW v_kitap_arama AS
SELECT k.kitap_id,
       k.kitap_adi,
       k.isbn,
       ya.yazarlar,
       kat.kategori_adi,
       s.sube_id,
       s.sube_adi,
       COUNT(kk.kopya_id) FILTER (WHERE kk.durum = 'Rafta') AS mevcut_kopya_sayisi
  FROM Kitaplar k
  JOIN Kategoriler kat ON kat.kategori_id = k.kategori_id
  LEFT JOIN LATERAL (
        SELECT string_agg(y.ad || ' ' || y.soyad, ', ' ORDER BY ky.yazar_sirasi, y.soyad) AS yazarlar
          FROM Kitap_Yazar ky
          JOIN Yazarlar y ON y.yazar_id = ky.yazar_id
         WHERE ky.kitap_id = k.kitap_id
  ) ya ON TRUE
  LEFT JOIN Kitap_Kopyalari kk ON kk.kitap_id = k.kitap_id
  LEFT JOIN Subeler s ON s.sube_id = kk.sube_id
 GROUP BY k.kitap_id, k.kitap_adi, k.isbn, ya.yazarlar, kat.kategori_adi, s.sube_id, s.sube_adi;
