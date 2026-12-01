-- BAG-2 testleri. 02_seed.sql çalıştırıldıktan sonra çalıştırılır; veri değiştirmez.
BEGIN;
DO $$
BEGIN
  -- Asgari satır sayıları
  IF (SELECT COUNT(*) FROM Uyelik_Tipleri) < 3
     OR (SELECT COUNT(*) FROM Subeler) < 3
     OR (SELECT COUNT(*) FROM Roller) < 3
     OR (SELECT COUNT(*) FROM Personel) < 6
     OR (SELECT COUNT(*) FROM Uyeler) < 50
     OR (SELECT COUNT(*) FROM Bildirimler) < 20 THEN
    RAISE EXCEPTION 'TEST BASARISIZ: satir sayisi eksik';
  END IF;
  RAISE NOTICE 'OK: satir sayilari yeterli';

  -- Yetim kayıt: boş olmayan her yabancı anahtarın karşılığı olmalı
  IF EXISTS (SELECT 1 FROM Uyeler u LEFT JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
             WHERE t.uyelik_tipi_id IS NULL)
     OR EXISTS (SELECT 1 FROM Uyeler u LEFT JOIN Subeler s ON s.sube_id = u.kayit_sube_id
             WHERE u.kayit_sube_id IS NOT NULL AND s.sube_id IS NULL)
     OR EXISTS (SELECT 1 FROM Personel p LEFT JOIN Roller r ON r.rol_id = p.rol_id
             LEFT JOIN Subeler s ON s.sube_id = p.sube_id
             WHERE r.rol_id IS NULL OR s.sube_id IS NULL)
     OR EXISTS (SELECT 1 FROM Personel p LEFT JOIN Personel ust ON ust.personel_id = p.ust_personel_id
             WHERE p.ust_personel_id IS NOT NULL AND ust.personel_id IS NULL)
     OR EXISTS (SELECT 1 FROM Kutuphane_Kartlari k LEFT JOIN Uyeler u ON u.uye_id = k.uye_id
             WHERE u.uye_id IS NULL)
     OR EXISTS (SELECT 1 FROM Bildirimler b LEFT JOIN Uyeler u ON u.uye_id = b.uye_id
             WHERE u.uye_id IS NULL) THEN
    RAISE EXCEPTION 'TEST BASARISIZ: yetim kayit var';
  END IF;
  RAISE NOTICE 'OK: yetim kayit yok';

  IF EXISTS (SELECT uye_id FROM Kutuphane_Kartlari WHERE durum = 'Aktif'
             GROUP BY uye_id HAVING COUNT(*) > 1) THEN
    RAISE EXCEPTION 'TEST BASARISIZ: birden fazla aktif kart';
  END IF;
  IF EXISTS (SELECT 1 FROM Uyeler u LEFT JOIN Kutuphane_Kartlari k
             ON k.uye_id = u.uye_id AND k.durum = 'Aktif' WHERE k.kart_id IS NULL) THEN
    RAISE EXCEPTION 'TEST BASARISIZ: aktif karti olmayan uye var';
  END IF;
  RAISE NOTICE 'OK: her uyenin tam bir aktif karti var';
END $$;
ROLLBACK;
