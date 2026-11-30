-- 01_catalogos.sql

CREATE TABLE estado (
   nombre varchar (50) NOT NULL,
   PRIMARY KEY (nombre)
) ENGINE=InnoDB;

CREATE TABLE accesibilidad (
  tipo        VARCHAR(100) NOT NULL,
  descripcion VARCHAR(100),
  PRIMARY KEY (tipo)
) ENGINE=InnoDB;

CREATE TABLE recurso_3d (
  codigo_recurso VARCHAR(100) NOT NULL,
  PRIMARY KEY (codigo_recurso)
) ENGINE=InnoDB;

CREATE TABLE categoria (
  nombre varchar (50) NOT NULL,
  PRIMARY KEY (nombre)
) ENGINE=InnoDB;

CREATE TABLE modo (
  nombre varchar (50) NOT NULL,
  PRIMARY KEY (nombre)
) ENGINE=InnoDB;

CREATE TABLE idioma (
  nombre varchar (50) NOT NULL,
  PRIMARY KEY (nombre)
) ENGINE=InnoDB;

CREATE TABLE especialidad (
  nombre varchar (100) NOT NULL,
  PRIMARY KEY (nombre)
) ENGINE=InnoDB;

