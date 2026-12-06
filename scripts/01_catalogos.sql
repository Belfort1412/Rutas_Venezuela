-- =====================================================================
-- 01_catalogos.sql: Catálogos de territorio, hitos y movilidad (4 tablas)
-- Autor: Isaac Rodriguez
-- Gestor: MariaDB 10.4
-- =====================================================================
USE rutasvenezuela;
-- [Autor: Isaac Rodriguez] Estado(nombre_estado)
CREATE TABLE estado (
  nombre_estado VARCHAR(60) NOT NULL,
  CONSTRAINT pk_estado PRIMARY KEY (nombre_estado)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Categoria(nombre_categoria)
CREATE TABLE categoria (
  nombre_categoria VARCHAR(60) NOT NULL,
  CONSTRAINT pk_categoria PRIMARY KEY (nombre_categoria)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Modo(nombre_modo). RE-07 (parte modo) como CHECK.
CREATE TABLE modo (
  nombre_modo VARCHAR(30) NOT NULL,
  CONSTRAINT pk_modo PRIMARY KEY (nombre_modo),
  CONSTRAINT dom_modo_nombre_modo CHECK (nombre_modo IN
    ('a pie', 'bicicleta', 'transporte público', 'vehículo adaptado'))
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Recurso_3D(codigo_recurso)
CREATE TABLE recurso_3d (
  codigo_recurso VARCHAR(50) NOT NULL,
  CONSTRAINT pk_recurso_3d PRIMARY KEY (codigo_recurso)
) ENGINE=InnoDB;
