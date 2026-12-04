-- BAG-18: Ortak kurulum. Gereksinim: PostgreSQL 16.
-- Veritabanı bir kez, UTF-8 ve Türkçe sıralama (ICU) ile oluşturulur:
--   createdb -T template0 -E UTF8 --locale-provider=icu --icu-locale=tr-TR bagdat
-- Sonra bu dosya o veritabanında çalıştırılır (tekrar çalıştırmak zararsızdır):
--   psql -d bagdat -v ON_ERROR_STOP=1 -f sql/00_setup.sql

SET client_encoding = 'UTF8';

-- Masa rezervasyonu çakışma kısıtı (EXCLUDE) için gerekli.
CREATE EXTENSION IF NOT EXISTS btree_gist;
-- Örnek veride şifre özeti (crypt) üretmek için gerekli.
CREATE EXTENSION IF NOT EXISTS pgcrypto;
-- Kitap ve yazar aramasında benzerlik indeksi için gerekli.
CREATE EXTENSION IF NOT EXISTS pg_trgm;
