/* ============================================================
   05_transporte.sql
   Módulo 3 (parte): Paradas de transporte
   Autor: Isaac Rodriguez
   Fecha: 2026-12-02
   Depende de: 03_territorio_hitos.sql (hito), 04_rutas_vias.sql (ruta, via)
   La regla de transbordo con vía en cierre total (RE-36) y la de parada
   que sirve a una ruta solo si colinda con alguno de sus hitos (RR-10)
   van en 09_funciones_triggers.sql. es_transbordo describe la parada;
   la disponibilidad se calcula, no se sobrescribe.
   ============================================================ */

-- PARADA: alojada en una sola VIA (interrelación "aloja", 1,1).
-- RE-02 dominios de modalidad y estado; RE-10 horario;
-- RE-16 coordenadas; RE-21 frecuencia, aforo y tarifa.
CREATE TABLE parada (
  codigo_oficial       VARCHAR(30)   NOT NULL,
  nombre               VARCHAR(100)  NOT NULL,
  modalidad            VARCHAR(20)   NOT NULL,
  tarifa_basica        DECIMAL(10,2) NOT NULL,
  accesibilidad        VARCHAR(150),
  latitud              DECIMAL(9,6)  NOT NULL,
  longitud             DECIMAL(9,6)  NOT NULL,
  elevacion            DECIMAL(8,2)  NOT NULL,  -- metros sobre el nivel del mar
  hora_apertura        TIME          NOT NULL,
  hora_cierre          TIME          NOT NULL,
  estado               VARCHAR(20)   NOT NULL DEFAULT 'activa',
  frecuencia_min       SMALLINT      NOT NULL,  -- minutos entre unidades
  aforo_max            INT           NOT NULL,
  es_transbordo        BOOLEAN       NOT NULL DEFAULT 0,
  techo                BOOLEAN       NOT NULL DEFAULT 0,
  iluminacion          BOOLEAN       NOT NULL DEFAULT 0,
  taquilla             BOOLEAN       NOT NULL DEFAULT 0,
  vigilancia           BOOLEAN       NOT NULL DEFAULT 0,
  estacionamiento      BOOLEAN       NOT NULL DEFAULT 0,
  resguardo_bicicletas BOOLEAN       NOT NULL DEFAULT 0,
  nombre_estado        VARCHAR(50)   NOT NULL,
  nombre_municipio     VARCHAR(80)   NOT NULL,
  nombre_via           VARCHAR(100)  NOT NULL,
  PRIMARY KEY (codigo_oficial),
  CONSTRAINT fk_parada_via
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_via)
    REFERENCES via (nombre_estado, nombre_municipio, nombre_via)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_parada_modalidad
    CHECK (modalidad IN ('metro', 'autobús', 'embarcadero', 'teleférico')),
  CONSTRAINT ck_parada_estado
    CHECK (estado IN ('activa', 'en mantenimiento', 'fuera de servicio')),
  CONSTRAINT ck_parada_horario    CHECK (hora_apertura < hora_cierre),
  CONSTRAINT ck_parada_latitud    CHECK (latitud BETWEEN -90 AND 90),
  CONSTRAINT ck_parada_longitud   CHECK (longitud BETWEEN -180 AND 180),
  CONSTRAINT ck_parada_frecuencia CHECK (frecuencia_min > 0),
  CONSTRAINT ck_parada_aforo      CHECK (aforo_max >= 1),
  CONSTRAINT ck_parada_tarifa     CHECK (tarifa_basica >= 0)
) ENGINE=InnoDB;

-- PARADA_HITO: interrelación "colinda" (N:M).
CREATE TABLE parada_hito (
  codigo_parada    VARCHAR(30)  NOT NULL,
  nombre_estado    VARCHAR(50)  NOT NULL,
  nombre_municipio VARCHAR(80)  NOT NULL,
  nombre_parroquia VARCHAR(80)  NOT NULL,
  nombre_hito      VARCHAR(100) NOT NULL,
  PRIMARY KEY (codigo_parada, nombre_estado, nombre_municipio,
               nombre_parroquia, nombre_hito),
  CONSTRAINT fk_phito_parada
    FOREIGN KEY (codigo_parada) REFERENCES parada (codigo_oficial)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_phito_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- PARADA_RUTA: interrelación "sirve" (N:M).
CREATE TABLE parada_ruta (
  codigo_parada    VARCHAR(30)  NOT NULL,
  estado_origen    VARCHAR(50)  NOT NULL,
  municipio_origen VARCHAR(80)  NOT NULL,
  nombre_ruta      VARCHAR(100) NOT NULL,
  PRIMARY KEY (codigo_parada, estado_origen, municipio_origen, nombre_ruta),
  CONSTRAINT fk_pruta_parada
    FOREIGN KEY (codigo_parada) REFERENCES parada (codigo_oficial)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pruta_ruta
    FOREIGN KEY (estado_origen, municipio_origen, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;
