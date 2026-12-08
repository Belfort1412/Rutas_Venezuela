-- =====================================================================
-- 11_procedimientos_isaac.sql: procedimientos, funciones, vistas y eventos
-- Autor: Isaac Rodriguez
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
DELIMITER $$

-- [Autor: Isaac Rodriguez] Distancia 3D en metros entre dos puntos (haversine + desnivel).
-- Solo usa decimales primitivos: no hay tipos espaciales (consulta 5).
CREATE FUNCTION fn_distancia_m(p_lat1 DECIMAL(9,6), p_lon1 DECIMAL(9,6), p_elev1 DECIMAL(8,2),
                               p_lat2 DECIMAL(9,6), p_lon2 DECIMAL(9,6), p_elev2 DECIMAL(8,2))
RETURNS DECIMAL(12,2) DETERMINISTIC NO SQL
BEGIN
  DECLARE v_r DOUBLE DEFAULT 6371000;
  DECLARE v_a DOUBLE;
  DECLARE v_plana DOUBLE;
  SET v_a = POW(SIN(RADIANS(p_lat2 - p_lat1) / 2), 2)
          + COS(RADIANS(p_lat1)) * COS(RADIANS(p_lat2)) * POW(SIN(RADIANS(p_lon2 - p_lon1) / 2), 2);
  SET v_plana = 2 * v_r * ASIN(SQRT(v_a));
  RETURN ROUND(SQRT(POW(v_plana, 2) + POW(COALESCE(p_elev2, 0) - COALESCE(p_elev1, 0), 2)), 2);
END$$

-- [Autor: Isaac Rodriguez] Tiempo estimado (min) desde el origen hasta la posición p_orden (consulta 3).
-- El tiempo de llegada no se almacena: se deriva sumando tiempo_desde_anterior.
CREATE FUNCTION fn_tiempo_hasta_hito(p_estado VARCHAR(60), p_municipio VARCHAR(100),
                                     p_ruta VARCHAR(150), p_orden INT)
RETURNS INT READS SQL DATA
BEGIN
  RETURN (SELECT COALESCE(SUM(tiempo_desde_anterior), 0) FROM incluye
           WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio
             AND nombre_ruta = p_ruta AND orden <= p_orden);
END$$

-- [Autor: Isaac Rodriguez] Consulta 7: valida autenticidad y vigencia SIN consumir el pase.
CREATE FUNCTION fn_validar_credencial(p_codigo VARCHAR(30))
RETURNS VARCHAR(120) READS SQL DATA
BEGIN
  DECLARE v_estado VARCHAR(10);
  DECLARE v_visita DATETIME;
  SELECT estado, fecha_hora_visita INTO v_estado, v_visita FROM credencial WHERE codigo_verificacion = p_codigo;
  IF v_estado IS NULL THEN RETURN 'NO EXISTE: código no auténtico'; END IF;
  IF v_estado <> 'emitido' THEN RETURN CONCAT('NO UTILIZABLE: credencial ', v_estado); END IF;
  IF DATE(v_visita) < CURRENT_DATE THEN RETURN 'NO UTILIZABLE: la fecha programada ya pasó'; END IF;
  RETURN CONCAT('VÁLIDA: canjeable el ', DATE_FORMAT(v_visita, '%d/%m/%Y'));
END$$

-- [Autor: Isaac Rodriguez] Registra estado + primer municipio + primera parroquia (mínimos del ERE)
CREATE PROCEDURE sp_registrar_territorio(IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100), IN p_parroquia VARCHAR(100))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT IGNORE INTO estado VALUES (p_estado);
  INSERT IGNORE INTO municipio VALUES (p_estado, p_municipio);
  INSERT INTO parroquia VALUES (p_estado, p_municipio, p_parroquia);
  COMMIT;
END$$

