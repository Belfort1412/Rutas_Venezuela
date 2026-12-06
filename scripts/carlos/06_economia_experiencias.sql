-- =====================================================================
-- 06_economia_experiencias.sql: Servicios y experiencias (5 tablas)
-- Autor: Carlos Belfort
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
-- [Autor: Carlos Belfort] Servicio: débil de Comercio (lo presta)
CREATE TABLE servicio (
  rif_comercio    VARCHAR(15)  NOT NULL,
  nombre_servicio VARCHAR(150) NOT NULL,
  tipologia       VARCHAR(60)  NOT NULL,
  descripcion     VARCHAR(500),
  CONSTRAINT pk_servicio PRIMARY KEY (rif_comercio, nombre_servicio),
  CONSTRAINT fk_servicio_comercio FOREIGN KEY (rif_comercio)
    REFERENCES comercio (rif) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Experiencia: ID (titulo, fecha_activacion).
-- Promueve (Comercio 1,1), dirige (Guia 1,1), transcurre en (Ruta 1,1). RE-15 como CHECK.
-- RE-28, RE-44 y RE-45 por trigger.
CREATE TABLE experiencia (
  titulo               VARCHAR(150)  NOT NULL,
  fecha_activacion     DATE          NOT NULL,
  rif_promotor         VARCHAR(15)   NOT NULL,
  numero_rtn           VARCHAR(30)   NOT NULL,
  codigo_licencia      VARCHAR(30)   NOT NULL,
  estado_ruta          VARCHAR(60)   NOT NULL,
  municipio_ruta       VARCHAR(100)  NOT NULL,
  nombre_ruta          VARCHAR(150)  NOT NULL,
  descripcion          VARCHAR(500)  NOT NULL,
  precio_total         DECIMAL(10,2) NOT NULL,
  cupo_maximo          INT           NOT NULL,
  descuento_porcentaje DECIMAL(5,2)  NOT NULL DEFAULT 0,
  fecha_vencimiento    DATE          NOT NULL,
  codigo_promocional   VARCHAR(30),
  CONSTRAINT pk_experiencia PRIMARY KEY (titulo, fecha_activacion),
  CONSTRAINT fk_experiencia_comercio FOREIGN KEY (rif_promotor)
    REFERENCES comercio (rif) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_experiencia_guia FOREIGN KEY (numero_rtn, codigo_licencia)
    REFERENCES guia (numero_rtn, codigo_licencia) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_experiencia_ruta FOREIGN KEY (estado_ruta, municipio_ruta, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT exp_experiencia_r_15 CHECK (fecha_vencimiento > fecha_activacion),
  CONSTRAINT dom_experiencia_cupo_maximo CHECK (cupo_maximo >= 1),
  CONSTRAINT dom_experiencia_descuento_porcentaje CHECK (descuento_porcentaje BETWEEN 0 AND 100),
  CONSTRAINT dom_experiencia_precio_total CHECK (precio_total >= 0)
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Comprende: Experiencia N:M Hito
CREATE TABLE comprende (
  titulo_experiencia VARCHAR(150) NOT NULL,
  fecha_activacion   DATE         NOT NULL,
  estado_hito        VARCHAR(60)  NOT NULL,
  municipio_hito     VARCHAR(100) NOT NULL,
  parroquia_hito     VARCHAR(100) NOT NULL,
  nombre_hito        VARCHAR(150) NOT NULL,
  CONSTRAINT pk_comprende PRIMARY KEY (titulo_experiencia, fecha_activacion,
    estado_hito, municipio_hito, parroquia_hito, nombre_hito),
  CONSTRAINT fk_comprende_experiencia FOREIGN KEY (titulo_experiencia, fecha_activacion)
    REFERENCES experiencia (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_comprende_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Incorpora: Experiencia N:M Servicio
CREATE TABLE incorpora (
  titulo_experiencia VARCHAR(150) NOT NULL,
  fecha_activacion   DATE         NOT NULL,
  rif_comercio       VARCHAR(15)  NOT NULL,
  nombre_servicio    VARCHAR(150) NOT NULL,
  CONSTRAINT pk_incorpora PRIMARY KEY (titulo_experiencia, fecha_activacion, rif_comercio, nombre_servicio),
  CONSTRAINT fk_incorpora_experiencia FOREIGN KEY (titulo_experiencia, fecha_activacion)
    REFERENCES experiencia (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_incorpora_servicio FOREIGN KEY (rif_comercio, nombre_servicio)
    REFERENCES servicio (rif_comercio, nombre_servicio) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Complementa: Servicio N:M Hito (servicios cercanos a un hito)
CREATE TABLE complementa (
  rif_comercio    VARCHAR(15)  NOT NULL,
  nombre_servicio VARCHAR(150) NOT NULL,
  estado_hito     VARCHAR(60)  NOT NULL,
  municipio_hito  VARCHAR(100) NOT NULL,
  parroquia_hito  VARCHAR(100) NOT NULL,
  nombre_hito     VARCHAR(150) NOT NULL,
  CONSTRAINT pk_complementa PRIMARY KEY (rif_comercio, nombre_servicio,
    estado_hito, municipio_hito, parroquia_hito, nombre_hito),
  CONSTRAINT fk_complementa_servicio FOREIGN KEY (rif_comercio, nombre_servicio)
    REFERENCES servicio (rif_comercio, nombre_servicio) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_complementa_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;
