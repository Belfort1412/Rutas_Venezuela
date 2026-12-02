/* ============================================================
   04_rutas_vias.sql
   Módulo 2: Rutas y recorridos. Módulo 3 (parte): Vías y tramos
   Autor: Isaac Rodriguez
   Fecha: 2026-12-02
   Depende de: 01_catalogos.sql (categoria, modo),
               02_actores.sql (visitante, guia),
               03_territorio_hitos.sql (municipio, hito)
   Las reglas que cruzan tablas (ruta con al menos dos hitos, orden
   consecutivo, solo rutas dinámicas en ruta_modo, recorrido completo
   con pasos por todos los hitos, vía con al menos un tramo) van en
   09_funciones_triggers.sql.
   ============================================================ */

-- ------------------------------------------------------------
-- RUTAS Y RECORRIDOS
-- ------------------------------------------------------------

-- RUTA: entidad débil de MUNICIPIO de origen (interrelación "origina").
-- Especialización total y disjunta en fija o dinámica, con discriminante
-- tipo. El creador (VISITANTE, interrelación "crea") existe solo en las
-- dinámicas (RR-04). RE-23 duración positiva.
-- El enunciado no fija los niveles de dificultad; se acordó en el equipo
-- usar baja, media y alta.
CREATE TABLE ruta (
  estado_origen            VARCHAR(50)  NOT NULL,
  municipio_origen         VARCHAR(80)  NOT NULL,
  nombre_ruta              VARCHAR(100) NOT NULL,
  duracion_estimada        INT          NOT NULL,  -- minutos
  mejor_horario_inicio     TIME,
  nivel_dificultad         VARCHAR(10)  NOT NULL,
  tipo                     VARCHAR(10)  NOT NULL,
  creador_tipo_documento   VARCHAR(20),
  creador_numero_documento VARCHAR(30),
  PRIMARY KEY (estado_origen, municipio_origen, nombre_ruta),
  CONSTRAINT fk_ruta_municipio
    FOREIGN KEY (estado_origen, municipio_origen)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_ruta_creador
    FOREIGN KEY (creador_tipo_documento, creador_numero_documento)
    REFERENCES visitante (tipo_documento, numero_documento)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_ruta_duracion CHECK (duracion_estimada > 0),
  CONSTRAINT ck_ruta_tipo     CHECK (tipo IN ('fija', 'dinamica')),
  CONSTRAINT ck_ruta_dificultad
    CHECK (nivel_dificultad IN ('baja', 'media', 'alta')),
  CONSTRAINT ck_ruta_creador CHECK (
    (tipo = 'dinamica' AND creador_tipo_documento IS NOT NULL
                       AND creador_numero_documento IS NOT NULL)
    OR
    (tipo = 'fija'     AND creador_tipo_documento IS NULL
                       AND creador_numero_documento IS NULL))
) ENGINE=InnoDB;

