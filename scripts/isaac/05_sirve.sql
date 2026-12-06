-- =====================================================================
-- 05_sirve.sql: Parada N:M Ruta (va después de rutas)
-- Autor: Isaac Rodriguez
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
-- [Autor: Isaac Rodriguez] Sirve: Parada N:M Ruta. RE-46 por trigger.
CREATE TABLE sirve (
  codigo_parada  VARCHAR(20)  NOT NULL,
  estado_ruta    VARCHAR(60)  NOT NULL,
  municipio_ruta VARCHAR(100) NOT NULL,
  nombre_ruta    VARCHAR(150) NOT NULL,
  CONSTRAINT pk_sirve PRIMARY KEY (codigo_parada, estado_ruta, municipio_ruta, nombre_ruta),
  CONSTRAINT fk_sirve_parada FOREIGN KEY (codigo_parada)
    REFERENCES parada (codigo_oficial) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_sirve_ruta FOREIGN KEY (estado_ruta, municipio_ruta, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;
