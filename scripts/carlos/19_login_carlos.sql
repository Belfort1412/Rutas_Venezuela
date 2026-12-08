-- =====================================================================
-- 19_login_carlos.sql: inicio de sesión de cada actor con su identificador
-- (cédula o pasaporte, RTN + licencia, RIF) y su contraseña  (HU-53)
-- Autor: Carlos Belfort
-- Gestor: MariaDB 10.4 / MySQL 8
-- Se ejecuta DESPUÉS de 16_seguridad_carlos.sql y 17_seguridad_isaac.sql.
--
-- Por qué una función y una cuenta aparte:
--   Las contraseñas de visitante, guía, comercio e institución se guardan como
--   hash SHA2-256 en la columna `contrasena`, y ningún rol de la aplicación
--   puede leer esa columna (ver 16_seguridad_carlos.sql). La web entra con la
--   cuenta rv_login, que SOLO puede ejecutar fn_autenticar_actor. La función
--   corre con los privilegios de quien la creó (SQL SECURITY DEFINER), compara
--   el hash y devuelve el nombre del actor, o NULL si los datos no coinciden.
--   Nunca devuelve la contraseña ni el hash.
--   Si la función acepta, la web sigue con la cuenta del rol de ese actor
--   (rv_app_visitante, rv_app_guia, rv_app_comercio o rv_app_institucion).
-- =====================================================================
USE rutasvenezuela;

DROP FUNCTION IF EXISTS fn_autenticar_actor;
DELIMITER $$

-- [Autor: Carlos Belfort] HU-53: autenticación de un actor con su identificador y contraseña
--   p_tipo  : 'visitante', 'guia', 'comercio' o 'institucion'
--   p_id1   : visitante = tipo de documento ('cédula' o 'pasaporte'); guía = número RTN; comercio e institución = RIF
--   p_id2   : visitante = número de documento; guía = código de licencia; comercio e institución = NULL
--   p_clave : contraseña escrita por el actor (en claro; se compara con SHA2(p_clave, 256))
--   Retorna : nombre para mostrar del actor, o NULL si el identificador o la contraseña no coinciden
CREATE FUNCTION fn_autenticar_actor(p_tipo VARCHAR(20), p_id1 VARCHAR(30), p_id2 VARCHAR(30), p_clave VARCHAR(100))
RETURNS VARCHAR(250)
READS SQL DATA
SQL SECURITY DEFINER
BEGIN
  DECLARE v_hash CHAR(64) DEFAULT SHA2(p_clave, 256);
  DECLARE v_nombre VARCHAR(250) DEFAULT NULL;

  IF p_clave IS NULL OR p_clave = '' THEN
    RETURN NULL;
  END IF;

  IF p_tipo = 'visitante' THEN
    SET v_nombre = (SELECT CONCAT(primer_nombre, ' ', primer_apellido) FROM visitante
                    WHERE tipo_documento = p_id1 AND numero_documento = p_id2 AND contrasena = v_hash);
  ELSEIF p_tipo = 'guia' THEN
    SET v_nombre = (SELECT CONCAT(primer_nombre, ' ', primer_apellido) FROM guia
                    WHERE numero_rtn = p_id1 AND codigo_licencia = p_id2 AND contrasena = v_hash);
  ELSEIF p_tipo = 'comercio' THEN
    SET v_nombre = (SELECT razon_social FROM comercio
                    WHERE rif = p_id1 AND contrasena = v_hash);
  ELSEIF p_tipo = 'institucion' THEN
    SET v_nombre = (SELECT denominacion_oficial FROM institucion
                    WHERE rif = p_id1 AND contrasena = v_hash);
  END IF;

  RETURN v_nombre;
END$$

DELIMITER ;

-- ---------------------------------------------------------------------
-- [Autor: Carlos Belfort] rol_autenticacion: solo puede ejecutar la función de login
-- (no lee ninguna tabla). Lo usa la cuenta rv_login de la aplicación web.
-- ---------------------------------------------------------------------
DROP ROLE IF EXISTS rol_autenticacion;
CREATE ROLE rol_autenticacion;
GRANT EXECUTE ON FUNCTION rutasvenezuela.fn_autenticar_actor TO rol_autenticacion;

DROP USER IF EXISTS 'rv_login'@'localhost';
CREATE USER 'rv_login'@'localhost' IDENTIFIED BY 'Cambiar.Login#2026';
GRANT rol_autenticacion TO 'rv_login'@'localhost';
SET DEFAULT ROLE rol_autenticacion FOR 'rv_login'@'localhost';

-- Prueba rápida (como root): debe dar el nombre del visitante y luego NULL
-- SELECT fn_autenticar_actor('visitante', 'cédula', '30186959', 'clave30186959');
-- SELECT fn_autenticar_actor('visitante', 'cédula', '30186959', 'otra');
