-- =====================================================================
-- BAG-25 | Modüller arası görünümler (ORTAK DOSYA)
-- Her alt görev sahibi kendi bölümünü aşağıya "-- ===== Modül X görünümleri =====" başlığıyla ekler.
-- install.sql içinde mantık ve seed dosyalarından sonra kurulur. Her görünümün amacı yorumla yazılıdır.
-- =====================================================================

-- ===== Modül 2 görünümleri =====

-- v_envanter_ozet: kitap ve şube bazında envanter durumu (stok yönetimi için).
-- Kolonlar: toplam nüsha, rafta (ödünç verilebilir) nüsha, ödünçte olan nüsha, diğer (rezerve, hasarlı, kayıp, bakımda).
-- v_kitap_arama'dan farkı: o görünüm ARAMA içindir (yazarlar, kategori, yalnızca mevcut kopya sayısı, kopyasız kitabı da gösterir);
-- bu görünüm ENVANTER içindir (durum kırılımı ve toplam) ve yalnızca en az bir nüshası olan kitap-şube çiftlerini listeler.
DROP VIEW IF EXISTS v_envanter_ozet;
CREATE VIEW v_envanter_ozet AS
SELECT k.kitap_id,
       k.kitap_adi,
       s.sube_id,
       s.sube_adi,
       COUNT(*)                                                       AS toplam_nusha,
       COUNT(*) FILTER (WHERE kk.durum = 'Rafta')                     AS rafta_nusha,
       COUNT(*) FILTER (WHERE kk.durum = 'Ödünçte')                   AS oduncte_nusha,
       COUNT(*) FILTER (WHERE kk.durum NOT IN ('Rafta', 'Ödünçte'))   AS diger_nusha
  FROM Kitap_Kopyalari kk
  JOIN Kitaplar k ON k.kitap_id = kk.kitap_id
  JOIN Subeler  s ON s.sube_id  = kk.sube_id
 GROUP BY k.kitap_id, k.kitap_adi, s.sube_id, s.sube_adi;


-- ===== Modül 3 görünümleri =====

-- v_geciken_kitaplar: iade edilmemiş ve son teslim tarihi geçmiş ödünç kayıtları (gecikme takibi için).
-- Kural: teslim_edildigi_tarih boş VE son_teslim_tarihi < bugün. 'Kayıp' kayıtlar gecikme sayılmaz.
-- durum henüz 'Gecikmiş'e çevrilmemiş (hâlâ 'Aktif') kayıtlar da listelenir.
-- gecikme_gun: bugün ile son teslim tarihi arasındaki gün farkı.
DROP VIEW IF EXISTS v_geciken_kitaplar;
CREATE VIEW v_geciken_kitaplar AS
SELECT o.odunc_id,
       o.uye_id,
       k.kitap_id,
       k.kitap_adi,
       kk.kopya_id,
       kk.barkod,
       s.sube_id,
       s.sube_adi,
       o.odunc_tarihi,
       o.son_teslim_tarihi,
       (CURRENT_DATE - o.son_teslim_tarihi) AS gecikme_gun,
       o.uzatma_sayisi
  FROM Odunc_Islemleri o
  JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id
  JOIN Kitaplar        k  ON k.kitap_id  = kk.kitap_id
  JOIN Subeler         s  ON s.sube_id   = kk.sube_id
 WHERE o.teslim_edildigi_tarih IS NULL
   AND o.durum IN ('Aktif', 'Gecikmiş')
   AND o.son_teslim_tarihi < CURRENT_DATE;