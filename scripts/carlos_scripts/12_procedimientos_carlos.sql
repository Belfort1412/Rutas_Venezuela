-- =====================================================================
-- 12_procedimientos_carlos.sql: procedimientos, funciones, vistas y eventos
-- Autor: Carlos Belfort
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
DELIMITER $$

-- [Autor: Carlos Belfort] RE-31: una incidencia activa está vencida si superó su fecha estimada
-- y ninguna prórroga sigue vigente. (El vencimiento no la cierra: solo la marca para revisión.)
CREATE FUNCTION fn_incidencia_vencida(p_numero INT, p_hoy DATE)
RETURNS BOOLEAN READS SQL DATA
BEGIN
  RETURN EXISTS (SELECT 1 FROM incidencia i
                  WHERE i.numero_reporte = p_numero AND i.estado = 'activo'
                    AND p_hoy > GREATEST(i.fecha_estimada_resolucion,
                          COALESCE((SELECT MAX(nueva_fecha_estimada) FROM prorroga p
                                     WHERE p.numero_reporte = i.numero_reporte), i.fecha_estimada_resolucion)));
END$$

-- [Autor: Carlos Belfort] Registra un guía con su primer idioma (todo guía domina >= 1 idioma).
-- La contraseña se recibe en claro y se guarda como hash SHA2-256.
CREATE PROCEDURE sp_registrar_guia(
  IN p_rtn VARCHAR(30), IN p_licencia VARCHAR(30), IN p_nombre1 VARCHAR(50), IN p_nombre2 VARCHAR(50),
  IN p_apellido1 VARCHAR(50), IN p_apellido2 VARCHAR(50), IN p_acreditacion VARCHAR(150),
  IN p_anios SMALLINT, IN p_tarifa DECIMAL(10,2), IN p_zona VARCHAR(150), IN p_clave VARCHAR(100),
  IN p_idioma VARCHAR(50))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO guia VALUES (p_rtn, p_licencia, p_nombre1, p_nombre2, p_apellido1, p_apellido2,
                           p_acreditacion, p_anios, p_tarifa, p_zona, SHA2(p_clave, 256));
  INSERT INTO domina VALUES (p_rtn, p_licencia, p_idioma);
  COMMIT;
END$$

-- [Autor: Carlos Belfort] RE-37: mueve un hito de la posición p_desde a p_hasta y renumera 1..n.
-- Los tiempos se conservan por posición (tramo de llegada); el origen queda sin tiempo (RE-38).
CREATE PROCEDURE sp_reordenar_hito(IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100),
                                   IN p_ruta VARCHAR(150), IN p_desde INT, IN p_hasta INT)
BEGIN
  DECLARE v_n INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN SET @rv_reordenando = 0; ROLLBACK; RESIGNAL; END;
  SELECT COUNT(*) INTO v_n FROM incluye WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta;
  IF p_desde NOT BETWEEN 1 AND v_n OR p_hasta NOT BETWEEN 1 AND v_n THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-37: posiciones fuera de rango';
  END IF;
  START TRANSACTION;
  SET @rv_reordenando = 1;
  DROP TEMPORARY TABLE IF EXISTS tmp_seq;
  CREATE TEMPORARY TABLE tmp_seq AS
    SELECT estado_hito, municipio_hito, parroquia_hito, nombre_hito, orden AS viejo,
           CASE WHEN orden = p_desde THEN p_hasta
                WHEN p_desde < p_hasta AND orden > p_desde AND orden <= p_hasta THEN orden - 1
                WHEN p_desde > p_hasta AND orden >= p_hasta AND orden < p_desde THEN orden + 1
                ELSE orden END AS nuevo
      FROM incluye WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta;
  DROP TEMPORARY TABLE IF EXISTS tmp_tiempos;
  CREATE TEMPORARY TABLE tmp_tiempos AS
    SELECT orden, tiempo_desde_anterior FROM incluye
     WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta;
  DELETE FROM incluye WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta;
  INSERT INTO incluye
    SELECT p_estado, p_municipio, p_ruta, s.estado_hito, s.municipio_hito, s.parroquia_hito, s.nombre_hito,
           s.nuevo, t.tiempo_desde_anterior
      FROM tmp_seq s JOIN tmp_tiempos t ON t.orden = s.nuevo;
  SET @rv_reordenando = 0;
  COMMIT;