-- [Autor: Isaac Rodriguez] Registra una vía con su primer tramo y su primer modo permitido,
-- en una sola transacción (mínimos del ERE: compone y permite son (1,N) del lado de VIA).
CREATE PROCEDURE sp_registrar_via(
  IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100), IN p_via VARCHAR(150),
  IN p_tipo VARCHAR(15), IN p_estado_via VARCHAR(15), IN p_condicion VARCHAR(150),
  IN p_ini_lat DECIMAL(9,6), IN p_ini_lon DECIMAL(9,6), IN p_ini_elev DECIMAL(8,2),
  IN p_fin_lat DECIMAL(9,6), IN p_fin_lon DECIMAL(9,6), IN p_fin_elev DECIMAL(8,2),
  IN p_desnivel VARCHAR(12), IN p_longitud_m DECIMAL(9,2), IN p_modo VARCHAR(30))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO via VALUES (p_estado, p_municipio, p_via, p_tipo, p_estado_via, p_condicion);
  INSERT INTO tramo VALUES (p_estado, p_municipio, p_via, 1, p_ini_lat, p_ini_lon, p_ini_elev,
                            p_fin_lat, p_fin_lon, p_fin_elev, p_desnivel, p_longitud_m);
  INSERT INTO permite VALUES (p_estado, p_municipio, p_via, p_modo);
  COMMIT;
END$$

-- [Autor: Isaac Rodriguez] Registra un hito con su primera categoría y, si no es de libre
-- acceso, su primer horario (RE-27 y "todo hito pertenece al menos a una categoría").
CREATE PROCEDURE sp_registrar_hito(
  IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100), IN p_parroquia VARCHAR(100), IN p_nombre VARCHAR(150),
  IN p_lat DECIMAL(9,6), IN p_lon DECIMAL(9,6), IN p_elev DECIMAL(8,2), IN p_libre BOOLEAN,
  IN p_categoria VARCHAR(60), IN p_dia VARCHAR(10), IN p_apertura TIME, IN p_cierre TIME)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  IF p_libre = FALSE AND p_dia IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-27: un hito sin libre acceso requiere un horario';
  END IF;
  START TRANSACTION;
  INSERT INTO hito VALUES (p_estado, p_municipio, p_parroquia, p_nombre, p_lat, p_lon, p_elev, 'disponible', p_libre);
  INSERT INTO pertenece VALUES (p_estado, p_municipio, p_parroquia, p_nombre, p_categoria);
  IF p_libre = FALSE THEN
    INSERT INTO horario VALUES (p_estado, p_municipio, p_parroquia, p_nombre, p_dia, p_apertura, p_cierre);
  END IF;
  COMMIT;
END$$

-- [Autor: Isaac Rodriguez] RE-25/RE-41: evaluación de una ruta (evaluación + objetivo en una transacción)
CREATE PROCEDURE sp_evaluar_ruta(IN p_codigo VARCHAR(20), IN p_tipo_doc VARCHAR(10), IN p_num_doc VARCHAR(20),
  IN p_calificacion TINYINT, IN p_seguridad TINYINT, IN p_opinion VARCHAR(1000),
  IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100), IN p_ruta VARCHAR(150))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO evaluacion VALUES (p_codigo, p_tipo_doc, p_num_doc, p_calificacion, p_seguridad, NOW(), p_opinion, TRUE);
  INSERT INTO evalua_ruta VALUES (p_codigo, p_estado, p_municipio, p_ruta);
  COMMIT;
END$$

-- [Autor: Isaac Rodriguez] RE-25/RE-42: evaluación de un hito
CREATE PROCEDURE sp_evaluar_hito(IN p_codigo VARCHAR(20), IN p_tipo_doc VARCHAR(10), IN p_num_doc VARCHAR(20),
  IN p_calificacion TINYINT, IN p_seguridad TINYINT, IN p_opinion VARCHAR(1000),
  IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100), IN p_parroquia VARCHAR(100), IN p_hito VARCHAR(150))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  INSERT INTO evaluacion VALUES (p_codigo, p_tipo_doc, p_num_doc, p_calificacion, p_seguridad, NOW(), p_opinion, TRUE);
  INSERT INTO evalua_hito VALUES (p_codigo, p_estado, p_municipio, p_parroquia, p_hito);
  COMMIT;
