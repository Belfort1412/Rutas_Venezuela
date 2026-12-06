-- =====================================================================
-- 05_vias_transporte.sql: Vías, tramos y paradas de transporte (6 tablas)
-- Autor: Isaac Rodriguez
-- Gestor: MariaDB 10.4
-- =====================================================================
USE rutasvenezuela;
-- [Autor: Isaac Rodriguez] Via: débil de Municipio. RE-06 como CHECK.
-- (toda vía >= 1 tramo: trigger)
CREATE TABLE via (
  nombre_estado     VARCHAR(60)  NOT NULL,
  nombre_municipio  VARCHAR(100) NOT NULL,
  nombre_via        VARCHAR(150) NOT NULL,
  tipo              VARCHAR(20)  NOT NULL,
  estado            VARCHAR(20)  NOT NULL DEFAULT 'abierta',
  condicion_terreno VARCHAR(100) NOT NULL,
  CONSTRAINT pk_via PRIMARY KEY (nombre_estado, nombre_municipio, nombre_via),
  CONSTRAINT fk_via_municipio FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT dom_via_tipo CHECK (tipo IN
    ('calle', 'avenida', 'bulevar', 'caminería', 'sendero', 'puente')),
  CONSTRAINT dom_via_estado CHECK (estado IN ('abierta', 'cierre parcial', 'cierre total'))
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Tramo: débil de Via. RE-07 (parte desnivel) y RE-17 como CHECK.
CREATE TABLE tramo (
  estado_via       VARCHAR(60)   NOT NULL,
  municipio_via    VARCHAR(100)  NOT NULL,
  nombre_via       VARCHAR(150)  NOT NULL,
  numero_tramo     INT           NOT NULL,
  inicio_latitud   DECIMAL(9,6)  NOT NULL,
  inicio_longitud  DECIMAL(9,6)  NOT NULL,
  inicio_elevacion DECIMAL(8,2)  NOT NULL,
  fin_latitud      DECIMAL(9,6)  NOT NULL,
  fin_longitud     DECIMAL(9,6)  NOT NULL,
  fin_elevacion    DECIMAL(8,2)  NOT NULL,
  tipo_desnivel    VARCHAR(20)   NOT NULL DEFAULT 'ninguno',
  longitud_m       DECIMAL(10,2) NOT NULL,
  CONSTRAINT pk_tramo PRIMARY KEY (estado_via, municipio_via, nombre_via, numero_tramo),
  CONSTRAINT fk_tramo_via FOREIGN KEY (estado_via, municipio_via, nombre_via)
    REFERENCES via (nombre_estado, nombre_municipio, nombre_via) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT dom_tramo_numero CHECK (numero_tramo >= 1),
  CONSTRAINT dom_tramo_tipo_desnivel CHECK (tipo_desnivel IN ('ninguno', 'escalinata', 'rampa', 'puente')),
  CONSTRAINT exp_tramo_r_17 CHECK (
    inicio_latitud BETWEEN -90 AND 90 AND inicio_longitud BETWEEN -180 AND 180 AND
    fin_latitud BETWEEN -90 AND 90 AND fin_longitud BETWEEN -180 AND 180 AND
    longitud_m > 0)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Permite: Via N:M Modo
CREATE TABLE permite (
  estado_via    VARCHAR(60)  NOT NULL,
  municipio_via VARCHAR(100) NOT NULL,
  nombre_via    VARCHAR(150) NOT NULL,
  nombre_modo   VARCHAR(30)  NOT NULL,
  CONSTRAINT pk_permite PRIMARY KEY (estado_via, municipio_via, nombre_via, nombre_modo),
  CONSTRAINT fk_permite_via FOREIGN KEY (estado_via, municipio_via, nombre_via)
    REFERENCES via (nombre_estado, nombre_municipio, nombre_via) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_permite_modo FOREIGN KEY (nombre_modo)
    REFERENCES modo (nombre_modo) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Parada: alojada en una Via (1,1). RE-02, RE-10, RE-16 y RE-21 como CHECK.
-- (parada sobre vía habilitada y RE-36: trigger y función)
CREATE TABLE parada (
  codigo_oficial       VARCHAR(30)   NOT NULL,
  nombre               VARCHAR(150)  NOT NULL,
  modalidad            VARCHAR(20)   NOT NULL,
  tarifa_basica        DECIMAL(10,2) NOT NULL,
  accesibilidad        VARCHAR(300),
  latitud              DECIMAL(9,6)  NOT NULL,
  longitud             DECIMAL(9,6)  NOT NULL,
  elevacion            DECIMAL(8,2)  NOT NULL COMMENT 'metros sobre el nivel del mar',
  hora_apertura        TIME          NOT NULL,
  hora_cierre          TIME          NOT NULL,
  estado               VARCHAR(20)   NOT NULL DEFAULT 'activa',
  frecuencia_min       SMALLINT      NOT NULL COMMENT 'minutos entre unidades',
  aforo_max            INT           NOT NULL,
  es_transbordo        BOOLEAN       NOT NULL DEFAULT FALSE,
  techo                BOOLEAN       NOT NULL DEFAULT FALSE,
  iluminacion          BOOLEAN       NOT NULL DEFAULT FALSE,
  taquilla             BOOLEAN       NOT NULL DEFAULT FALSE,
  vigilancia           BOOLEAN       NOT NULL DEFAULT FALSE,
  estacionamiento      BOOLEAN       NOT NULL DEFAULT FALSE,
  resguardo_bicicletas BOOLEAN       NOT NULL DEFAULT FALSE,
  estado_via           VARCHAR(60)   NOT NULL,
  municipio_via        VARCHAR(100)  NOT NULL,
  nombre_via           VARCHAR(150)  NOT NULL,
  CONSTRAINT pk_parada PRIMARY KEY (codigo_oficial),
  CONSTRAINT fk_parada_via FOREIGN KEY (estado_via, municipio_via, nombre_via)
    REFERENCES via (nombre_estado, nombre_municipio, nombre_via) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT dom_parada_modalidad CHECK (modalidad IN ('metro', 'autobús', 'embarcadero', 'teleférico')),
  CONSTRAINT dom_parada_estado CHECK (estado IN ('activa', 'en mantenimiento', 'fuera de servicio')),
  CONSTRAINT exp_parada_r_10 CHECK (hora_apertura < hora_cierre),
  CONSTRAINT dom_parada_latitud CHECK (latitud BETWEEN -90 AND 90),
  CONSTRAINT dom_parada_longitud CHECK (longitud BETWEEN -180 AND 180),
  CONSTRAINT exp_parada_r_21 CHECK (frecuencia_min > 0 AND aforo_max >= 1 AND tarifa_basica >= 0)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Colinda: Parada N:M Hito
CREATE TABLE colinda (
  codigo_parada  VARCHAR(30)  NOT NULL,
  estado_hito    VARCHAR(60)  NOT NULL,
  municipio_hito VARCHAR(100) NOT NULL,
  parroquia_hito VARCHAR(100) NOT NULL,
  nombre_hito    VARCHAR(150) NOT NULL,
  CONSTRAINT pk_colinda PRIMARY KEY (codigo_parada, estado_hito, municipio_hito, parroquia_hito, nombre_hito),
  CONSTRAINT fk_colinda_parada FOREIGN KEY (codigo_parada)
    REFERENCES parada (codigo_oficial) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_colinda_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Sirve: Parada N:M Ruta (RR-10: trigger)
CREATE TABLE sirve (
  codigo_parada  VARCHAR(30)  NOT NULL,
  estado_ruta    VARCHAR(60)  NOT NULL,
  municipio_ruta VARCHAR(100) NOT NULL,
  nombre_ruta    VARCHAR(150) NOT NULL,
  CONSTRAINT pk_sirve PRIMARY KEY (codigo_parada, estado_ruta, municipio_ruta, nombre_ruta),
  CONSTRAINT fk_sirve_parada FOREIGN KEY (codigo_parada)
    REFERENCES parada (codigo_oficial) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_sirve_ruta FOREIGN KEY (estado_ruta, municipio_ruta, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;
