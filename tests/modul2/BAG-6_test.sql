-- BAG-6 testleri: Modül 2 örnek verisi (sayılar, bütünlük, Türkçe karakter)
BEGIN;
DO $$
DECLARE v INTEGER;
BEGIN
    -- Asgari sayılar
    SELECT count(*) INTO v FROM Kitaplar;        IF v < 100 THEN RAISE EXCEPTION 'TEST BASARISIZ: en az 100 kitap bekleniyordu, var: %', v; END IF;
    SELECT count(*) INTO v FROM Yazarlar;        IF v < 40  THEN RAISE EXCEPTION 'TEST BASARISIZ: en az 40 yazar bekleniyordu, var: %', v; END IF;
    SELECT count(*) INTO v FROM Yayinevleri;     IF v < 10  THEN RAISE EXCEPTION 'TEST BASARISIZ: en az 10 yayınevi bekleniyordu, var: %', v; END IF;
    SELECT count(*) INTO v FROM Kitap_Kopyalari; IF v < 200 THEN RAISE EXCEPTION 'TEST BASARISIZ: en az 200 kopya bekleniyordu, var: %', v; END IF;
    RAISE NOTICE 'OK: asgari satır sayıları sağlandı';

    -- Her kitabın en az bir yazarı var
    SELECT count(*) INTO v FROM Kitaplar k
     WHERE NOT EXISTS (SELECT 1 FROM Kitap_Yazar ky WHERE ky.kitap_id = k.kitap_id);
    IF v <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: yazarsız kitap sayısı = %', v; END IF;
    RAISE NOTICE 'OK: her kitabın yazarı var';

    -- Her kopya geçerli bir rafa ve o rafın şubesine bağlı
    SELECT count(*) INTO v FROM Kitap_Kopyalari kk
      LEFT JOIN Raflar r ON r.raf_id = kk.raf_id AND r.sube_id = kk.sube_id
     WHERE r.raf_id IS NULL;
    IF v <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: rafı/şubesi tutarsız kopya sayısı = %', v; END IF;
    RAISE NOTICE 'OK: her kopya kendi şubesindeki bir rafa bağlı';

    -- Her şubede en az 8 raf
    SELECT count(*) INTO v FROM Subeler s
     WHERE (SELECT count(*) FROM Raflar r WHERE r.sube_id = s.sube_id) < 8;
    IF v <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: 8 rafı olmayan şube sayısı = %', v; END IF;
    RAISE NOTICE 'OK: her şubede en az 8 raf var';

    -- Kategori ağacı en az 3 seviye
    WITH RECURSIVE a AS (
        SELECT kategori_id, 1 AS seviye FROM Kategoriler WHERE ust_kategori_id IS NULL
        UNION ALL
        SELECT c.kategori_id, a.seviye + 1 FROM Kategoriler c JOIN a ON c.ust_kategori_id = a.kategori_id)
    SELECT max(seviye) INTO v FROM a;
    IF v < 3 THEN RAISE EXCEPTION 'TEST BASARISIZ: kategori ağacı % seviye, en az 3 bekleniyordu', v; END IF;
    RAISE NOTICE 'OK: kategori ağacı % seviye', v;

    -- Bir kitabın birden fazla kopyası farklı şubelerde (en az 2 şube varsa)
    IF (SELECT count(*) FROM Subeler) >= 2 THEN
        SELECT count(*) INTO v FROM (SELECT kitap_id FROM Kitap_Kopyalari GROUP BY kitap_id HAVING count(DISTINCT sube_id) >= 2) t;
        IF v = 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: farklı şubelerde kopyası olan kitap yok'; END IF;
        RAISE NOTICE 'OK: % kitabın kopyası birden fazla şubede', v;
    END IF;

    -- Türkçe karakterler bozulmamış
    SELECT count(*) INTO v FROM Kitaplar WHERE kitap_adi IN ('Kürk Mantolu Madonna', 'Çalıkuşu', 'Şato', 'İnce Memed');
    IF v <> 4 THEN RAISE EXCEPTION 'TEST BASARISIZ: Türkçe karakterli başlıklar doğru görünmüyor (bulunan: %)', v; END IF;
    SELECT count(*) INTO v FROM Kitaplar WHERE position(chr(65533) IN kitap_adi) > 0;
    IF v <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: bozuk karakterli başlık sayısı = %', v; END IF;
    RAISE NOTICE 'OK: Türkçe karakterler doğru';
END $$;
ROLLBACK;