END$$

-- [Autor: Isaac Rodriguez] RE-33/RE-34: canje único por un validador (comercio o guía).
-- p_tipo_validador: 'comercio' (id1 = RIF) o 'guia' (id1 = RTN, id2 = licencia).
CREATE PROCEDURE sp_canjear_credencial(IN p_codigo VARCHAR(30), IN p_tipo_validador VARCHAR(10),
  IN p_id1 VARCHAR(30), IN p_id2 VARCHAR(30), IN p_momento DATETIME)
BEGIN
  DECLARE v_estado VARCHAR(10);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  SELECT estado INTO v_estado FROM credencial WHERE codigo_verificacion = p_codigo FOR UPDATE;
  IF v_estado IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La credencial no existe';
  END IF;
  IF v_estado <> 'emitido' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-33: la credencial ya no es canjeable';
  END IF;
  IF p_tipo_validador = 'comercio' THEN
    INSERT INTO valida_comercio VALUES (p_codigo, p_id1);
  ELSEIF p_tipo_validador = 'guia' THEN
    INSERT INTO valida_guia VALUES (p_codigo, p_id1, p_id2);
  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de validador no válido';
  END IF;
  UPDATE credencial SET estado = 'canjeado', fecha_hora_canje = p_momento WHERE codigo_verificacion = p_codigo;
  COMMIT;
END$$

-- [Autor: Isaac Rodriguez] Consulta 5: hitos y recursos 3D cercanos a un punto (radio en metros).
-- Un grado de latitud mide unos 111 km: el BETWEEN usa idx_hito_coordenadas para no calcular
-- la distancia de todos los hitos.
CREATE PROCEDURE sp_hitos_cercanos(IN p_lat DECIMAL(9,6), IN p_lon DECIMAL(9,6), IN p_elev DECIMAL(8,2), IN p_radio_m DECIMAL(10,2))
BEGIN
  SELECT h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito, h.estado_operativo,
         fn_distancia_m(p_lat, p_lon, p_elev, h.latitud, h.longitud, h.elevacion) AS distancia_hito_m,
         a.codigo_recurso,
         fn_distancia_m(p_lat, p_lon, p_elev, a.latitud, a.longitud, a.altitud) AS distancia_anclaje_m,
         a.radio_activacion_m
    FROM hito h
    LEFT JOIN anclaje a ON a.estado_hito = h.nombre_estado AND a.municipio_hito = h.nombre_municipio
                       AND a.parroquia_hito = h.nombre_parroquia AND a.nombre_hito = h.nombre_hito
   WHERE h.latitud BETWEEN p_lat - p_radio_m / 111000 AND p_lat + p_radio_m / 111000
     AND fn_distancia_m(p_lat, p_lon, p_elev, h.latitud, h.longitud, h.elevacion) <= p_radio_m
   ORDER BY distancia_hito_m;
END$$

-- [Autor: Isaac Rodriguez] RE-26/RE-35: emite una credencial para un hito pagado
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

-- [Autor: Isaac Rodriguez] RE-26: emite una credencial para un servicio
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

-- [Autor: Isaac Rodriguez] Credenciales emitidas cuya fecha ya pasó pasan a 'vencido'
CREATE PROCEDURE sp_vencer_credenciales()
BEGIN
  UPDATE credencial SET estado = 'vencido'
   WHERE estado = 'emitido' AND DATE(fecha_hora_visita) < CURRENT_DATE;
END$$

DELIMITER ;

-- [Autor: Isaac Rodriguez] Consulta 6: paradas de una ruta y estado de su vía
CREATE VIEW v_paradas_ruta AS
SELECT s.estado_ruta, s.municipio_ruta, s.nombre_ruta, p.codigo_oficial, p.nombre AS parada, p.modalidad,
       p.estado AS estado_parada, p.es_transbordo, v.nombre_via, v.tipo AS tipo_via, v.estado AS estado_via
  FROM sirve s
  JOIN parada p ON p.codigo_oficial = s.codigo_parada
  JOIN via v ON v.nombre_estado = p.estado_via AND v.nombre_municipio = p.municipio_via AND v.nombre_via = p.nombre_via;

