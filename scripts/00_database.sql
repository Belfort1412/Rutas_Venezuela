-- =====================================================================
-- 00_database.sql: creación de la base de datos
-- Autor: Isaac Rodriguez
-- Gestor: MariaDB 10.4
-- =====================================================================
-- Orden de ejecución: los scripts de tablas (00 a 08) y luego los de
-- triggers, procedimientos, datos y seguridad, en orden numérico.
DROP DATABASE IF EXISTS rutasvenezuela;
CREATE DATABASE rutasvenezuela
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
USE rutasvenezuela;
