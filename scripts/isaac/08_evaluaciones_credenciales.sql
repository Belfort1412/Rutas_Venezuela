-- =====================================================================
-- 08_evaluaciones_credenciales.sql: Evaluaciones y credenciales (8 tablas)
-- Autor: Isaac Rodriguez
-- Nota: 05/12/2026: el módulo de evaluaciones y credenciales pasó de Carlos a Isaac para balancear la carga.
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
-- [Autor: Isaac Rodriguez] Evaluacion: redactada por un Visitante (1,1). RE-19 y RE-43 como CHECK.
-- recorrido_verificado: derivado almacenado (decisión del modelo); siempre verdadero por RE-41/42.
CREATE TABLE evaluacion (
  codigo_resena        VARCHAR(20)  NOT NULL,
  tipo_documento       VARCHAR(10)  NOT NULL,
  numero_documento     VARCHAR(20)  NOT NULL,
  calificacion         TINYINT      NOT NULL,
  seguridad_percibida  TINYINT      NOT NULL,
  fecha_emision        DATETIME     NOT NULL,
  opinion              VARCHAR(1000),
  recorrido_verificado BOOLEAN      NOT NULL DEFAULT TRUE,
  CONSTRAINT pk_evaluacion PRIMARY KEY (codigo_resena),
  CONSTRAINT fk_evaluacion_visitante FOREIGN KEY (tipo_documento, numero_documento)
    REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT dom_evaluacion_calificacion CHECK (calificacion BETWEEN 1 AND 5),
  CONSTRAINT dom_evaluacion_seguridad_percibida CHECK (seguridad_percibida BETWEEN 1 AND 5),
  CONSTRAINT dom_evaluacion_recorrido_verificado CHECK (recorrido_verificado = TRUE)
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Evalua_ruta (0,1) / Evalua_hito (0,1). RE-25, RE-41, RE-42 por trigger.
CREATE TABLE evalua_ruta (
  codigo_resena  VARCHAR(20)  NOT NULL,
  estado_ruta    VARCHAR(60)  NOT NULL,
  municipio_ruta VARCHAR(100) NOT NULL,
  nombre_ruta    VARCHAR(150) NOT NULL,
  CONSTRAINT pk_evalua_ruta PRIMARY KEY (codigo_resena),
  CONSTRAINT fk_evalua_ruta_evaluacion FOREIGN KEY (codigo_resena)
    REFERENCES evaluacion (codigo_resena) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_evalua_ruta_ruta FOREIGN KEY (estado_ruta, municipio_ruta, nombre_ruta)
    REFERENCES ruta (estado_origen, municipio_origen, nombre_ruta) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE evalua_hito (
  codigo_resena  VARCHAR(20)  NOT NULL,
  estado_hito    VARCHAR(60)  NOT NULL,
  municipio_hito VARCHAR(100) NOT NULL,
  parroquia_hito VARCHAR(100) NOT NULL,
  nombre_hito    VARCHAR(150) NOT NULL,
  CONSTRAINT pk_evalua_hito PRIMARY KEY (codigo_resena),
  CONSTRAINT fk_evalua_hito_evaluacion FOREIGN KEY (codigo_resena)
    REFERENCES evaluacion (codigo_resena) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_evalua_hito_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Credencial: adquirida por un Visitante (1,1).
-- RE-4, RE-20 y RE-33 (canjeado <-> fecha de canje) como CHECK; canje único y RE-34 por procedimiento.
CREATE TABLE credencial (
  codigo_verificacion    VARCHAR(30)   NOT NULL,
  tipo_documento         VARCHAR(10)   NOT NULL,
  numero_documento       VARCHAR(20)   NOT NULL,
  fecha_hora_visita      DATETIME      NOT NULL,
  fecha_hora_canje       DATETIME,
  monto                  DECIMAL(10,2) NOT NULL,
  cantidad_beneficiarios INT           NOT NULL DEFAULT 1,
  estado                 VARCHAR(10)   NOT NULL DEFAULT 'emitido',
  CONSTRAINT pk_credencial PRIMARY KEY (codigo_verificacion),
  CONSTRAINT fk_credencial_visitante FOREIGN KEY (tipo_documento, numero_documento)
    REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT dom_credencial_estado CHECK (estado IN ('emitido', 'canjeado', 'cancelado', 'vencido')),
  CONSTRAINT dom_credencial_cantidad_beneficiarios CHECK (cantidad_beneficiarios >= 1),
  CONSTRAINT dom_credencial_monto CHECK (monto >= 0),
  CONSTRAINT exp_credencial_r_33 CHECK ((estado = 'canjeado') = (fecha_hora_canje IS NOT NULL))
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Reserva_hito (0,1) / Reserva_servicio (0,1). RE-26 y RE-35 por trigger.
CREATE TABLE reserva_hito (
  codigo_verificacion VARCHAR(30)  NOT NULL,
  estado_hito         VARCHAR(60)  NOT NULL,
  municipio_hito      VARCHAR(100) NOT NULL,
  parroquia_hito      VARCHAR(100) NOT NULL,
  nombre_hito         VARCHAR(150) NOT NULL,
  CONSTRAINT pk_reserva_hito PRIMARY KEY (codigo_verificacion),
  CONSTRAINT fk_reserva_hito_credencial FOREIGN KEY (codigo_verificacion)
    REFERENCES credencial (codigo_verificacion) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_reserva_hito_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE reserva_servicio (
  codigo_verificacion VARCHAR(30)  NOT NULL,
  rif_comercio        VARCHAR(15)  NOT NULL,
  nombre_servicio     VARCHAR(150) NOT NULL,
  CONSTRAINT pk_reserva_servicio PRIMARY KEY (codigo_verificacion),
  CONSTRAINT fk_reserva_servicio_credencial FOREIGN KEY (codigo_verificacion)
    REFERENCES credencial (codigo_verificacion) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_reserva_servicio_servicio FOREIGN KEY (rif_comercio, nombre_servicio)
    REFERENCES servicio (rif_comercio, nombre_servicio) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Valida_comercio / Valida_guia (categoría VALIDADOR). Un solo validador: trigger.
CREATE TABLE valida_comercio (
  codigo_verificacion VARCHAR(30) NOT NULL,
  rif_comercio        VARCHAR(15) NOT NULL,
  CONSTRAINT pk_valida_comercio PRIMARY KEY (codigo_verificacion),
  CONSTRAINT fk_valida_comercio_credencial FOREIGN KEY (codigo_verificacion)
    REFERENCES credencial (codigo_verificacion) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_valida_comercio_comercio FOREIGN KEY (rif_comercio)
    REFERENCES comercio (rif) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE valida_guia (
  codigo_verificacion VARCHAR(30) NOT NULL,
  numero_rtn          VARCHAR(30) NOT NULL,
  codigo_licencia     VARCHAR(30) NOT NULL,
  CONSTRAINT pk_valida_guia PRIMARY KEY (codigo_verificacion),
  CONSTRAINT fk_valida_guia_credencial FOREIGN KEY (codigo_verificacion)
    REFERENCES credencial (codigo_verificacion) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_valida_guia_guia FOREIGN KEY (numero_rtn, codigo_licencia)
    REFERENCES guia (numero_rtn, codigo_licencia) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Isaac Rodriguez] Índice para sp_vencer_credenciales y su evento diario, que buscan
-- las credenciales en estado 'emitido' con la fecha de visita ya pasada.
CREATE INDEX idx_credencial_estado_visita ON credencial (estado, fecha_hora_visita);