-- [Autor: Isaac Rodriguez] Consulta 4: valoración y seguridad promedio por ruta
CREATE VIEW v_valoracion_rutas AS
SELECT r.estado_origen, r.municipio_origen, r.nombre_ruta, r.tipo,
       COUNT(e.codigo_resena) AS total_resenas,
       ROUND(AVG(e.calificacion), 2) AS calificacion_promedio,
       ROUND(AVG(e.seguridad_percibida), 2) AS seguridad_promedio
  FROM ruta r
  LEFT JOIN evalua_ruta er ON er.estado_ruta = r.estado_origen AND er.municipio_ruta = r.municipio_origen
                          AND er.nombre_ruta = r.nombre_ruta
  LEFT JOIN evaluacion e ON e.codigo_resena = er.codigo_resena
 GROUP BY r.estado_origen, r.municipio_origen, r.nombre_ruta, r.tipo;

CREATE EVENT ev_vencer_credenciales
  ON SCHEDULE EVERY 1 DAY STARTS (CURRENT_DATE + INTERVAL 1 DAY)
  DO CALL sp_vencer_credenciales();

-- [Autor: Isaac Rodriguez] VA01: recomienda rutas fijas según tiempo disponible, modo de
-- movilidad, interés (categoría) y hora de inicio. Las dinámicas no entran: son el plan
-- personal de un visitante. Un modo sirve si alguna parada de la ruta está sobre una vía
-- que lo permite. Primero las de horario más cercano a la hora pedida, luego las mejor
-- calificadas. Cualquier filtro en NULL no se aplica.
DELIMITER $$
CREATE PROCEDURE sp_recomendar_rutas(IN p_estado VARCHAR(60), IN p_categoria VARCHAR(60),
  IN p_modo VARCHAR(30), IN p_minutos INT, IN p_hora TIME)
BEGIN
  SELECT r.estado_origen, r.municipio_origen, r.nombre_ruta, r.duracion_estimada,
         r.mejor_horario_inicio, r.nivel_dificultad,
         (SELECT GROUP_CONCAT(c.nombre_categoria ORDER BY c.nombre_categoria SEPARATOR ', ')
            FROM clasifica c
           WHERE c.estado_ruta = r.estado_origen AND c.municipio_ruta = r.municipio_origen
             AND c.nombre_ruta = r.nombre_ruta) AS categorias,
         (SELECT COUNT(*) FROM incluye i
            JOIN hito h ON h.nombre_estado = i.estado_hito AND h.nombre_municipio = i.municipio_hito
                       AND h.nombre_parroquia = i.parroquia_hito AND h.nombre_hito = i.nombre_hito
           WHERE i.estado_ruta = r.estado_origen AND i.municipio_ruta = r.municipio_origen
             AND i.nombre_ruta = r.nombre_ruta AND h.estado_operativo <> 'disponible') AS hitos_no_disponibles,
         v.calificacion_promedio, v.total_resenas,
         ABS(TIME_TO_SEC(TIMEDIFF(r.mejor_horario_inicio, COALESCE(p_hora, r.mejor_horario_inicio)))) DIV 60
           AS minutos_desde_hora_ideal
    FROM ruta r
    JOIN v_valoracion_rutas v ON v.estado_origen = r.estado_origen AND v.municipio_origen = r.municipio_origen
                             AND v.nombre_ruta = r.nombre_ruta
   WHERE r.tipo = 'fija'
     AND (p_estado IS NULL OR r.estado_origen = p_estado)
     AND (p_minutos IS NULL OR r.duracion_estimada <= p_minutos)
     AND (p_categoria IS NULL OR EXISTS (
           SELECT 1 FROM clasifica c
            WHERE c.estado_ruta = r.estado_origen AND c.municipio_ruta = r.municipio_origen
              AND c.nombre_ruta = r.nombre_ruta AND c.nombre_categoria = p_categoria))
     AND (p_modo IS NULL OR EXISTS (
           SELECT 1 FROM sirve s
             JOIN parada p ON p.codigo_oficial = s.codigo_parada
             JOIN permite pm ON pm.estado_via = p.estado_via AND pm.municipio_via = p.municipio_via
                            AND pm.nombre_via = p.nombre_via
            WHERE s.estado_ruta = r.estado_origen AND s.municipio_ruta = r.municipio_origen
              AND s.nombre_ruta = r.nombre_ruta AND pm.nombre_modo = p_modo))
   ORDER BY minutos_desde_hora_ideal, v.calificacion_promedio DESC, r.duracion_estimada;
