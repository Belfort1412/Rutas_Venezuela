-- =====================================================================
-- 17_seguridad_isaac.sql: roles rol_dba, rol_institucion, rol_guia con sus privilegios y cuentas
-- Autor: Isaac Rodriguez
-- Requiere: 16_seguridad_carlos.sql antes (rol_consulta)
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
DROP ROLE IF EXISTS rol_dba;
DROP ROLE IF EXISTS rol_institucion;
DROP ROLE IF EXISTS rol_guia;
CREATE ROLE rol_dba;
CREATE ROLE rol_institucion;
CREATE ROLE rol_guia;

-- ---------------------------------------------------------------------
-- [Autor: Isaac Rodriguez] Privilegios de SISTEMA (globales)
-- ---------------------------------------------------------------------
GRANT CREATE USER, PROCESS, RELOAD, SHOW DATABASES, EVENT ON *.* TO rol_dba;
GRANT ALL PRIVILEGES ON rutasvenezuela.* TO rol_dba WITH GRANT OPTION;


-- ---------------------------------------------------------------------
-- [Autor: Isaac Rodriguez] rol_guia: acompaña rutas, reporta incidencias y valida/canjea credenciales
-- ---------------------------------------------------------------------
GRANT rol_consulta TO rol_guia;
GRANT SELECT, INSERT, DELETE ON rutasvenezuela.domina TO rol_guia;
GRANT SELECT, INSERT, DELETE ON rutasvenezuela.ejerce TO rol_guia;
GRANT SELECT, INSERT, DELETE ON rutasvenezuela.acompana TO rol_guia;
GRANT SELECT ON rutasvenezuela.credencial TO rol_guia;
GRANT SELECT ON rutasvenezuela.reserva_hito TO rol_guia;
GRANT SELECT ON rutasvenezuela.reserva_servicio TO rol_guia;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_reportar_incidencia TO rol_guia;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_canjear_credencial TO rol_guia;
GRANT EXECUTE ON FUNCTION rutasvenezuela.fn_validar_credencial TO rol_guia;

-- ---------------------------------------------------------------------
-- [Autor: Isaac Rodriguez] rol_institucion: mantiene el patrimonio, la infraestructura y
-- gobierna el ciclo de vida de las incidencias; consulta reportes estratégicos
-- ---------------------------------------------------------------------
GRANT rol_consulta TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.estado TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.municipio TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.parroquia TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.hito TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.pertenece TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.horario TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.actividad TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.recurso_3d TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.anclaje TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.categoria TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.via TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.tramo TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.permite TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.parada TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.colinda TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON rutasvenezuela.sirve TO rol_institucion;
GRANT SELECT ON rutasvenezuela.incidencia TO rol_institucion;
GRANT SELECT ON rutasvenezuela.afecta_hito TO rol_institucion;
GRANT SELECT ON rutasvenezuela.afecta_tramo TO rol_institucion;
GRANT SELECT ON rutasvenezuela.confirma TO rol_institucion;
GRANT SELECT ON rutasvenezuela.cierra TO rol_institucion;
GRANT SELECT ON rutasvenezuela.prorroga TO rol_institucion;
GRANT SELECT ON rutasvenezuela.v_incidencias_vencidas TO rol_institucion;
GRANT SELECT ON rutasvenezuela.recorrido TO rol_institucion;
GRANT SELECT ON rutasvenezuela.paso TO rol_institucion;
GRANT SELECT ON rutasvenezuela.evaluacion TO rol_institucion;
GRANT SELECT ON rutasvenezuela.evalua_ruta TO rol_institucion;
GRANT SELECT ON rutasvenezuela.evalua_hito TO rol_institucion;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_registrar_territorio TO rol_institucion;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_registrar_via TO rol_institucion;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_registrar_hito TO rol_institucion;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_reportar_incidencia TO rol_institucion;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_confirmar_incidencia TO rol_institucion;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_cerrar_incidencia TO rol_institucion;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_prorrogar_incidencia TO rol_institucion;
GRANT EXECUTE ON FUNCTION rutasvenezuela.fn_incidencia_vencida TO rol_institucion;

-- Cuentas de la aplicación para estos roles
DROP USER IF EXISTS 'rv_dba'@'localhost';
CREATE USER 'rv_dba'@'localhost' IDENTIFIED BY 'Cambiar.Dba#2026' PASSWORD EXPIRE INTERVAL 90 DAY;
GRANT rol_dba TO 'rv_dba'@'localhost';
SET DEFAULT ROLE rol_dba FOR 'rv_dba'@'localhost';
DROP USER IF EXISTS 'rv_app_institucion'@'localhost';
CREATE USER 'rv_app_institucion'@'localhost' IDENTIFIED BY 'Cambiar.Institucion#2026';
GRANT rol_institucion TO 'rv_app_institucion'@'localhost';
SET DEFAULT ROLE rol_institucion FOR 'rv_app_institucion'@'localhost';
DROP USER IF EXISTS 'rv_app_guia'@'localhost';
CREATE USER 'rv_app_guia'@'localhost' IDENTIFIED BY 'Cambiar.Guia#2026';
GRANT rol_guia TO 'rv_app_guia'@'localhost';
SET DEFAULT ROLE rol_guia FOR 'rv_app_guia'@'localhost';

-- ---------------------------------------------------------------------
-- [Autor: Isaac Rodriguez] Privilegios del módulo evaluaciones y credenciales para los roles de Carlos.
-- Van aquí porque el módulo es de Isaac; rol_visitante y rol_comercio ya existen (archivo 16).
-- Si se reimporta el 16, hay que reimportar también este archivo.
-- ---------------------------------------------------------------------
GRANT SELECT ON rutasvenezuela.evaluacion TO rol_visitante;
GRANT SELECT ON rutasvenezuela.evalua_ruta TO rol_visitante;
GRANT SELECT ON rutasvenezuela.evalua_hito TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_evaluar_ruta TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_evaluar_hito TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_emitir_credencial_hito TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_emitir_credencial_servicio TO rol_visitante;
GRANT EXECUTE ON FUNCTION rutasvenezuela.fn_validar_credencial TO rol_visitante;
GRANT SELECT ON rutasvenezuela.credencial TO rol_comercio;
GRANT SELECT ON rutasvenezuela.reserva_servicio TO rol_comercio;
GRANT SELECT ON rutasvenezuela.reserva_hito TO rol_comercio;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_canjear_credencial TO rol_comercio;
GRANT EXECUTE ON FUNCTION rutasvenezuela.fn_validar_credencial TO rol_comercio;

-- ---------------------------------------------------------------------
-- [Autor: Isaac Rodriguez] Consultas del recorrido (VA01, Q01, Q02, Q03 y Q06) para todo
-- el que tenga rol_consulta: visitante, comercio, guía e institución.
-- ---------------------------------------------------------------------
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_recomendar_rutas TO rol_consulta;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_ficha_hito TO rol_consulta;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_rutas_por_categoria TO rol_consulta;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_paradas_ruta TO rol_consulta;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_incidencias_ruta TO rol_consulta;
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_servicios_ruta TO rol_consulta;

-- [Autor: Isaac Rodriguez] Consulta 4: comentarios de una ruta para todo el que tenga rol_consulta.
GRANT EXECUTE ON PROCEDURE rutasvenezuela.sp_comentarios_ruta TO rol_consulta;
