/* ============================================================
   03_territorio_hitos.sql
   Módulo 1: Territorio, hitos y realidad aumentada
   Autor: Isaac Rodriguez
   Fecha: 2026-12-02
   Depende de: 01_catalogos.sql (estado, categoria, recurso_3d)
   Las reglas que cruzan tablas (hito con al menos una categoría,
   horarios según libre acceso) van en 09_funciones_triggers.sql.
   ============================================================ */

-- MUNICIPIO: entidad débil de ESTADO (interrelación "posee").
CREATE TABLE municipio (
  nombre_estado    VARCHAR(50) NOT NULL,
  nombre_municipio VARCHAR(80) NOT NULL,
  PRIMARY KEY (nombre_estado, nombre_municipio),
  CONSTRAINT fk_municipio_estado
    FOREIGN KEY (nombre_estado) REFERENCES estado (nombre)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- PARROQUIA: entidad débil de MUNICIPIO (interrelación "agrupa").
CREATE TABLE parroquia (
  nombre_estado    VARCHAR(50) NOT NULL,
  nombre_municipio VARCHAR(80) NOT NULL,
  nombre_parroquia VARCHAR(80) NOT NULL,
  PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia),
  CONSTRAINT fk_parroquia_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- HITO: entidad débil de PARROQUIA (interrelación "alberga").
-- El nombre se repite entre parroquias, no dentro de una (L02).
-- Las coordenadas no son clave: dos hitos pueden coincidir.
-- Ubicación en decimales primitivos, sin tipos espaciales (RN01).
-- RE-01 dominio de estado_operativo; RE-16 rango de coordenadas.
CREATE TABLE hito (
  nombre_estado    VARCHAR(50)  NOT NULL,
  nombre_municipio VARCHAR(80)  NOT NULL,
  nombre_parroquia VARCHAR(80)  NOT NULL,
  nombre_hito      VARCHAR(100) NOT NULL,
  latitud          DECIMAL(9,6) NOT NULL,
  longitud         DECIMAL(9,6) NOT NULL,
  elevacion        DECIMAL(8,2) NOT NULL,  -- metros sobre el nivel del mar
  estado_operativo VARCHAR(30)  NOT NULL DEFAULT 'disponible',
  libre_acceso     BOOLEAN      NOT NULL,
  PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito),
  CONSTRAINT fk_hito_parroquia
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia)
    REFERENCES parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_hito_estado_operativo
    CHECK (estado_operativo IN ('disponible', 'en restauración',
                                'clausurado temporalmente', 'cerrado permanentemente')),
  CONSTRAINT ck_hito_latitud   CHECK (latitud BETWEEN -90 AND 90),
  CONSTRAINT ck_hito_longitud  CHECK (longitud BETWEEN -180 AND 180),
  CONSTRAINT ck_hito_libre     CHECK (libre_acceso IN (0, 1))
) ENGINE=InnoDB;

-- HITO_CATEGORIA: interrelación "pertenece" (N:M).
CREATE TABLE hito_categoria (
  nombre_estado    VARCHAR(50)  NOT NULL,
  nombre_municipio VARCHAR(80)  NOT NULL,
  nombre_parroquia VARCHAR(80)  NOT NULL,
  nombre_hito      VARCHAR(100) NOT NULL,
  nombre_categoria VARCHAR(50)  NOT NULL,
  PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia,
               nombre_hito, nombre_categoria),
  CONSTRAINT fk_hcat_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_hcat_categoria
    FOREIGN KEY (nombre_categoria) REFERENCES categoria (nombre)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- HORARIO: entidad débil de HITO (interrelación "ofrece").
-- RE-09 día de la semana y apertura anterior al cierre.
CREATE TABLE horario (
  nombre_estado    VARCHAR(50)  NOT NULL,
  nombre_municipio VARCHAR(80)  NOT NULL,
  nombre_parroquia VARCHAR(80)  NOT NULL,
  nombre_hito      VARCHAR(100) NOT NULL,
  dia_semana       VARCHAR(10)  NOT NULL,
  hora_apertura    TIME         NOT NULL,
  hora_cierre      TIME         NOT NULL,
  PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia,
               nombre_hito, dia_semana, hora_apertura),
  CONSTRAINT fk_horario_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT ck_horario_dia
    CHECK (dia_semana IN ('lunes', 'martes', 'miércoles', 'jueves',
                          'viernes', 'sábado', 'domingo')),
  CONSTRAINT ck_horario_rango CHECK (hora_apertura < hora_cierre)
) ENGINE=InnoDB;

-- ACTIVIDAD: entidad débil de HITO (interrelación "programa").
-- RE-13 una actividad no termina antes de empezar.
CREATE TABLE actividad (
  nombre_estado    VARCHAR(50)  NOT NULL,
  nombre_municipio VARCHAR(80)  NOT NULL,
  nombre_parroquia VARCHAR(80)  NOT NULL,
  nombre_hito      VARCHAR(100) NOT NULL,
  nombre_actividad VARCHAR(100) NOT NULL,
  fecha_inicio     DATE         NOT NULL,
  fecha_fin        DATE         NOT NULL,
  descripcion      VARCHAR(300),
  PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia,
               nombre_hito, nombre_actividad, fecha_inicio),
  CONSTRAINT fk_actividad_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT ck_actividad_fechas CHECK (fecha_fin >= fecha_inicio)
) ENGINE=InnoDB;

-- ANCLAJE: entidad débil de HITO y RECURSO_3D (interrelación "dispone").
-- Clave tal como está dibujada en el ERE: hito + recurso (D-08).
-- RE-16 coordenadas; RE-18 orientación, radio y escala.
CREATE TABLE anclaje (
  nombre_estado      VARCHAR(50)  NOT NULL,
  nombre_municipio   VARCHAR(80)  NOT NULL,
  nombre_parroquia   VARCHAR(80)  NOT NULL,
  nombre_hito        VARCHAR(100) NOT NULL,
  codigo_recurso     VARCHAR(100) NOT NULL,
  latitud            DECIMAL(9,6) NOT NULL,
  longitud           DECIMAL(9,6) NOT NULL,
  altitud            DECIMAL(8,2) NOT NULL,  -- metros sobre el suelo
  azimut             DECIMAL(6,3) NOT NULL,  -- grados
  inclinacion        DECIMAL(5,3) NOT NULL,  -- grados
  rotacion           DECIMAL(6,3) NOT NULL,  -- grados
  radio_activacion_m DECIMAL(8,2) NOT NULL,
  escala             DECIMAL(8,3) NOT NULL,
  PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia,
               nombre_hito, codigo_recurso),
  CONSTRAINT fk_anclaje_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_anclaje_recurso
    FOREIGN KEY (codigo_recurso) REFERENCES recurso_3d (codigo_recurso)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_anclaje_latitud     CHECK (latitud BETWEEN -90 AND 90),
  CONSTRAINT ck_anclaje_longitud    CHECK (longitud BETWEEN -180 AND 180),
  CONSTRAINT ck_anclaje_azimut      CHECK (azimut >= 0 AND azimut < 360),
  CONSTRAINT ck_anclaje_rotacion    CHECK (rotacion >= 0 AND rotacion < 360),
  CONSTRAINT ck_anclaje_inclinacion CHECK (inclinacion BETWEEN -90 AND 90),
  CONSTRAINT ck_anclaje_radio       CHECK (radio_activacion_m > 0),
  CONSTRAINT ck_anclaje_escala      CHECK (escala > 0)
) ENGINE=InnoDB;