END$$
DELIMITER ;

-- [Autor: Isaac Rodriguez] Consulta 1 (Q01): ficha de un hito y todas las rutas, fijas o
-- dinámicas, en las que aparece (CA01). Una fila por ruta; si el hito no está en ninguna,
-- sale una sola fila con la ruta vacía.
DELIMITER $$
CREATE PROCEDURE sp_ficha_hito(IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100),
  IN p_parroquia VARCHAR(100), IN p_hito VARCHAR(150))
BEGIN
  SELECT h.nombre_hito, h.nombre_estado, h.nombre_municipio, h.nombre_parroquia,
         h.estado_operativo, h.libre_acceso, h.latitud, h.longitud, h.elevacion,
         (SELECT GROUP_CONCAT(pe.nombre_categoria ORDER BY pe.nombre_categoria SEPARATOR ', ')
            FROM pertenece pe
           WHERE pe.estado_hito = h.nombre_estado AND pe.municipio_hito = h.nombre_municipio
             AND pe.parroquia_hito = h.nombre_parroquia AND pe.nombre_hito = h.nombre_hito) AS categorias,
         (SELECT GROUP_CONCAT(CONCAT(ho.dia_semana, ' ', TIME_FORMAT(ho.hora_apertura, '%H:%i'), '-',
                                     TIME_FORMAT(ho.hora_cierre, '%H:%i'))
                             ORDER BY FIELD(ho.dia_semana, 'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'),
                                      ho.hora_apertura SEPARATOR ', ')
            FROM horario ho
           WHERE ho.estado_hito = h.nombre_estado AND ho.municipio_hito = h.nombre_municipio
             AND ho.parroquia_hito = h.nombre_parroquia AND ho.nombre_hito = h.nombre_hito) AS horario,
         r.nombre_ruta AS ruta, r.tipo AS tipo_ruta, r.estado_origen AS estado_ruta, r.municipio_origen AS municipio_ruta,
         i.orden AS posicion_en_ruta,
         fn_tiempo_hasta_hito(i.estado_ruta, i.municipio_ruta, i.nombre_ruta, i.orden) AS minutos_desde_inicio
    FROM hito h
    LEFT JOIN incluye i ON i.estado_hito = h.nombre_estado AND i.municipio_hito = h.nombre_municipio
                       AND i.parroquia_hito = h.nombre_parroquia AND i.nombre_hito = h.nombre_hito
    LEFT JOIN ruta r ON r.estado_origen = i.estado_ruta AND r.municipio_origen = i.municipio_ruta
                    AND r.nombre_ruta = i.nombre_ruta
   WHERE h.nombre_estado = p_estado AND h.nombre_municipio = p_municipio
     AND h.nombre_parroquia = p_parroquia AND h.nombre_hito = p_hito
   ORDER BY r.tipo, r.nombre_ruta;
END$$

-- [Autor: Isaac Rodriguez] Consulta 2 (Q02): rutas de una categoría en un estado o municipio.
-- La categoría es de la ruta (relación clasifica del ERE). Una ruta está "en" el territorio
-- si sale de él o si alguno de sus hitos queda dentro. Filtros en NULL no se aplican.
CREATE PROCEDURE sp_rutas_por_categoria(IN p_categoria VARCHAR(60), IN p_estado VARCHAR(60),
  IN p_municipio VARCHAR(100))
