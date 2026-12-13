-- =====================================================================
-- BAG-19 | install.sql: dört modülü doğru bağımlılık sırasıyla tek komutla kurar
-- Sorumlu: Hayrunnisa Sarı
-- Kullanım (depo kökünden):  psql -d bagdat -v ON_ERROR_STOP=1 -q -f sql/install.sql
-- \ir yolları bu dosyanın klasörüne görelidir; psql hangi klasörden çalıştırılırsa çalıştırılsın çalışır.
-- Not: Veritabanı önceden oluşturulmuş olmalıdır (createdb). Tekrar kurmak için veritabanını silip yeniden oluşturun.
-- =====================================================================
\set ON_ERROR_STOP on
\echo '== 00 kurulum (eklentiler)'
\ir 00_setup.sql

\echo '== DDL: tablolar (bağımlılık sırası: M1 -> M2 -> M3 -> M4)'
\ir 01_modul1/01_ddl.sql
\ir 02_modul2/01_ddl.sql
\ir 03_modul3/01_ddl.sql
\ir 04_modul4/01_ddl.sql

\echo '== Mantık: tetikleyiciler, görünümler, yordamlar'
\ir 01_modul1/03_logic.sql
\ir 02_modul2/03_logic.sql
\ir 03_modul3/03_procedures.sql
\ir 03_modul3/04_jobs_queries.sql
\ir 04_modul4/03_logic.sql

\echo '== Örnek veri (M1 -> M2 -> M3 -> M4; sonraki modül öncekilere referans verir)'
\ir 01_modul1/02_seed.sql
\ir 02_modul2/02_seed.sql
\ir 03_modul3/02_seed.sql
\ir 04_modul4/02_seed.sql

-- Ortak görünümler (BAG-25): sql/98_views.sql depoya girince aşağıdaki satırın başındaki -- işaretini kaldırın.
-- \ir 98_views.sql

-- BAG-22 birleşince yukarıdaki iki satırın başındaki -- işaretini kaldırın.
--\echo '== Roller ve yetkiler (BAG-22): en sonda, tüm nesneler oluştuktan sonra'
--\ir 99_roles.sql

\echo '== Kurulum tamamlandı'
-- Not: 96_perf.sql ve 97_cross_queries.sql kurulumun parçası değildir; gerektiğinde elle çalıştırılır.
-- Not: Mantık dosyaları örnek veriden önce kurulur (tetikleyiciler seed'i de denetler). Bir tetikleyici seed'i
-- bozuyorsa ilgili modül sahibiyle konuşun; gerekirse seed satırlarını mantık bloğunun önüne taşıyın.