END$$

-- [Autor: Carlos Belfort] Crea una experiencia con su primer hito y/o servicio (RE-28)
CREATE PROCEDURE sp_crear_experiencia(
  IN p_titulo VARCHAR(150), IN p_activacion DATE, IN p_rif VARCHAR(15),
  IN p_rtn VARCHAR(30), IN p_licencia VARCHAR(30),
  IN p_estado_ruta VARCHAR(60), IN p_municipio_ruta VARCHAR(100), IN p_ruta VARCHAR(150),
  IN p_descripcion VARCHAR(500), IN p_precio DECIMAL(10,2), IN p_cupo INT, IN p_descuento DECIMAL(5,2),
  IN p_vencimiento DATE, IN p_codigo VARCHAR(30),
  IN p_hito_estado VARCHAR(60), IN p_hito_municipio VARCHAR(100), IN p_hito_parroquia VARCHAR(100), IN p_hito VARCHAR(150),
  IN p_serv_rif VARCHAR(15), IN p_servicio VARCHAR(150))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  IF p_hito IS NULL AND p_servicio IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-28: la experiencia debe incluir al menos un hito o un servicio';
  END IF;
  START TRANSACTION;
  INSERT INTO experiencia VALUES (p_titulo, p_activacion, p_rif, p_rtn, p_licencia, p_estado_ruta, p_municipio_ruta,
    p_ruta, p_descripcion, p_precio, p_cupo, p_descuento, p_vencimiento, p_codigo);
  IF p_hito IS NOT NULL THEN
    INSERT INTO comprende VALUES (p_titulo, p_activacion, p_hito_estado, p_hito_municipio, p_hito_parroquia, p_hito);
  END IF;
  IF p_servicio IS NOT NULL THEN
    INSERT INTO incorpora VALUES (p_titulo, p_activacion, p_serv_rif, p_servicio);
  END IF;
  COMMIT;
END$$

-- [Autor: Carlos Belfort] Reporta una incidencia con su lugar (RE-24) y su emisor (REPORTANTE).
-- p_tipo_emisor: 'visitante' (id1 = tipo doc, id2 = número), 'guia' (id1 = RTN, id2 = licencia),
--               'institucion' (id1 = RIF).  p_lugar: 'hito' o 'tramo'.
CREATE PROCEDURE sp_reportar_incidencia(
  IN p_tipo_emisor VARCHAR(12), IN p_id1 VARCHAR(30), IN p_id2 VARCHAR(30),
  IN p_lugar VARCHAR(5), IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100),
  IN p_parroquia_o_via VARCHAR(150), IN p_hito_o_tramo VARCHAR(150),
  IN p_deteccion DATETIME, IN p_estimada DATE, IN p_narrativa VARCHAR(1000), IN p_severidad VARCHAR(8),
  OUT p_numero INT)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO incidencia (fecha_hora_deteccion, fecha_estimada_resolucion, narrativa, estado, severidad)
  VALUES (p_deteccion, p_estimada, p_narrativa, 'preliminar', p_severidad);
  SET p_numero = LAST_INSERT_ID();
  IF p_lugar = 'hito' THEN
    INSERT INTO afecta_hito VALUES (p_numero, p_estado, p_municipio, p_parroquia_o_via, p_hito_o_tramo);
  ELSEIF p_lugar = 'tramo' THEN
    INSERT INTO afecta_tramo VALUES (p_numero, p_estado, p_municipio, p_parroquia_o_via, CAST(p_hito_o_tramo AS UNSIGNED));
  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-24: el lugar debe ser hito o tramo';
  END IF;
  CASE p_tipo_emisor
    WHEN 'visitante'   THEN INSERT INTO emite_visitante VALUES (p_numero, p_id1, p_id2);
    WHEN 'guia'        THEN INSERT INTO emite_guia VALUES (p_numero, p_id1, p_id2);
    WHEN 'institucion' THEN INSERT INTO emite_institucion VALUES (p_numero, p_id1);
    ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de emisor no válido';
  END CASE;
  COMMIT;
END$$

-- [Autor: Carlos Belfort] RE-29/RE-32: la institución confirma y ratifica (o corrige) la severidad
CREATE PROCEDURE sp_confirmar_incidencia(IN p_numero INT, IN p_rif VARCHAR(15), IN p_fecha DATE, IN p_severidad VARCHAR(8))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO confirma VALUES (p_numero, p_rif, p_fecha);
  UPDATE incidencia SET severidad = COALESCE(p_severidad, severidad) WHERE numero_reporte = p_numero;
  COMMIT;