BEGIN
  SELECT c.nombre_categoria AS categoria, r.nombre_ruta, r.tipo, r.estado_origen, r.municipio_origen,
         r.duracion_estimada, r.nivel_dificultad,
         (SELECT COUNT(*) FROM incluye i
           WHERE i.estado_ruta = r.estado_origen AND i.municipio_ruta = r.municipio_origen
             AND i.nombre_ruta = r.nombre_ruta) AS hitos
    FROM ruta r
    JOIN clasifica c ON c.estado_ruta = r.estado_origen AND c.municipio_ruta = r.municipio_origen
                    AND c.nombre_ruta = r.nombre_ruta
   WHERE (p_categoria IS NULL OR c.nombre_categoria = p_categoria)
     AND (p_estado IS NULL OR (r.estado_origen = p_estado AND (p_municipio IS NULL OR r.municipio_origen = p_municipio))
          OR EXISTS (SELECT 1 FROM incluye i
                      WHERE i.estado_ruta = r.estado_origen AND i.municipio_ruta = r.municipio_origen
                        AND i.nombre_ruta = r.nombre_ruta AND i.estado_hito = p_estado
                        AND (p_municipio IS NULL OR i.municipio_hito = p_municipio)))
   ORDER BY c.nombre_categoria, r.estado_origen, r.nombre_ruta;
END$$
DELIMITER ;

-- [Autor: Isaac Rodriguez] Consulta 6 completa (Q06): paradas de una ruta con el estado de su
-- vía y las incidencias activas sobre sus tramos. CA02: una parada de transbordo no sirve
-- para transbordar si su vía tiene cierre total o la parada no está activa.
DELIMITER $$
CREATE PROCEDURE sp_paradas_ruta(IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100), IN p_ruta VARCHAR(150))
BEGIN
  SELECT pr.parada, pr.codigo_oficial, pr.modalidad, pr.estado_parada, p.accesibilidad,
         TIME_FORMAT(p.hora_apertura, '%H:%i') AS abre, TIME_FORMAT(p.hora_cierre, '%H:%i') AS cierra,
         pr.nombre_via, pr.tipo_via, pr.estado_via,
         (SELECT COUNT(DISTINCT i.numero_reporte) FROM afecta_tramo t
            JOIN incidencia i ON i.numero_reporte = t.numero_reporte
           WHERE t.estado_via = p.estado_via AND t.municipio_via = p.municipio_via
             AND t.nombre_via = p.nombre_via AND i.estado = 'activo') AS incidencias_activas_via,
         (pr.es_transbordo AND pr.estado_via <> 'cierre total' AND pr.estado_parada = 'activa') AS transbordo_disponible
    FROM v_paradas_ruta pr
    JOIN parada p ON p.codigo_oficial = pr.codigo_oficial
   WHERE pr.estado_ruta = p_estado AND pr.municipio_ruta = p_municipio AND pr.nombre_ruta = p_ruta
   ORDER BY pr.parada;
END$$

-- [Autor: Isaac Rodriguez] Q06 (parte incidencias): incidencias no resueltas que tocan la ruta,
-- sea en uno de sus hitos o en la vía de una de sus paradas. 'preliminar' = aún sin verificar.
CREATE PROCEDURE sp_incidencias_ruta(IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100), IN p_ruta VARCHAR(150))
BEGIN
  SELECT i.numero_reporte, i.estado, i.severidad, 'hito' AS afecta, ah.nombre_hito AS lugar,
         DATE(i.fecha_hora_deteccion) AS detectada, i.fecha_estimada_resolucion, i.narrativa
    FROM incidencia i
    JOIN afecta_hito ah ON ah.numero_reporte = i.numero_reporte
    JOIN incluye inc ON inc.estado_hito = ah.estado_hito AND inc.municipio_hito = ah.municipio_hito
                    AND inc.parroquia_hito = ah.parroquia_hito AND inc.nombre_hito = ah.nombre_hito
   WHERE inc.estado_ruta = p_estado AND inc.municipio_ruta = p_municipio AND inc.nombre_ruta = p_ruta
     AND i.estado <> 'resuelto'
  UNION
  SELECT i.numero_reporte, i.estado, i.severidad, 'vía', t.nombre_via,
         DATE(i.fecha_hora_deteccion), i.fecha_estimada_resolucion, i.narrativa
    FROM incidencia i
    JOIN afecta_tramo t ON t.numero_reporte = i.numero_reporte
    JOIN parada p ON p.estado_via = t.estado_via AND p.municipio_via = t.municipio_via AND p.nombre_via = t.nombre_via
    JOIN sirve s ON s.codigo_parada = p.codigo_oficial
   WHERE s.estado_ruta = p_estado AND s.municipio_ruta = p_municipio AND s.nombre_ruta = p_ruta
     AND i.estado <> 'resuelto'
   ORDER BY numero_reporte;
