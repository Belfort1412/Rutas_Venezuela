-- =====================================================================
-- 01_territorio_hitos_ra.sql: Territorio, hitos y realidad aumentada (10 tablas)
-- Autor: Isaac Rodriguez
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
-- [Autor: Isaac Rodriguez] Estado(nombre_estado)
CREATE TABLE estado (
  nombre_estado VARCHAR(60) NOT NULL,
  CONSTRAINT pk_estado PRIMARY KEY (nombre_estado)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Municipio: débil de Estado
CREATE TABLE municipio (
  nombre_estado    VARCHAR(60)  NOT NULL,
  nombre_municipio VARCHAR(100) NOT NULL,
  CONSTRAINT pk_municipio PRIMARY KEY (nombre_estado, nombre_municipio),
  CONSTRAINT fk_municipio_estado FOREIGN KEY (nombre_estado)
    REFERENCES estado (nombre_estado) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Parroquia: débil de Municipio
CREATE TABLE parroquia (
  nombre_estado    VARCHAR(60)  NOT NULL,
  nombre_municipio VARCHAR(100) NOT NULL,
  nombre_parroquia VARCHAR(100) NOT NULL,
  CONSTRAINT pk_parroquia PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia),
  CONSTRAINT fk_parroquia_municipio FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Hito: débil de Parroquia. Coordenadas NO únicas (decisión del modelo).
-- RE-1 (dominio estado_operativo) y RE-16 (latitud/longitud) como CHECK.
CREATE TABLE hito (
  nombre_estado    VARCHAR(60)   NOT NULL,
  nombre_municipio VARCHAR(100)  NOT NULL,
  nombre_parroquia VARCHAR(100)  NOT NULL,
  nombre_hito      VARCHAR(150)  NOT NULL,
  latitud          DECIMAL(9,6)  NOT NULL,
  longitud         DECIMAL(9,6)  NOT NULL,
  elevacion        DECIMAL(8,2)  NOT NULL,
  estado_operativo VARCHAR(30)   NOT NULL DEFAULT 'disponible',
  libre_acceso     BOOLEAN       NOT NULL,
  CONSTRAINT pk_hito PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito),
  CONSTRAINT fk_hito_parroquia FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia)
    REFERENCES parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT dom_hito_estado_operativo CHECK (estado_operativo IN
    ('disponible', 'en restauración', 'clausurado temporalmente', 'cerrado permanentemente')),
  CONSTRAINT dom_hito_latitud CHECK (latitud BETWEEN -90 AND 90),
  CONSTRAINT dom_hito_longitud CHECK (longitud BETWEEN -180 AND 180)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Categoria(nombre_categoria)
CREATE TABLE categoria (
  nombre_categoria VARCHAR(60) NOT NULL,
  CONSTRAINT pk_categoria PRIMARY KEY (nombre_categoria)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Pertenece: Hito N:M Categoria (todo hito >= 1 categoría: trigger)
CREATE TABLE pertenece (
  estado_hito      VARCHAR(60)  NOT NULL,
  municipio_hito   VARCHAR(100) NOT NULL,
  parroquia_hito   VARCHAR(100) NOT NULL,
  nombre_hito      VARCHAR(150) NOT NULL,
  nombre_categoria VARCHAR(60)  NOT NULL,
  CONSTRAINT pk_pertenece PRIMARY KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito, nombre_categoria),
  CONSTRAINT fk_pertenece_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pertenece_categoria FOREIGN KEY (nombre_categoria)
    REFERENCES categoria (nombre_categoria) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Horario: débil de Hito. RE-9 como CHECK.
CREATE TABLE horario (
  estado_hito    VARCHAR(60)  NOT NULL,
  municipio_hito VARCHAR(100) NOT NULL,
  parroquia_hito VARCHAR(100) NOT NULL,
  nombre_hito    VARCHAR(150) NOT NULL,
  dia_semana     VARCHAR(10)  NOT NULL,
  hora_apertura  TIME         NOT NULL,
  hora_cierre    TIME         NOT NULL,
  CONSTRAINT pk_horario PRIMARY KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito, dia_semana, hora_apertura),
  CONSTRAINT fk_horario_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT dom_horario_dia_semana CHECK (dia_semana IN
    ('lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo')),
  CONSTRAINT exp_horario_r_09 CHECK (hora_apertura < hora_cierre)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Actividad: débil de Hito. RE-13 como CHECK.
CREATE TABLE actividad (
  estado_hito      VARCHAR(60)  NOT NULL,
  municipio_hito   VARCHAR(100) NOT NULL,
  parroquia_hito   VARCHAR(100) NOT NULL,
  nombre_hito      VARCHAR(150) NOT NULL,
  nombre_actividad VARCHAR(150) NOT NULL,
  fecha_inicio     DATE         NOT NULL,
  fecha_fin        DATE         NOT NULL,
  descripcion      VARCHAR(500),
  CONSTRAINT pk_actividad PRIMARY KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito, nombre_actividad, fecha_inicio),
  CONSTRAINT fk_actividad_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT exp_actividad_r_13 CHECK (fecha_fin >= fecha_inicio)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Recurso_3D(codigo_recurso): compartido entre hitos (minimalidad)
CREATE TABLE recurso_3d (
  codigo_recurso VARCHAR(60) NOT NULL,
  CONSTRAINT pk_recurso_3d PRIMARY KEY (codigo_recurso)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Anclaje: débil de Hito y de Recurso_3D. RE-16 y RE-18 como CHECK.
CREATE TABLE anclaje (
  estado_hito        VARCHAR(60)   NOT NULL,
  municipio_hito     VARCHAR(100)  NOT NULL,
  parroquia_hito     VARCHAR(100)  NOT NULL,
  nombre_hito        VARCHAR(150)  NOT NULL,
  codigo_recurso     VARCHAR(60)   NOT NULL,
  latitud            DECIMAL(9,6)  NOT NULL,
  longitud           DECIMAL(9,6)  NOT NULL,
  altitud            DECIMAL(8,2)  NOT NULL,
  azimut             DECIMAL(6,3)  NOT NULL,
  inclinacion        DECIMAL(6,3)  NOT NULL,
  rotacion           DECIMAL(6,3)  NOT NULL,
  radio_activacion_m DECIMAL(8,2)  NOT NULL,
  escala             DECIMAL(8,3)  NOT NULL,
  CONSTRAINT pk_anclaje PRIMARY KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito, codigo_recurso),
  CONSTRAINT fk_anclaje_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_anclaje_recurso FOREIGN KEY (codigo_recurso)
    REFERENCES recurso_3d (codigo_recurso) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT dom_anclaje_latitud CHECK (latitud BETWEEN -90 AND 90),
  CONSTRAINT dom_anclaje_longitud CHECK (longitud BETWEEN -180 AND 180),
  CONSTRAINT dom_anclaje_azimut CHECK (azimut >= 0 AND azimut < 360),
  CONSTRAINT dom_anclaje_rotacion CHECK (rotacion >= 0 AND rotacion < 360),
  CONSTRAINT dom_anclaje_inclinacion CHECK (inclinacion BETWEEN -90 AND 90),
  CONSTRAINT dom_anclaje_radio_activacion_m CHECK (radio_activacion_m > 0),
  CONSTRAINT dom_anclaje_escala CHECK (escala > 0)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Índice para la consulta 5 (hitos cercanos): sp_hitos_cercanos
-- primero descarta por latitud los hitos que no pueden estar dentro del radio.
CREATE INDEX idx_hito_coordenadas ON hito (latitud, longitud);
