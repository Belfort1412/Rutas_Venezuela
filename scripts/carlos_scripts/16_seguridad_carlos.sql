-- =====================================================================
-- 16_seguridad_carlos.sql: roles rol_consulta, rol_admin_plataforma, rol_visitante, rol_comercio con sus privilegios y cuentas
-- Autor: Carlos Belfort
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
DROP ROLE IF EXISTS rol_consulta;
DROP ROLE IF EXISTS rol_admin_plataforma;
DROP ROLE IF EXISTS rol_visitante;
DROP ROLE IF EXISTS rol_comercio;
CREATE ROLE rol_consulta;
CREATE ROLE rol_admin_plataforma;
CREATE ROLE rol_visitante;
CREATE ROLE rol_comercio;

-- [Autor: Carlos Belfort] Administrador funcional de la plataforma: CRUD completo de datos, sin cambiar la estructura
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE, SHOW VIEW ON rutasvenezuela.* TO rol_admin_plataforma;

-- ---------------------------------------------------------------------
-- [Autor: Carlos Belfort] rol_consulta: catálogo público (sin datos personales)
-- ---------------------------------------------------------------------
GRANT SELECT ON rutasvenezuela.estado TO rol_consulta;
GRANT SELECT ON rutasvenezuela.municipio TO rol_consulta;
GRANT SELECT ON rutasvenezuela.parroquia TO rol_consulta;
GRANT SELECT ON rutasvenezuela.hito TO rol_consulta;
GRANT SELECT ON rutasvenezuela.categoria TO rol_consulta;
GRANT SELECT ON rutasvenezuela.pertenece TO rol_consulta;
GRANT SELECT ON rutasvenezuela.horario TO rol_consulta;
GRANT SELECT ON rutasvenezuela.actividad TO rol_consulta;
GRANT SELECT ON rutasvenezuela.recurso_3d TO rol_consulta;
GRANT SELECT ON rutasvenezuela.anclaje TO rol_consulta;
GRANT SELECT ON rutasvenezuela.ruta TO rol_consulta;
GRANT SELECT ON rutasvenezuela.clasifica TO rol_consulta;
GRANT SELECT ON rutasvenezuela.incluye TO rol_consulta;
GRANT SELECT ON rutasvenezuela.modo TO rol_consulta;
GRANT SELECT ON rutasvenezuela.via TO rol_consulta;
GRANT SELECT ON rutasvenezuela.tramo TO rol_consulta;
GRANT SELECT ON rutasvenezuela.permite TO rol_consulta;
GRANT SELECT ON rutasvenezuela.parada TO rol_consulta;
GRANT SELECT ON rutasvenezuela.colinda TO rol_consulta;
GRANT SELECT ON rutasvenezuela.sirve TO rol_consulta;
GRANT SELECT ON rutasvenezuela.servicio TO rol_consulta;
GRANT SELECT ON rutasvenezuela.complementa TO rol_consulta;
GRANT SELECT ON rutasvenezuela.experiencia TO rol_consulta;
GRANT SELECT ON rutasvenezuela.comprende TO rol_consulta;
GRANT SELECT ON rutasvenezuela.incorpora TO rol_consulta;
GRANT SELECT ON rutasvenezuela.idioma TO rol_consulta;
GRANT SELECT ON rutasvenezuela.especialidad TO rol_consulta;
GRANT SELECT ON rutasvenezuela.accesibilidad TO rol_consulta;
GRANT SELECT ON rutasvenezuela.v_experiencias_vigentes TO rol_consulta;
GRANT SELECT ON rutasvenezuela.v_paradas_ruta TO rol_consulta;
GRANT SELECT ON rutasvenezuela.v_valoracion_rutas TO rol_consulta;
-- Datos públicos de guías y comercios: privilegio por COLUMNA (nunca la contraseña ni la cuenta bancaria)
GRANT SELECT (numero_rtn, codigo_licencia, primer_nombre, primer_apellido, acreditacion,
              anios_trayectoria, tarifa_horaria, zona_asignada) ON rutasvenezuela.guia TO rol_consulta;
