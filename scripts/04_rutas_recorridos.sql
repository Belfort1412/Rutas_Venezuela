-- =====================================================================
-- 04_rutas_recorridos.sql: Rutas, secuencia, recorridos y pasos (7 tablas)
-- Autor: Carlos Belfort
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
-- [Autor: Carlos Belfort] Ruta: débil de Municipio (origen).
-- RE-23 como CHECK. Tipo y creador (relación): ruta fija sin creador, dinámica con creador.
-- La FK al creador no lleva acciones referenciales porque MySQL prohíbe CHECK sobre
-- columnas de una FK con ON UPDATE/DELETE (error 3823).
CREATE TABLE ruta (
  estado_origen            VARCHAR(60)  NOT NULL,
  municipio_origen         VARCHAR(100) NOT NULL,
  nombre_ruta              VARCHAR(150) NOT NULL,
  tipo_documento_creador   VARCHAR(10),
  numero_documento_creador VARCHAR(20),
  duracion_estimada        INT          NOT NULL COMMENT 'minutos',
  mejor_horario_inicio     TIME         NOT NULL,
  nivel_dificultad         VARCHAR(10)  NOT NULL,
  tipo                     VARCHAR(10)  NOT NULL,
  CONSTRAINT pk_ruta PRIMARY KEY (estado_origen, municipio_origen, nombre_ruta),
  CONSTRAINT fk_ruta_municipio FOREIGN KEY (estado_origen, municipio_origen)
    REFERENCES municipio (nombre_estado, nombre_municipio) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_ruta_creador FOREIGN KEY (tipo_documento_creador, numero_documento_creador)
    REFERENCES visitante (tipo_documento, numero_documento),
  CONSTRAINT ck_re23_ruta_duracion CHECK (duracion_estimada > 0),
  CONSTRAINT ck_ruta_dificultad CHECK (nivel_dificultad IN ('baja', 'media', 'alta')),
  CONSTRAINT ck_ruta_tipo_creador CHECK (
    (tipo = 'fija' AND tipo_documento_creador IS NULL AND numero_documento_creador IS NULL) OR
    (tipo = 'dinámica' AND tipo_documento_creador IS NOT NULL AND numero_documento_creador IS NOT NULL))
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Clasifica: Ruta N:M Categoria
CREATE TABLE clasifica (
  estado_ruta      VARCHAR(60)  NOT NULL,
  municipio_ruta   VARCHAR(100) NOT NULL,
  nombre_ruta      VARCHAR(150) NOT NULL,
  nombre_categoria VARCHAR(60)  NOT NULL,
  CONSTRAINT pk_clasifica PRIMARY KEY (estado_ruta, municipio_ruta, nombre_ruta, nombre_categoria),
  CONSTRAINT fk_clasifica_ruta FOREIGN KEY (estado_ruta, municipio_ruta, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_clasifica_categoria FOREIGN KEY (nombre_categoria)
    REFERENCES categoria (nombre_categoria) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Incluye: secuencia de hitos de la ruta.
-- AK (ruta, orden). RE-38 como CHECK; RE-37 (consecutivos) por trigger/procedimiento.
CREATE TABLE incluye (
  estado_ruta           VARCHAR(60)  NOT NULL,
  municipio_ruta        VARCHAR(100) NOT NULL,
  nombre_ruta           VARCHAR(150) NOT NULL,
  estado_hito           VARCHAR(60)  NOT NULL,
  municipio_hito        VARCHAR(100) NOT NULL,
  parroquia_hito        VARCHAR(100) NOT NULL,
  nombre_hito           VARCHAR(150) NOT NULL,
  orden                 INT          NOT NULL,
  tiempo_desde_anterior INT          COMMENT 'minutos desde el hito anterior',
  CONSTRAINT pk_incluye PRIMARY KEY (estado_ruta, municipio_ruta, nombre_ruta,
    estado_hito, municipio_hito, parroquia_hito, nombre_hito),
  CONSTRAINT ak_incluye_orden UNIQUE (estado_ruta, municipio_ruta, nombre_ruta, orden),
  CONSTRAINT fk_incluye_ruta FOREIGN KEY (estado_ruta, municipio_ruta, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_incluye_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_re37_incluye_orden CHECK (orden >= 1),
  CONSTRAINT ck_re38_incluye_tiempo CHECK (
    (orden = 1 AND tiempo_desde_anterior IS NULL) OR
    (orden > 1 AND tiempo_desde_anterior IS NOT NULL AND tiempo_desde_anterior >= 0))
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Prefiere: Ruta (dinámica) N:M Modo. "Solo dinámicas": trigger.
CREATE TABLE prefiere (
  estado_ruta    VARCHAR(60)  NOT NULL,
  municipio_ruta VARCHAR(100) NOT NULL,
  nombre_ruta    VARCHAR(150) NOT NULL,
  nombre_modo    VARCHAR(30)  NOT NULL,
  CONSTRAINT pk_prefiere PRIMARY KEY (estado_ruta, municipio_ruta, nombre_ruta, nombre_modo),
  CONSTRAINT fk_prefiere_ruta FOREIGN KEY (estado_ruta, municipio_ruta, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_prefiere_modo FOREIGN KEY (nombre_modo)
    REFERENCES modo (nombre_modo) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Acompana: Guia N:M Ruta
CREATE TABLE acompana (
  numero_rtn      VARCHAR(30)  NOT NULL,
  codigo_licencia VARCHAR(30)  NOT NULL,
  estado_ruta     VARCHAR(60)  NOT NULL,
  municipio_ruta  VARCHAR(100) NOT NULL,
  nombre_ruta     VARCHAR(150) NOT NULL,
  CONSTRAINT pk_acompana PRIMARY KEY (numero_rtn, codigo_licencia, estado_ruta, municipio_ruta, nombre_ruta),
  CONSTRAINT fk_acompana_guia FOREIGN KEY (numero_rtn, codigo_licencia)
    REFERENCES guia (numero_rtn, codigo_licencia) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_acompana_ruta FOREIGN KEY (estado_ruta, municipio_ruta, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Recorrido: débil de Visitante; sigue una Ruta.
-- RE-14 y RE-39 como CHECK; RE-40 por trigger.
CREATE TABLE recorrido (
  tipo_documento    VARCHAR(10)  NOT NULL,
  numero_documento  VARCHAR(20)  NOT NULL,
  fecha_hora_inicio DATETIME     NOT NULL,
  estado_ruta       VARCHAR(60)  NOT NULL,
  municipio_ruta    VARCHAR(100) NOT NULL,
  nombre_ruta       VARCHAR(150) NOT NULL,
  fecha_fin         DATE,
  completado        BOOLEAN      NOT NULL DEFAULT FALSE,
  CONSTRAINT pk_recorrido PRIMARY KEY (tipo_documento, numero_documento, fecha_hora_inicio),
  CONSTRAINT fk_recorrido_visitante FOREIGN KEY (tipo_documento, numero_documento)
    REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_recorrido_ruta FOREIGN KEY (estado_ruta, municipio_ruta, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_re14_recorrido_fechas CHECK (fecha_fin IS NULL OR fecha_fin >= DATE(fecha_hora_inicio)),
  CONSTRAINT ck_re39_recorrido_completado CHECK ((completado = TRUE) = (fecha_fin IS NOT NULL))
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Paso: el visitante registra su paso por un hito (débil de Visitante)
CREATE TABLE paso (
  tipo_documento   VARCHAR(10)  NOT NULL,
  numero_documento VARCHAR(20)  NOT NULL,
  fecha_hora       DATETIME     NOT NULL,
  estado_hito      VARCHAR(60)  NOT NULL,
  municipio_hito   VARCHAR(100) NOT NULL,
  parroquia_hito   VARCHAR(100) NOT NULL,
  nombre_hito      VARCHAR(150) NOT NULL,
  CONSTRAINT pk_paso PRIMARY KEY (tipo_documento, numero_documento, fecha_hora),
  CONSTRAINT fk_paso_visitante FOREIGN KEY (tipo_documento, numero_documento)
    REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_paso_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