END$$

-- [Autor: Isaac Rodriguez] Consulta 3 (Q03): servicios que complementan los hitos de una ruta,
-- desde una posición dada, y cuánto se tarda en llegar a cada uno. El tiempo se deriva de la
-- propia ruta (suma de tiempo_desde_anterior entre la posición de partida y el hito).
CREATE PROCEDURE sp_servicios_ruta(IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100), IN p_ruta VARCHAR(150),
  IN p_tipologia VARCHAR(60), IN p_desde_orden INT)
BEGIN
  DECLARE v_desde INT DEFAULT COALESCE(p_desde_orden, 1);
  SELECT inc.orden AS posicion, inc.nombre_hito AS hito, s.nombre_servicio AS servicio, s.tipologia,
         co.razon_social AS comercio,
         CONCAT(TIME_FORMAT(co.hora_apertura, '%H:%i'), '-', TIME_FORMAT(co.hora_cierre, '%H:%i')) AS horario_comercio,
         fn_tiempo_hasta_hito(p_estado, p_municipio, p_ruta, inc.orden)
           - fn_tiempo_hasta_hito(p_estado, p_municipio, p_ruta, v_desde) AS minutos_para_llegar
    FROM incluye inc
    JOIN complementa c ON c.estado_hito = inc.estado_hito AND c.municipio_hito = inc.municipio_hito
                      AND c.parroquia_hito = inc.parroquia_hito AND c.nombre_hito = inc.nombre_hito
    JOIN servicio s ON s.rif_comercio = c.rif_comercio AND s.nombre_servicio = c.nombre_servicio
    JOIN comercio co ON co.rif = s.rif_comercio
   WHERE inc.estado_ruta = p_estado AND inc.municipio_ruta = p_municipio AND inc.nombre_ruta = p_ruta
     AND inc.orden >= v_desde
     AND (p_tipologia IS NULL OR s.tipologia = p_tipologia)
   ORDER BY inc.orden, s.nombre_servicio;
END$$
DELIMITER ;

DELIMITER $$
-- [Autor: Isaac Rodriguez] Consulta 4 (Q04): valoraciones, seguridad percibida y comentarios
-- que dejaron los visitantes sobre una ruta, de la más reciente a la más antigua.
CREATE PROCEDURE sp_comentarios_ruta(IN p_estado VARCHAR(60), IN p_municipio VARCHAR(100), IN p_ruta VARCHAR(150))
BEGIN
  SELECT e.fecha_emision, CONCAT(v.primer_nombre, ' ', LEFT(v.primer_apellido, 1), '.') AS visitante,
         v.pais_origen, e.calificacion, e.seguridad_percibida, e.opinion, e.recorrido_verificado
    FROM evalua_ruta er
    JOIN evaluacion e ON e.codigo_resena = er.codigo_resena
    JOIN visitante v ON v.tipo_documento = e.tipo_documento AND v.numero_documento = e.numero_documento
   WHERE er.estado_ruta = p_estado AND er.municipio_ruta = p_municipio AND er.nombre_ruta = p_ruta
   ORDER BY e.fecha_emision DESC, e.codigo_resena;
END$$
DELIMITER ;