GRANT SELECT (rif, razon_social, categoria_comercial, aforo, hora_apertura, hora_cierre) ON rutasvenezuela.comercio TO rol_consulta;
GRANT SELECT ON rutasvenezuela.domina TO rol_consulta;
GRANT SELECT ON rutasvenezuela.ejerce TO rol_consulta;
GRANT SELECT ON rutasvenezuela.acompana TO rol_consulta;
GRANT EXECUTE ON FUNCTION rutasvenezuela.fn_distancia_m TO rol_consulta;
GRANT EXECUTE ON FUNCTION rutasvenezuela.fn_tiempo_hasta_hito TO rol_consulta;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_hitos_cercanos TO rol_consulta;

-- ---------------------------------------------------------------------
-- [Autor: Carlos Belfort] rol_visitante: arma rutas dinámicas, registra pasos y
-- recorridos, evalúa, compra credenciales y reporta incidencias
-- ---------------------------------------------------------------------
GRANT rol_consulta TO rol_visitante;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.ruta TO rol_visitante;
GRANT INSERT, DELETE ON rutasvenezuela.incluye TO rol_visitante;
GRANT INSERT, DELETE ON rutasvenezuela.prefiere TO rol_visitante;
GRANT INSERT, DELETE ON rutasvenezuela.clasifica TO rol_visitante;
GRANT SELECT, INSERT ON rutasvenezuela.paso TO rol_visitante;
GRANT SELECT, INSERT, UPDATE ON rutasvenezuela.recorrido TO rol_visitante;
GRANT SELECT, UPDATE ON rutasvenezuela.requiere TO rol_visitante;
GRANT SELECT ON rutasvenezuela.evaluacion TO rol_visitante;
GRANT SELECT ON rutasvenezuela.evalua_ruta TO rol_visitante;
GRANT SELECT ON rutasvenezuela.evalua_hito TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_reordenar_hito TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_evaluar_ruta TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_evaluar_hito TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_emitir_credencial_hito TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_emitir_credencial_servicio TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_reportar_incidencia TO rol_visitante;
GRANT EXECUTE ON FUNCTION rutasvenezuela.fn_validar_credencial TO rol_visitante;

-- ---------------------------------------------------------------------
-- [Autor: Carlos Belfort] rol_comercio: gestiona sus servicios y experiencias; canjea credenciales
-- ---------------------------------------------------------------------
GRANT rol_consulta TO rol_comercio;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.servicio TO rol_comercio;
GRANT INSERT, DELETE ON rutasvenezuela.complementa TO rol_comercio;
GRANT UPDATE, DELETE ON rutasvenezuela.experiencia TO rol_comercio;
GRANT INSERT, DELETE ON rutasvenezuela.comprende TO rol_comercio;
GRANT INSERT, DELETE ON rutasvenezuela.incorpora TO rol_comercio;
GRANT SELECT ON rutasvenezuela.credencial TO rol_comercio;
GRANT SELECT ON rutasvenezuela.reserva_servicio TO rol_comercio;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_crear_experiencia TO rol_comercio;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_canjear_credencial TO rol_comercio;
GRANT EXECUTE ON FUNCTION rutasvenezuela.fn_validar_credencial TO rol_comercio;

-- Cuentas de la aplicación para estos roles
DROP USER IF EXISTS 'rv_admin'@'localhost';
CREATE USER 'rv_admin'@'localhost' IDENTIFIED BY 'Cambiar.Admin#2026';
GRANT rol_admin_plataforma TO 'rv_admin'@'localhost';
SET DEFAULT ROLE rol_admin_plataforma FOR 'rv_admin'@'localhost';
DROP USER IF EXISTS 'rv_app_visitante'@'localhost';
CREATE USER 'rv_app_visitante'@'localhost' IDENTIFIED BY 'Cambiar.Visitante#2026';
GRANT rol_visitante TO 'rv_app_visitante'@'localhost';
SET DEFAULT ROLE rol_visitante FOR 'rv_app_visitante'@'localhost';
DROP USER IF EXISTS 'rv_app_comercio'@'localhost';
CREATE USER 'rv_app_comercio'@'localhost' IDENTIFIED BY 'Cambiar.Comercio#2026';
GRANT rol_comercio TO 'rv_app_comercio'@'localhost';
SET DEFAULT ROLE rol_comercio FOR 'rv_app_comercio'@'localhost';
