-- =====================================================================
-- 11_funciones_isaac.sql: funciones, procedimientos y vistas de navegación y transporte
-- Autor: Isaac Rodriguez
-- Gestor: MariaDB 10.4
-- =====================================================================
USE rutasvenezuela;
DELIMITER $$

-- [Autor: Isaac Rodriguez] Distancia en metros entre dos puntos (latitud, longitud, elevación).
-- Haversine con radio terrestre de 6.371 km y el desnivel como segundo cateto.
CREATE FUNCTION fn_distancia_m(lat1 DECIMAL(9,6), lon1 DECIMAL(9,6), ele1 DECIMAL(8,2),
                               lat2 DECIMAL(9,6), lon2 DECIMAL(9,6), ele2 DECIMAL(8,2))
RETURNS DECIMAL(12,2) DETERMINISTIC
BEGIN
  DECLARE a DOUBLE;
  SET a = POW(SIN(RADIANS(lat2 - lat1) / 2), 2)
        + COS(RADIANS(lat1)) * COS(RADIANS(lat2)) * POW(SIN(RADIANS(lon2 - lon1) / 2), 2);
  RETURN SQRT(POW(2 * 6371000 * ATAN2(SQRT(a), SQRT(1 - a)), 2) + POW(ele2 - ele1, 2));
END$$

-- [Autor: Isaac Rodriguez] Minutos estimados desde un punto hasta un hito según el modo (RE-07).
-- Velocidades medias: a pie 5, bicicleta 15, transporte público 20 y vehículo adaptado 30 km/h.
-- A pie se suma 1 minuto por cada 10 m de subida (regla de Naismith).
CREATE FUNCTION fn_tiempo_hasta_hito(p_latitud DECIMAL(9,6), p_longitud DECIMAL(9,6),
    p_elevacion DECIMAL(8,2), p_estado VARCHAR(60), p_municipio VARCHAR(100),
    p_parroquia VARCHAR(100), p_hito VARCHAR(150), p_modo VARCHAR(30))
RETURNS INT READS SQL DATA
BEGIN
  DECLARE km_h INT;
  DECLARE distancia DECIMAL(12,2);
  DECLARE subida DECIMAL(8,2);
  SET km_h = CASE p_modo WHEN 'a pie' THEN 5 WHEN 'bicicleta' THEN 15
                         WHEN 'transporte público' THEN 20 WHEN 'vehículo adaptado' THEN 30 END;
  IF km_h IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-07: modo de traslado desconocido';
  END IF;
  SELECT fn_distancia_m(p_latitud, p_longitud, p_elevacion, latitud, longitud, elevacion),
         elevacion - p_elevacion
    INTO distancia, subida
    FROM hito WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
      AND nombre_parroquia = p_parroquia AND nombre_hito = p_hito;
  IF distancia IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El hito no existe';
  END IF;
  RETURN CEIL(distancia / 1000 / km_h * 60 + IF(p_modo = 'a pie' AND subida > 0, subida / 10, 0));
END$$

-- [Autor: Isaac Rodriguez] RE-36: una parada se ofrece como transbordo si es de transbordo,
-- está activa y su vía no tiene cierre total (criterio CA02).
CREATE FUNCTION fn_parada_transbordo_disponible(p_codigo VARCHAR(30))
RETURNS BOOLEAN READS SQL DATA
BEGIN
  RETURN EXISTS (SELECT 1 FROM parada p JOIN via v
      ON v.nombre_estado = p.estado_via AND v.nombre_municipio = p.municipio_via
     AND v.nombre_via = p.nombre_via
      WHERE p.codigo_oficial = p_codigo AND p.es_transbordo = TRUE
        AND p.estado = 'activa' AND v.estado <> 'cierre total');
END$$

-- [Autor: Isaac Rodriguez] Hitos disponibles a menos de p_radio_m metros de un punto,
-- del más cercano al más lejano.
CREATE PROCEDURE sp_hitos_cercanos(IN p_latitud DECIMAL(9,6), IN p_longitud DECIMAL(9,6),
                                   IN p_radio_m DECIMAL(10,2))
BEGIN
  SELECT nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, libre_acceso,
         fn_distancia_m(p_latitud, p_longitud, 0, latitud, longitud, 0) AS distancia_m
  FROM hito
  WHERE estado_operativo = 'disponible'
    AND fn_distancia_m(p_latitud, p_longitud, 0, latitud, longitud, 0) <= p_radio_m
  ORDER BY distancia_m;
END$$

-- [Autor: Isaac Rodriguez] Realidad aumentada cercana: anclajes cuyo radio de activación
-- alcanza la posición del visitante, del más cercano al más lejano.
CREATE PROCEDURE sp_ra_cercana(IN p_latitud DECIMAL(9,6), IN p_longitud DECIMAL(9,6))
BEGIN
  SELECT nombre_hito, codigo_recurso, radio_activacion_m,
         fn_distancia_m(p_latitud, p_longitud, 0, latitud, longitud, 0) AS distancia_m
  FROM anclaje
  WHERE fn_distancia_m(p_latitud, p_longitud, 0, latitud, longitud, 0) <= radio_activacion_m
  ORDER BY distancia_m;
END$$

DELIMITER ;

-- [Autor: Isaac Rodriguez] Paradas de cada ruta con el estado de su vía y si hoy
-- se puede usar como transbordo.
CREATE VIEW v_paradas_ruta AS
SELECT s.estado_ruta, s.municipio_ruta, s.nombre_ruta, p.codigo_oficial, p.nombre, p.modalidad,
       p.estado AS estado_parada, p.nombre_via, v.estado AS estado_via,
       fn_parada_transbordo_disponible(p.codigo_oficial) AS transbordo_disponible
FROM sirve s
JOIN parada p ON p.codigo_oficial = s.codigo_parada
JOIN via v ON v.nombre_estado = p.estado_via AND v.nombre_municipio = p.municipio_via
          AND v.nombre_via = p.nombre_via;
