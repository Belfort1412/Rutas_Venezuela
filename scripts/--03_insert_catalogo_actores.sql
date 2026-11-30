/* ============================================================
   03_insert_catalogos_actores.sql
   ============================================================ */

USE rutasvenezuela;

-- Catálogos
INSERT INTO estado (nombre) VALUES
  ('Mérida'), ('Táchira'), ('Miranda'), ('Falcón'), ('Distrito Capital');

INSERT INTO idioma (nombre) VALUES
  ('Español'), ('Inglés'), ('Portugués'), ('Francés'), ('Italiano');

INSERT INTO especialidad (nombre) VALUES
  ('Ecoturismo'), ('Historia y patrimonio'), ('Montañismo'), ('Gastronomía');

INSERT INTO categoria (nombre) VALUES
  ('Natural'), ('Histórico'), ('Cultural'), ('Religioso');

INSERT INTO modo (nombre) VALUES
  ('A pie'), ('Bicicleta'), ('Vehículo'), ('Teleférico');

INSERT INTO accesibilidad (tipo, descripcion) VALUES
  ('Movilidad reducida', 'Requiere rutas sin escaleras'),
  ('Visual', 'Requiere apoyo auditivo o guía'),
  ('Auditiva', 'Requiere apoyo visual o subtítulos');

INSERT INTO recurso_3d (codigo_recurso) VALUES
  ('REC3D-0001'), ('REC3D-0002');

-- Visitantes
INSERT INTO visitante
  (tipo_documento, numero_documento, primer_nombre, segundo_nombre,
   primer_apellido, segundo_apellido, pais_origen, grupo_sanguineo,
   telefono_emergencia, contrasena, idioma_nativo) VALUES
  ('cedula',    '12345678', 'Ana',   'María', 'Pérez',  'Rojas', 'Venezuela', 'O+',  '0414-1112233', 'hash_demo_1', 'Español'),
  ('pasaporte', 'P9876543', 'John',  NULL,    'Smith',  NULL,    'Estados Unidos', 'A-', '+1-555-0100', 'hash_demo_2', 'Inglés'),
  ('cedula',    '23456789', 'Luis',  NULL,    'Mora',   'Díaz',  'Venezuela', NULL,  '0424-9988776', 'hash_demo_3', 'Español');

INSERT INTO visitante_accesibilidad
  (tipo_documento, numero_documento, tipo_accesibilidad) VALUES
  ('cedula', '12345678', 'Movilidad reducida'),
  ('pasaporte', 'P9876543', 'Auditiva');

-- Guías
INSERT INTO guia
  (numero_rtn, codigo_licencia, primer_nombre, segundo_nombre,
   primer_apellido, segundo_apellido, acreditacion, anios_trayectoria,
   tarifa_horaria, zona_asignada, contrasena) VALUES
  ('RTN-001', 'LIC-100', 'Carlos', NULL,   'Rivas',  'Peña',  'Guía nacional', 8,  15.00, 'Andes',  'hash_demo_4'),
  ('RTN-002', 'LIC-101', 'María',  'José', 'Gómez',  NULL,    'Guía regional', 3,  10.50, 'Falcón', 'hash_demo_5');

INSERT INTO guia_idioma (numero_rtn, codigo_licencia, idioma) VALUES
  ('RTN-001', 'LIC-100', 'Español'),
  ('RTN-001', 'LIC-100', 'Inglés'),
  ('RTN-002', 'LIC-101', 'Español');

INSERT INTO guia_especialidad (numero_rtn, codigo_licencia, especialidad) VALUES
  ('RTN-001', 'LIC-100', 'Montañismo'),
  ('RTN-001', 'LIC-100', 'Ecoturismo'),
  ('RTN-002', 'LIC-101', 'Historia y patrimonio');

-- Comercios
INSERT INTO comercio
  (rif, razon_social, categoria_comercial, aforo, permiso_sanitario,
   hora_apertura, hora_cierre, cuenta_bancaria, contrasena) VALUES
  ('J-12345678-9', 'Posada Los Frailejones', 'Alojamiento',  30, 'PS-0001', '08:00:00', '22:00:00', '01020000000000000001', 'hash_demo_6'),
  ('J-98765432-1', 'Café La Cumbre',         'Gastronomía',  40, 'PS-0002', '07:00:00', '19:00:00', '01020000000000000002', 'hash_demo_7');

-- Instituciones
INSERT INTO institucion
  (rif, denominacion_oficial, nivel_territorial, primer_nombre,
   segundo_nombre, primer_apellido, segundo_apellido,
   decreto_adscripcion, contrasena) VALUES
  ('G-20000001-0', 'Instituto de Turismo del Estado Mérida', 'estadal',  'Rosa', NULL, 'Linares', 'Vega',  'Decreto 001-2020', 'hash_demo_8'),
  ('G-20000002-0', 'Ministerio del Turismo', 'nacional', 'Pedro', 'Luis', 'Salas', NULL, 'Decreto 045-2019', 'hash_demo_9');