END$$

-- [Autor: Carlos Belfort] RE-30: cierre formal por la institución
CREATE PROCEDURE sp_cerrar_incidencia(IN p_numero INT, IN p_rif VARCHAR(15), IN p_fecha DATE)
BEGIN
  INSERT INTO cierra VALUES (p_numero, p_rif, p_fecha);
END$$

-- [Autor: Carlos Belfort] RE-12: prórroga justificada
CREATE PROCEDURE sp_prorrogar_incidencia(IN p_numero INT, IN p_nueva DATE, IN p_justificacion VARCHAR(500))
BEGIN
  INSERT INTO prorroga VALUES (p_numero, NOW(), p_nueva, p_justificacion);
END$$

-- [Autor: Carlos Belfort] RE-26/RE-35: emite una credencial para un hito pagado
CREATE PROCEDURE sp_emitir_credencial_hito(IN p_codigo VARCHAR(30), IN p_tipo_doc VARCHAR(10), IN p_num_doc VARCHAR(20),
  IN p_visita DATETIME, IN p_monto DECIMAL(10,2), IN p_beneficiarios INT,
  IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100), IN p_parroquia VARCHAR(100), IN p_hito VARCHAR(150))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO credencial VALUES (p_codigo, p_tipo_doc, p_num_doc, p_visita, NULL, p_monto, p_beneficiarios, 'emitido');
  INSERT INTO reserva_hito VALUES (p_codigo, p_estado, p_municipio, p_parroquia, p_hito);
  COMMIT;
END$$

-- [Autor: Carlos Belfort] RE-26: emite una credencial para un servicio
CREATE PROCEDURE sp_emitir_credencial_servicio(IN p_codigo VARCHAR(30), IN p_tipo_doc VARCHAR(10), IN p_num_doc VARCHAR(20),
  IN p_visita DATETIME, IN p_monto DECIMAL(10,2), IN p_beneficiarios INT,
  IN p_rif VARCHAR(15), IN p_servicio VARCHAR(150))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO credencial VALUES (p_codigo, p_tipo_doc, p_num_doc, p_visita, NULL, p_monto, p_beneficiarios, 'emitido');
  INSERT INTO reserva_servicio VALUES (p_codigo, p_rif, p_servicio);
  COMMIT;
END$$

-- [Autor: Carlos Belfort] Credenciales emitidas cuya fecha ya pasó pasan a 'vencido'
CREATE PROCEDURE sp_vencer_credenciales()
BEGIN
  UPDATE credencial SET estado = 'vencido'
   WHERE estado = 'emitido' AND DATE(fecha_hora_visita) < CURRENT_DATE;
END$$

DELIMITER ;

-- [Autor: Carlos Belfort] RE-31: incidencias activas con el plazo (y prórrogas) superado
CREATE VIEW v_incidencias_vencidas AS
SELECT i.numero_reporte, i.severidad, i.fecha_estimada_resolucion,
       (SELECT MAX(p.nueva_fecha_estimada) FROM prorroga p WHERE p.numero_reporte = i.numero_reporte) AS ultima_prorroga
  FROM incidencia i
 WHERE fn_incidencia_vencida(i.numero_reporte, CURRENT_DATE);

-- [Autor: Carlos Belfort] Consulta 7: experiencias vigentes por ruta
CREATE VIEW v_experiencias_vigentes AS
SELECT x.estado_ruta, x.municipio_ruta, x.nombre_ruta, x.titulo, x.fecha_activacion, x.fecha_vencimiento,
       c.razon_social AS comercio, CONCAT(g.primer_nombre, ' ', g.primer_apellido) AS guia,
       x.precio_total, x.descuento_porcentaje,
       ROUND(x.precio_total * (1 - x.descuento_porcentaje / 100), 2) AS precio_final, x.cupo_maximo
  FROM experiencia x
  JOIN comercio c ON c.rif = x.rif_promotor
  JOIN guia g ON g.numero_rtn = x.numero_rtn AND g.codigo_licencia = x.codigo_licencia
 WHERE CURRENT_DATE BETWEEN x.fecha_activacion AND x.fecha_vencimiento;
