-- =====================================================================
-- BAG-22 | Roller ve yetkiler (GRANT/REVOKE)
-- Sorumlu: Hayrunnisa Sarı | Bağımlılık: BAG-19 (tüm nesneler oluştuktan sonra çalışır)
-- Roller: uye_rol (okuma + kendi rezervasyonu), personel_rol (ödünç/iade/rezervasyon), yonetici_rol (tam yetki)
-- Tablo ve yordam adları plandaki isimlerdir; bulunmayan nesne NOTICE ile atlanır (test dosyası katı kontrol eder).
-- Tekrar çalıştırılabilir: roller yoksa oluşturulur, yetkiler önce sıfırlanıp yeniden verilir.
-- Not: Roller küme geneli olduğu için veritabanı silinse de kalır; bu yüzden IF NOT EXISTS kontrolü vardır.
-- =====================================================================

DO $$
DECLARE r TEXT;
BEGIN
    FOREACH r IN ARRAY ARRAY['uye_rol', 'personel_rol', 'yonetici_rol'] LOOP
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            EXECUTE format('CREATE ROLE %I NOLOGIN', r);
        END IF;
    END LOOP;
END $$;

-- Başlangıç: önceki yetkileri sıfırla (tekrar çalıştırma güvenli olsun)
REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM uye_rol, personel_rol, yonetici_rol;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM uye_rol, personel_rol, yonetici_rol;
-- Yordamlar varsayılan olarak herkese açıktır; herkesten alınıp yalnızca ilgili rollere verilir.
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, uye_rol, personel_rol, yonetici_rol;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

GRANT USAGE ON SCHEMA public TO uye_rol, personel_rol, yonetici_rol;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO uye_rol, personel_rol, yonetici_rol;

-- ---------------------------------------------------------------------
-- yonetici_rol: tam yetki; tek istisna denetim kaydı (log) değiştirilemez/silinemez
-- ---------------------------------------------------------------------
GRANT ALL ON ALL TABLES IN SCHEMA public TO yonetici_rol;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO yonetici_rol;
REVOKE UPDATE, DELETE, TRUNCATE ON Denetim_Loglari FROM yonetici_rol;   -- denetim izi bozulmasın

-- ---------------------------------------------------------------------
-- uye_rol: katalog ve alan bilgisini okur; yalnızca kendi rezervasyonlarını yapar
-- ---------------------------------------------------------------------
DO $$
DECLARE t TEXT;
BEGIN
    FOREACH t IN ARRAY ARRAY['kitaplar','yazarlar','kitap_yazar','kategoriler','yayinevleri','kitap_kopyalari',
                             'raflar','subeler','calisma_salonlari','masalar','etkinlikler','uyelik_tipleri',
                             'v_kitap_arama','v_kategori_agaci'] LOOP
        IF to_regclass('public.' || t) IS NOT NULL THEN
            EXECUTE format('GRANT SELECT ON %I TO uye_rol', t);
        ELSE
            RAISE NOTICE 'atlandı (yok): %', t;
        END IF;
    END LOOP;

    -- Kendi rezervasyonları: ekleme/okuma/güncelleme (iptal); silme yok
    FOREACH t IN ARRAY ARRAY['masa_rezervasyonlari','kitap_rezervasyonlari'] LOOP
        IF to_regclass('public.' || t) IS NOT NULL THEN
            EXECUTE format('GRANT SELECT, INSERT, UPDATE ON %I TO uye_rol', t);
        ELSE
            RAISE NOTICE 'atlandı (yok): %', t;
        END IF;
    END LOOP;
    IF to_regclass('public.etkinlik_katilimcilari') IS NOT NULL THEN
        GRANT SELECT, INSERT ON etkinlik_katilimcilari TO uye_rol;
    END IF;
END $$;