-- RUTA_CATEGORIA: interrelación "clasifica" (N:M).
CREATE TABLE ruta_categoria (
  estado_origen    VARCHAR(50)  NOT NULL,
  municipio_origen VARCHAR(80)  NOT NULL,
  nombre_ruta      VARCHAR(100) NOT NULL,
  nombre_categoria VARCHAR(50)  NOT NULL,
  PRIMARY KEY (estado_origen, municipio_origen, nombre_ruta, nombre_categoria),
  CONSTRAINT fk_rcat_ruta
    FOREIGN KEY (estado_origen, municipio_origen, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_rcat_categoria
    FOREIGN KEY (nombre_categoria) REFERENCES categoria (nombre)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- RUTA_HITO: interrelación "incluye" (N:M) con el orden de visita.
-- (ruta, orden) es clave alterna: una posición no se repite (RR-06).
-- RE-38 la primera posición no tiene tiempo desde el anterior; las demás
-- lo tienen y no es negativo.
CREATE TABLE ruta_hito (
  estado_origen         VARCHAR(50)  NOT NULL,
  municipio_origen      VARCHAR(80)  NOT NULL,
  nombre_ruta           VARCHAR(100) NOT NULL,
  nombre_estado         VARCHAR(50)  NOT NULL,
  nombre_municipio      VARCHAR(80)  NOT NULL,
  nombre_parroquia      VARCHAR(80)  NOT NULL,
  nombre_hito           VARCHAR(100) NOT NULL,
  orden                 SMALLINT     NOT NULL,
  tiempo_desde_anterior INT,                     -- minutos
  PRIMARY KEY (estado_origen, municipio_origen, nombre_ruta,
               nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito),
  CONSTRAINT uq_ruta_hito_orden
    UNIQUE (estado_origen, municipio_origen, nombre_ruta, orden),
  CONSTRAINT fk_rhito_ruta
    FOREIGN KEY (estado_origen, municipio_origen, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_rhito_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_rhito_orden CHECK (orden >= 1),
  CONSTRAINT ck_rhito_tiempo CHECK (
    (orden = 1 AND tiempo_desde_anterior IS NULL)
    OR
    (orden > 1 AND tiempo_desde_anterior IS NOT NULL AND tiempo_desde_anterior >= 0))
) ENGINE=InnoDB;

-- RUTA_MODO: interrelación "prefiere" (N:M) de RUTA_DINAMICA con MODO.
CREATE TABLE ruta_modo (
  estado_origen    VARCHAR(50)  NOT NULL,
  municipio_origen VARCHAR(80)  NOT NULL,
  nombre_ruta      VARCHAR(100) NOT NULL,
  nombre_modo      VARCHAR(50)  NOT NULL,
  PRIMARY KEY (estado_origen, municipio_origen, nombre_ruta, nombre_modo),
  CONSTRAINT fk_rmodo_ruta
    FOREIGN KEY (estado_origen, municipio_origen, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_rmodo_modo
    FOREIGN KEY (nombre_modo) REFERENCES modo (nombre)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- GUIA_RUTA: interrelación "acompaña" (N:M).
CREATE TABLE guia_ruta (
  numero_rtn       VARCHAR(30)  NOT NULL,
  codigo_licencia  VARCHAR(30)  NOT NULL,
  estado_origen    VARCHAR(50)  NOT NULL,
  municipio_origen VARCHAR(80)  NOT NULL,
  nombre_ruta      VARCHAR(100) NOT NULL,
  PRIMARY KEY (numero_rtn, codigo_licencia,
               estado_origen, municipio_origen, nombre_ruta),
  CONSTRAINT fk_gruta_guia
    FOREIGN KEY (numero_rtn, codigo_licencia)
    REFERENCES guia (numero_rtn, codigo_licencia)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_gruta_ruta
    FOREIGN KEY (estado_origen, municipio_origen, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- RECORRIDO: entidad débil de VISITANTE (interrelación "realiza"),
-- asociada a la RUTA que sigue (interrelación "sigue").
-- RE-14 el fin no es anterior al inicio; RE-39 completado si y solo si
-- tiene fecha de fin.
CREATE TABLE recorrido (
  tipo_documento    VARCHAR(20)  NOT NULL,
  numero_documento  VARCHAR(30)  NOT NULL,
  fecha_hora_inicio DATETIME     NOT NULL,
  estado_origen     VARCHAR(50)  NOT NULL,
  municipio_origen  VARCHAR(80)  NOT NULL,
  nombre_ruta       VARCHAR(100) NOT NULL,
  fecha_fin         DATE,
  completado        BOOLEAN      NOT NULL DEFAULT 0,
  PRIMARY KEY (tipo_documento, numero_documento, fecha_hora_inicio),
  CONSTRAINT fk_recorrido_visitante
    FOREIGN KEY (tipo_documento, numero_documento)
    REFERENCES visitante (tipo_documento, numero_documento)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_recorrido_ruta
    FOREIGN KEY (estado_origen, municipio_origen, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_recorrido_fin
    CHECK (fecha_fin IS NULL OR fecha_fin >= CAST(fecha_hora_inicio AS DATE)),
  CONSTRAINT ck_recorrido_completado CHECK (
    (completado = 1 AND fecha_fin IS NOT NULL)
    OR
    (completado = 0 AND fecha_fin IS NULL))
) ENGINE=InnoDB;

-- PASO: entidad débil de VISITANTE (interrelación "registra"),
-- con el HITO por el que pasó. Es la evidencia previa para evaluar un hito.
CREATE TABLE paso (
  tipo_documento   VARCHAR(20)  NOT NULL,
  numero_documento VARCHAR(30)  NOT NULL,
  fecha_hora       DATETIME     NOT NULL,
  nombre_estado    VARCHAR(50)  NOT NULL,
  nombre_municipio VARCHAR(80)  NOT NULL,
  nombre_parroquia VARCHAR(80)  NOT NULL,
  nombre_hito      VARCHAR(100) NOT NULL,
  PRIMARY KEY (tipo_documento, numero_documento, fecha_hora),
  CONSTRAINT fk_paso_visitante
    FOREIGN KEY (tipo_documento, numero_documento)
    REFERENCES visitante (tipo_documento, numero_documento)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_paso_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- VÍAS Y TRAMOS
-- ------------------------------------------------------------

-- VIA: entidad débil de MUNICIPIO (interrelación "traza").
-- RE-06 dominios de tipo y estado.
CREATE TABLE via (
  nombre_estado     VARCHAR(50)  NOT NULL,
  nombre_municipio  VARCHAR(80)  NOT NULL,
  nombre_via        VARCHAR(100) NOT NULL,
  tipo              VARCHAR(20)  NOT NULL,
  estado            VARCHAR(20)  NOT NULL DEFAULT 'abierta',
  condicion_terreno VARCHAR(50)  NOT NULL,
  PRIMARY KEY (nombre_estado, nombre_municipio, nombre_via),
  CONSTRAINT fk_via_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_via_tipo
    CHECK (tipo IN ('calle', 'avenida', 'bulevar', 'caminería', 'sendero', 'puente')),
  CONSTRAINT ck_via_estado
    CHECK (estado IN ('abierta', 'cierre parcial', 'cierre total'))
) ENGINE=InnoDB;

-- TRAMO: entidad débil de VIA (interrelación "compone").
-- RE-07 dominio del desnivel; RE-17 extremos válidos y longitud positiva.
CREATE TABLE tramo (
  nombre_estado    VARCHAR(50)   NOT NULL,
  nombre_municipio VARCHAR(80)   NOT NULL,
  nombre_via       VARCHAR(100)  NOT NULL,
  numero_tramo     SMALLINT      NOT NULL,
  inicio_latitud   DECIMAL(9,6)  NOT NULL,
  inicio_longitud  DECIMAL(9,6)  NOT NULL,
  inicio_elevacion DECIMAL(8,2)  NOT NULL,
  fin_latitud      DECIMAL(9,6)  NOT NULL,
  fin_longitud     DECIMAL(9,6)  NOT NULL,
  fin_elevacion    DECIMAL(8,2)  NOT NULL,
  tipo_desnivel    VARCHAR(20)   NOT NULL DEFAULT 'ninguno',
  longitud_m       DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (nombre_estado, nombre_municipio, nombre_via, numero_tramo),
  CONSTRAINT fk_tramo_via
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_via)
    REFERENCES via (nombre_estado, nombre_municipio, nombre_via)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT ck_tramo_numero CHECK (numero_tramo >= 1),
  CONSTRAINT ck_tramo_desnivel
    CHECK (tipo_desnivel IN ('ninguno', 'escalinata', 'rampa', 'puente')),
  CONSTRAINT ck_tramo_inicio CHECK (inicio_latitud BETWEEN -90 AND 90
                                AND inicio_longitud BETWEEN -180 AND 180),
  CONSTRAINT ck_tramo_fin    CHECK (fin_latitud BETWEEN -90 AND 90
                                AND fin_longitud BETWEEN -180 AND 180),
  CONSTRAINT ck_tramo_longitud CHECK (longitud_m > 0)
) ENGINE=InnoDB;

-- VIA_MODO: interrelación "permite" (N:M).
CREATE TABLE via_modo (
  nombre_estado    VARCHAR(50)  NOT NULL,
  nombre_municipio VARCHAR(80)  NOT NULL,
  nombre_via       VARCHAR(100) NOT NULL,
  nombre_modo      VARCHAR(50)  NOT NULL,
  PRIMARY KEY (nombre_estado, nombre_municipio, nombre_via, nombre_modo),
  CONSTRAINT fk_vmodo_via
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_via)
    REFERENCES via (nombre_estado, nombre_municipio, nombre_via)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_vmodo_modo
    FOREIGN KEY (nombre_modo) REFERENCES modo (nombre)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
