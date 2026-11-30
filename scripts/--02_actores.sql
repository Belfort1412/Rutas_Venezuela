--02_actores.sql

CREATE TABLE visitante (
  tipo_documento      VARCHAR(20)  NOT NULL,
  numero_documento    VARCHAR(30)  NOT NULL,
  primer_nombre       VARCHAR(50)  NOT NULL,
  segundo_nombre      VARCHAR(50),
  primer_apellido     VARCHAR(50)  NOT NULL,
  segundo_apellido    VARCHAR(50),
  pais_origen         VARCHAR(100) NOT NULL,
  grupo_sanguineo     VARCHAR(3),
  telefono_emergencia VARCHAR(20)  NOT NULL,
  contrasena          VARCHAR(150) NOT NULL,
  idioma_nativo       VARCHAR(50) NOT NULL,
  PRIMARY KEY (tipo_documento, numero_documento),
  CONSTRAINT ck_visitante_tipo_doc
    CHECK (tipo_documento IN ('cedula', 'pasaporte')),
  CONSTRAINT ck_visitante_grupo
    CHECK (grupo_sanguineo IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
  CONSTRAINT fk_visitante_idioma
    FOREIGN KEY (idioma_nativo) REFERENCES idioma (nombre)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE visitante_accesibilidad (
  tipo_documento     VARCHAR(20)  NOT NULL,
  numero_documento   VARCHAR(30)  NOT NULL,
  tipo_accesibilidad VARCHAR(100) NOT NULL,
  PRIMARY KEY (tipo_documento, numero_documento, tipo_accesibilidad),
  CONSTRAINT fk_vacc_visitante
    FOREIGN KEY (tipo_documento, numero_documento)
    REFERENCES visitante (tipo_documento, numero_documento)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_vacc_accesibilidad
    FOREIGN KEY (tipo_accesibilidad) REFERENCES accesibilidad (tipo)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
 
-- Restricciones: tarifa y años no negativos
CREATE TABLE guia (
  numero_rtn        VARCHAR(30)  NOT NULL,
  codigo_licencia   VARCHAR(30)  NOT NULL,
  primer_nombre     VARCHAR(50)  NOT NULL,
  segundo_nombre    VARCHAR(50),
  primer_apellido   VARCHAR(50)  NOT NULL,
  segundo_apellido  VARCHAR(50) NOT NULL,
  acreditacion      VARCHAR(100) NOT NULL,
  anios_trayectoria TINYINT,
  tarifa_horaria    DECIMAL(10,2) NOT NULL,
  zona_asignada     VARCHAR(100),
  contrasena        VARCHAR(150) NOT NULL,  -- guardar hash
  PRIMARY KEY (numero_rtn, codigo_licencia),
  CONSTRAINT ck_guia_anios   CHECK (anios_trayectoria >= 0),
  CONSTRAINT ck_guia_tarifa  CHECK (tarifa_horaria >= 0)
) ENGINE=InnoDB;

-- Tabla: GUIA_IDIOMA (interrelación "domina", N:M)
CREATE TABLE guia_idioma (
  numero_rtn      VARCHAR(30) NOT NULL,
  codigo_licencia VARCHAR(30) NOT NULL,
  idioma          VARCHAR(50) NOT NULL,
  PRIMARY KEY (numero_rtn, codigo_licencia, idioma),
  CONSTRAINT fk_gidioma_guia
    FOREIGN KEY (numero_rtn, codigo_licencia)
    REFERENCES guia (numero_rtn, codigo_licencia)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_gidioma_idioma
    FOREIGN KEY (idioma) REFERENCES idioma (nombre)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Tabla: GUIA_ESPECIALIDAD (interrelación "ejerce", N:M)
CREATE TABLE guia_especialidad (
  numero_rtn      VARCHAR(30)  NOT NULL,
  codigo_licencia VARCHAR(30)  NOT NULL,
  especialidad    VARCHAR(100) NOT NULL,
  -- calificacion  agregar aquí si cuelga de "ejerce"
  PRIMARY KEY (numero_rtn, codigo_licencia, especialidad),
  CONSTRAINT fk_gesp_guia
    FOREIGN KEY (numero_rtn, codigo_licencia)
    REFERENCES guia (numero_rtn, codigo_licencia)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_gesp_especialidad
    FOREIGN KEY (especialidad) REFERENCES especialidad (nombre)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE comercio(
  rif               varchar (20) NOT NULL,
  aforo             MediumINT    NOT NULL,
  permiso_sanitario varchar (50) NOT NULL,
  cuenta_bancaria   varchar (30) NOT NULL,
  razon_social      varchar (150) NOT NULL,
  categoria_comercial varchar (100) NOT NULL,
  contrasena          varchar (150) NOT NULL,
  hora_apertura       TIME          NOT NULL,
  hora_cierre         TIME          NOT NULL,
  PRIMARY KEY (rif),
  CONSTRAINT uq_comercio_razon UNIQUE (razon_social),
  CONSTRAINT ck_comercio_aforo   CHECK (aforo >= 0),
  CONSTRAINT ck_comercio_horario CHECK (hora_apertura < hora_cierre)
) ENGINE=InnoDB;

CREATE TABLE institucion (
  rif                      VARCHAR(20)  NOT NULL,
  denominacion_oficial     VARCHAR(150) NOT NULL,
  nivel_territorial        VARCHAR(30)  NOT NULL,
  primer_nombre            VARCHAR(50)  NOT NULL,
  segundo_nombre           VARCHAR(50),
  primer_apellido          VARCHAR(50)  NOT NULL,
  segundo_apellido         VARCHAR(50) NOT NULL,
  decreto_adscripcion      VARCHAR(100) NOT NULL,
  contrasena               VARCHAR(150) NOT NULL,  -- guardar hash
  PRIMARY KEY (rif),
  CONSTRAINT uq_institucion_denominacion UNIQUE (denominacion_oficial),
  CONSTRAINT ck_institucion_nivel
    CHECK (nivel_territorial IN ('nacional', 'estadal', 'municipal'))  
) ENGINE=InnoDB;