-- ---------------------------------------------------------------------
-- personel_rol: tüm tabloları okur (şifre hash'i hariç); dolaşım kayıtlarına yordamlarla yazar; silme yok
-- ---------------------------------------------------------------------
GRANT SELECT ON ALL TABLES IN SCHEMA public TO personel_rol;
DO $$
DECLARE t TEXT; kolonlar TEXT;
BEGIN
    -- Hassas tablolar: şifre hash'i sütunu dışında sütun bazlı okuma; denetim kaydı hiç okunamaz
    FOREACH t IN ARRAY ARRAY['uyeler', 'personel'] LOOP
        IF to_regclass('public.' || t) IS NOT NULL THEN
            EXECUTE format('REVOKE SELECT ON %I FROM personel_rol', t);
            SELECT string_agg(quote_ident(column_name), ', ' ORDER BY ordinal_position) INTO kolonlar
              FROM information_schema.columns
             WHERE table_schema = 'public' AND table_name = t AND column_name <> 'sifre_hash';
            EXECUTE format('GRANT SELECT (%s) ON %I TO personel_rol', kolonlar, t);
            IF t = 'uyeler' THEN
                EXECUTE format('GRANT SELECT (%s) ON %I TO uye_rol', kolonlar, t);   -- yordamlar üyelik tipini okuyabilsin
            END IF;
        END IF;
    END LOOP;
    REVOKE SELECT ON Denetim_Loglari FROM personel_rol;

    -- Yordamların (yetki sahibi çağıranın yetkisiyle çalışırsa) gerektirdiği yazma yetkileri; DELETE verilmez
    FOREACH t IN ARRAY ARRAY['odunc_islemleri','odunc_uzatmalar','kitap_rezervasyonlari','cezalar','ceza_odemeleri',
                             'hasar_kayitlari','masa_rezervasyonlari','etkinlik_katilimcilari','bildirimler'] LOOP
        IF to_regclass('public.' || t) IS NOT NULL THEN
            EXECUTE format('GRANT INSERT, UPDATE ON %I TO personel_rol', t);
        ELSE
            RAISE NOTICE 'atlandı (yok): %', t;
        END IF;
    END LOOP;
    IF to_regclass('public.kitap_kopyalari') IS NOT NULL THEN
        GRANT UPDATE ON kitap_kopyalari TO personel_rol;   -- ödünç/iade kopya durumunu değiştirir
    END IF;
END $$;

-- ---------------------------------------------------------------------
-- Yordam yetkileri (imzadan bağımsız: ada göre bulunur)
-- ---------------------------------------------------------------------
DO $$
DECLARE r RECORD; p TEXT;
BEGIN
    -- personel_rol: dolaşım yordamları + masa/etkinlik işlemleri
    FOREACH p IN ARRAY ARRAY['sp_odunc_ver','sp_iade_al','sp_sure_uzat','sp_masa_rezervasyon_olustur','sp_etkinlik_kayit_ol'] LOOP
        FOR r IN SELECT pr.oid::regprocedure AS imza FROM pg_proc pr JOIN pg_namespace n ON n.oid = pr.pronamespace
                  WHERE n.nspname = 'public' AND pr.prokind = 'f' AND pr.proname = p LOOP
            EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO personel_rol', r.imza);
        END LOOP;
    END LOOP;
    -- uye_rol: yalnızca kendi masa rezervasyonu ve etkinlik kaydı
    FOREACH p IN ARRAY ARRAY['sp_masa_rezervasyon_olustur','sp_etkinlik_kayit_ol'] LOOP
        FOR r IN SELECT pr.oid::regprocedure AS imza FROM pg_proc pr JOIN pg_namespace n ON n.oid = pr.pronamespace
                  WHERE n.nspname = 'public' AND pr.prokind = 'f' AND pr.proname = p LOOP
            EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO uye_rol', r.imza);
        END LOOP;
    END LOOP;
    -- sp_rezervasyon_kapat ve sp_aylik_istatistik_guncelle yalnızca yonetici_rol'dedir (yukarıdaki GRANT ALL ... FUNCTIONS)
END $$;

-- ---------------------------------------------------------------------
-- Satır düzeyi güvenlik: uye_rol yalnızca oturumda tanımlı üyenin kayıtlarını görür/ekler
-- Kullanım: uygulama bağlanınca  SET bagdat.uye_id = '<uye_id>';  sonra  SET ROLE uye_rol;
-- Tablo sahibi ve süper kullanıcı RLS'den muaftır; personel/yönetici rollerine açıkça izin verilir.
-- ---------------------------------------------------------------------
DO $$
DECLARE t TEXT;
BEGIN
    FOREACH t IN ARRAY ARRAY['masa_rezervasyonlari','kitap_rezervasyonlari','etkinlik_katilimcilari'] LOOP
        IF to_regclass('public.' || t) IS NULL THEN
            RAISE NOTICE 'atlandı (yok): %', t;
            CONTINUE;
        END IF;
        BEGIN
            EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', t);
            EXECUTE format('DROP POLICY IF EXISTS pol_uye_kendi ON %I', t);
            EXECUTE format('DROP POLICY IF EXISTS pol_personel_hepsi ON %I', t);
            EXECUTE format($f$CREATE POLICY pol_uye_kendi ON %I TO uye_rol
                USING (uye_id = NULLIF(current_setting('bagdat.uye_id', true), '')::int)
                WITH CHECK (uye_id = NULLIF(current_setting('bagdat.uye_id', true), '')::int)$f$, t);
            EXECUTE format('CREATE POLICY pol_personel_hepsi ON %I TO personel_rol, yonetici_rol USING (true) WITH CHECK (true)', t);
        EXCEPTION WHEN undefined_column THEN
            RAISE NOTICE 'RLS atlandı (uye_id sütunu yok): %', t;
        END;
    END LOOP;
END $$;
