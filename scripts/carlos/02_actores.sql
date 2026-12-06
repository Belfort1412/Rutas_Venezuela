-- =====================================================================
-- 02_actores.sql: Actores y catálogos (10 tablas)
-- Autor: Carlos Belfort
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
-- [Autor: Carlos Belfort] Idioma(nombre_idioma)
CREATE TABLE idioma (
  nombre_idioma VARCHAR(50) NOT NULL,
  CONSTRAINT pk_idioma PRIMARY KEY (nombre_idioma)
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Especialidad(nombre_especialidad)
CREATE TABLE especialidad (
  nombre_especialidad VARCHAR(100) NOT NULL,
  CONSTRAINT pk_especialidad PRIMARY KEY (nombre_especialidad)
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Accesibilidad(tipo_accesibilidad, descripcion)
CREATE TABLE accesibilidad (
  tipo_accesibilidad VARCHAR(100) NOT NULL,
  descripcion        VARCHAR(300),
  CONSTRAINT pk_accesibilidad PRIMARY KEY (tipo_accesibilidad)
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Visitante. RE-5 como CHECK.
CREATE TABLE visitante (
  tipo_documento      VARCHAR(10)  NOT NULL,
  numero_documento    VARCHAR(20)  NOT NULL,
  idioma_nativo       VARCHAR(50)  NOT NULL,
  primer_nombre       VARCHAR(50)  NOT NULL,
  segundo_nombre      VARCHAR(50),
  primer_apellido     VARCHAR(50)  NOT NULL,
  segundo_apellido    VARCHAR(50),
  pais_origen         VARCHAR(80)  NOT NULL,
  grupo_sanguineo     VARCHAR(3),
  telefono_emergencia VARCHAR(20)  NOT NULL,
  contrasena          CHAR(64)     NOT NULL,
  CONSTRAINT pk_visitante PRIMARY KEY (tipo_documento, numero_documento),
  CONSTRAINT fk_visitante_idioma FOREIGN KEY (idioma_nativo)
    REFERENCES idioma (nombre_idioma) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT dom_visitante_tipo_documento CHECK (tipo_documento IN ('cédula', 'pasaporte')),
  CONSTRAINT dom_visitante_grupo_sanguineo CHECK (grupo_sanguineo IS NULL OR grupo_sanguineo IN
    ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'))
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Guia. RE-22 (parte guía) como CHECK.
CREATE TABLE guia (
  numero_rtn        VARCHAR(30)   NOT NULL,
  codigo_licencia   VARCHAR(30)   NOT NULL,
  primer_nombre     VARCHAR(50)   NOT NULL,
  segundo_nombre    VARCHAR(50),
  primer_apellido   VARCHAR(50)   NOT NULL,
  segundo_apellido  VARCHAR(50),
  acreditacion      VARCHAR(150)  NOT NULL,
  anios_trayectoria SMALLINT      NOT NULL,
  tarifa_horaria    DECIMAL(10,2) NOT NULL,
  zona_asignada     VARCHAR(150)  NOT NULL,
  contrasena        CHAR(64)      NOT NULL,
  CONSTRAINT pk_guia PRIMARY KEY (numero_rtn, codigo_licencia),
  CONSTRAINT dom_guia_anios_trayectoria CHECK (anios_trayectoria >= 0),
  CONSTRAINT dom_guia_tarifa_horaria CHECK (tarifa_horaria >= 0)
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Comercio. RE-22 como CHECK; RE-47 (AK razon_social) como UNIQUE.
CREATE TABLE comercio (
  rif                 VARCHAR(15)  NOT NULL,
  razon_social        VARCHAR(150) NOT NULL,
  categoria_comercial VARCHAR(80)  NOT NULL,
  aforo               INT          NOT NULL,
  permiso_sanitario   VARCHAR(50)  NOT NULL,
  hora_apertura       TIME         NOT NULL,
  hora_cierre         TIME         NOT NULL,
  cuenta_bancaria     VARCHAR(20)  NOT NULL,
  contrasena          CHAR(64)     NOT NULL,
  CONSTRAINT pk_comercio PRIMARY KEY (rif),
  CONSTRAINT ak_re47_comercio_razon UNIQUE (razon_social),
  CONSTRAINT dom_comercio_aforo CHECK (aforo >= 1),
  CONSTRAINT exp_comercio_r_22 CHECK (hora_apertura < hora_cierre)
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Institucion. RE-8 como CHECK; RE-47 (AK denominación) como UNIQUE.
CREATE TABLE institucion (
  rif                     VARCHAR(15)  NOT NULL,
  denominacion_oficial    VARCHAR(200) NOT NULL,
  nivel_territorial       VARCHAR(10)  NOT NULL,
  enlace_primer_nombre    VARCHAR(50)  NOT NULL,
  enlace_segundo_nombre   VARCHAR(50),
  enlace_primer_apellido  VARCHAR(50)  NOT NULL,
  enlace_segundo_apellido VARCHAR(50),
  decreto_adscripcion     VARCHAR(100) NOT NULL,
  contrasena              CHAR(64)     NOT NULL,
  CONSTRAINT pk_institucion PRIMARY KEY (rif),
  CONSTRAINT ak_re47_institucion_denominacion UNIQUE (denominacion_oficial),
  CONSTRAINT dom_institucion_nivel_territorial CHECK (nivel_territorial IN ('nacional', 'estadal', 'municipal'))
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Domina: Guia N:M Idioma (todo guía >= 1 idioma: trigger/procedimiento)
CREATE TABLE domina (
  numero_rtn      VARCHAR(30) NOT NULL,
  codigo_licencia VARCHAR(30) NOT NULL,
  nombre_idioma   VARCHAR(50) NOT NULL,
  CONSTRAINT pk_domina PRIMARY KEY (numero_rtn, codigo_licencia, nombre_idioma),
  CONSTRAINT fk_domina_guia FOREIGN KEY (numero_rtn, codigo_licencia)
    REFERENCES guia (numero_rtn, codigo_licencia) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_domina_idioma FOREIGN KEY (nombre_idioma)
    REFERENCES idioma (nombre_idioma) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Ejerce: Guia N:M Especialidad
CREATE TABLE ejerce (
  numero_rtn          VARCHAR(30)  NOT NULL,
  codigo_licencia     VARCHAR(30)  NOT NULL,
  nombre_especialidad VARCHAR(100) NOT NULL,
  CONSTRAINT pk_ejerce PRIMARY KEY (numero_rtn, codigo_licencia, nombre_especialidad),
  CONSTRAINT fk_ejerce_guia FOREIGN KEY (numero_rtn, codigo_licencia)
    REFERENCES guia (numero_rtn, codigo_licencia) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_ejerce_especialidad FOREIGN KEY (nombre_especialidad)
    REFERENCES especialidad (nombre_especialidad) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Requiere: Visitante N:M Accesibilidad
CREATE TABLE requiere (
  tipo_documento     VARCHAR(10)  NOT NULL,
  numero_documento   VARCHAR(20)  NOT NULL,
  tipo_accesibilidad VARCHAR(100) NOT NULL,
  CONSTRAINT pk_requiere PRIMARY KEY (tipo_documento, numero_documento, tipo_accesibilidad),
  CONSTRAINT fk_requiere_visitante FOREIGN KEY (tipo_documento, numero_documento)
    REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_requiere_accesibilidad FOREIGN KEY (tipo_accesibilidad)
    REFERENCES accesibilidad (tipo_accesibilidad) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
