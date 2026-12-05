-- =====================================================================
-- 07_incidencias.sql: Incidencias y prórrogas (9 tablas)
-- Autor: Carlos Belfort
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
-- [Autor: Carlos Belfort] Incidencia. RE-3 y RE-11 (parte resolución) como CHECK.
CREATE TABLE incidencia (
  numero_reporte            INT          NOT NULL AUTO_INCREMENT COMMENT 'correlativo dado por el enunciado',
  fecha_hora_deteccion      DATETIME     NOT NULL,
  fecha_estimada_resolucion DATE         NOT NULL,
  narrativa                 VARCHAR(1000) NOT NULL,
  estado                    VARCHAR(12)  NOT NULL DEFAULT 'preliminar',
  severidad                 VARCHAR(8)   NOT NULL,
  CONSTRAINT pk_incidencia PRIMARY KEY (numero_reporte),
  CONSTRAINT ck_re03_incidencia_estado CHECK (estado IN ('preliminar', 'activo', 'resuelto')),
  CONSTRAINT ck_re03_incidencia_severidad CHECK (severidad IN ('bajo', 'medio', 'crítico')),
  CONSTRAINT ck_re11_incidencia_resolucion CHECK (fecha_estimada_resolucion >= DATE(fecha_hora_deteccion))
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Afecta_hito (0,1) - RE-24 (XOR con Afecta_tramo) por trigger
CREATE TABLE afecta_hito (
  numero_reporte INT          NOT NULL,
  estado_hito    VARCHAR(60)  NOT NULL,
  municipio_hito VARCHAR(100) NOT NULL,
  parroquia_hito VARCHAR(100) NOT NULL,
  nombre_hito    VARCHAR(150) NOT NULL,
  CONSTRAINT pk_afecta_hito PRIMARY KEY (numero_reporte),
  CONSTRAINT fk_afecta_hito_incidencia FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_afecta_hito_hito FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Afecta_tramo (0,1)
CREATE TABLE afecta_tramo (
  numero_reporte INT          NOT NULL,
  estado_via     VARCHAR(60)  NOT NULL,
  municipio_via  VARCHAR(100) NOT NULL,
  nombre_via     VARCHAR(150) NOT NULL,
  numero_tramo   INT          NOT NULL,
  CONSTRAINT pk_afecta_tramo PRIMARY KEY (numero_reporte),
  CONSTRAINT fk_afecta_tramo_incidencia FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_afecta_tramo_tramo FOREIGN KEY (estado_via, municipio_via, nombre_via, numero_tramo)
    REFERENCES tramo (estado_via, municipio_via, nombre_via, numero_tramo)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Emite_visitante / Emite_guia / Emite_institucion (categoría REPORTANTE)
CREATE TABLE emite_visitante (
  numero_reporte   INT         NOT NULL,
  tipo_documento   VARCHAR(10) NOT NULL,
  numero_documento VARCHAR(20) NOT NULL,
  CONSTRAINT pk_emite_visitante PRIMARY KEY (numero_reporte),
  CONSTRAINT fk_emite_visitante_incidencia FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_emite_visitante_visitante FOREIGN KEY (tipo_documento, numero_documento)
    REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE emite_guia (
  numero_reporte  INT         NOT NULL,
  numero_rtn      VARCHAR(30) NOT NULL,
  codigo_licencia VARCHAR(30) NOT NULL,
  CONSTRAINT pk_emite_guia PRIMARY KEY (numero_reporte),
  CONSTRAINT fk_emite_guia_incidencia FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_emite_guia_guia FOREIGN KEY (numero_rtn, codigo_licencia)
    REFERENCES guia (numero_rtn, codigo_licencia) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE emite_institucion (
  numero_reporte  INT         NOT NULL,
  rif_institucion VARCHAR(15) NOT NULL,
  CONSTRAINT pk_emite_institucion PRIMARY KEY (numero_reporte),
  CONSTRAINT fk_emite_institucion_incidencia FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_emite_institucion_institucion FOREIGN KEY (rif_institucion)
    REFERENCES institucion (rif) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Confirma (0,1): institución ratifica el reporte. RE-11, RE-29, RE-32 por trigger.
CREATE TABLE confirma (
  numero_reporte     INT         NOT NULL,
  rif_institucion    VARCHAR(15) NOT NULL,
  fecha_confirmacion DATE        NOT NULL,
  CONSTRAINT pk_confirma PRIMARY KEY (numero_reporte),
  CONSTRAINT fk_confirma_incidencia FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_confirma_institucion FOREIGN KEY (rif_institucion)
    REFERENCES institucion (rif) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Cierra (0,1): cierre formal por la institución. RE-11, RE-30 por trigger.
CREATE TABLE cierra (
  numero_reporte  INT         NOT NULL,
  rif_institucion VARCHAR(15) NOT NULL,
  fecha_cierre    DATE        NOT NULL,
  CONSTRAINT pk_cierra PRIMARY KEY (numero_reporte),
  CONSTRAINT fk_cierra_incidencia FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_cierra_institucion FOREIGN KEY (rif_institucion)
    REFERENCES institucion (rif) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- [Autor: Carlos Belfort] Prorroga: débil de Incidencia. RE-12 por trigger.
CREATE TABLE prorroga (
  numero_reporte       INT          NOT NULL,
  fecha_hora_registro  DATETIME     NOT NULL,
  nueva_fecha_estimada DATE         NOT NULL,
  justificacion        VARCHAR(500) NOT NULL,
  CONSTRAINT pk_prorroga PRIMARY KEY (numero_reporte, fecha_hora_registro),
  CONSTRAINT fk_prorroga_incidencia FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT ck_prorroga_justificacion CHECK (CHAR_LENGTH(TRIM(justificacion)) > 0)
) ENGINE=InnoDB;
