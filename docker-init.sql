-- Docker ilk açılışta bu dosyayı otomatik çalıştırır (docker-compose.yml içindeki volume).
-- Repo container içinde /bagdat yoluna bağlanır.
\set ON_ERROR_STOP on
\echo '>> BAGDAT kurulumu basliyor (4 modul, 28 tablo)'

\ir /bagdat/sql/install.sql

-- Modül 1'in v_uye_ozet görünümü henüz sql/98_views.sql içine birleştirilmediği için
-- install.sql onu kurmuyor. Burada ayrıca yüklenir (tekrar çalışması zararsızdır).
\echo '>> Modul 1 gorunumu (v_uye_ozet) yukleniyor'
\ir /bagdat/sql/01_modul1/05_views.sql

\echo '>> HAZIR: Adminer http://localhost:8080'
