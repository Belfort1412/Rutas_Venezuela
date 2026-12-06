-- =====================================================================
-- 09_triggers_isaac.sql: triggers de las restricciones a su cargo (25 triggers)
-- Autor: Isaac Rodriguez
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
DELIMITER $$

-- [Autor: Isaac Rodriguez] Todo Estado tiene al menos un Municipio (no se borra el último)
CREATE TRIGGER trg_municipio_bd_minimo BEFORE DELETE ON municipio FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM municipio WHERE nombre_estado = OLD.nombre_estado) <= 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Todo estado debe tener al menos un municipio';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] Todo Municipio tiene al menos una Parroquia
CREATE TRIGGER trg_parroquia_bd_minimo BEFORE DELETE ON parroquia FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM parroquia
      WHERE nombre_estado = OLD.nombre_estado AND nombre_municipio = OLD.nombre_municipio) <= 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Todo municipio debe tener al menos una parroquia';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] Toda Vía tiene al menos un Tramo (compone, VIA (1,N)). No se borra el último.
-- Borrar la vía completa sí funciona: la cascada no dispara triggers.
CREATE TRIGGER trg_tramo_bd_minimo BEFORE DELETE ON tramo FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM tramo WHERE estado_via = OLD.estado_via
      AND municipio_via = OLD.municipio_via AND nombre_via = OLD.nombre_via) <= 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Toda vía debe tener al menos un tramo';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] Toda Vía permite al menos un Modo (permite, VIA (1,N)). No se borra el último.
CREATE TRIGGER trg_permite_bd_minimo BEFORE DELETE ON permite FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM permite WHERE estado_via = OLD.estado_via
      AND municipio_via = OLD.municipio_via AND nombre_via = OLD.nombre_via) <= 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Toda vía debe permitir al menos un modo de transporte';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] Todo Hito pertenece al menos a una Categoria
CREATE TRIGGER trg_pertenece_bd_minimo BEFORE DELETE ON pertenece FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM pertenece
      WHERE estado_hito = OLD.estado_hito AND municipio_hito = OLD.municipio_hito
        AND parroquia_hito = OLD.parroquia_hito AND nombre_hito = OLD.nombre_hito) <= 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Todo hito debe pertenecer al menos a una categoría';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RE-40: un recorrido completado exige paso por cada hito de la ruta
-- (y la ruta debe tener al menos dos hitos para poder recorrerse)
CREATE TRIGGER trg_re40_recorrido_bi BEFORE INSERT ON recorrido FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM incluye WHERE estado_ruta = NEW.estado_ruta
      AND municipio_ruta = NEW.municipio_ruta AND nombre_ruta = NEW.nombre_ruta) < 2 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La ruta aún no tiene los dos hitos mínimos';
  END IF;
  IF NEW.completado = TRUE AND EXISTS (
      SELECT 1 FROM incluye i
       WHERE i.estado_ruta = NEW.estado_ruta AND i.municipio_ruta = NEW.municipio_ruta AND i.nombre_ruta = NEW.nombre_ruta
         AND NOT EXISTS (SELECT 1 FROM paso p
              WHERE p.tipo_documento = NEW.tipo_documento AND p.numero_documento = NEW.numero_documento
                AND p.estado_hito = i.estado_hito AND p.municipio_hito = i.municipio_hito
                AND p.parroquia_hito = i.parroquia_hito AND p.nombre_hito = i.nombre_hito
                AND DATE(p.fecha_hora) <= NEW.fecha_fin)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-40: falta el registro de paso por algún hito de la ruta';
  END IF;
END$$

CREATE TRIGGER trg_re40_recorrido_bu BEFORE UPDATE ON recorrido FOR EACH ROW
BEGIN
  IF NEW.completado = TRUE AND EXISTS (
      SELECT 1 FROM incluye i
       WHERE i.estado_ruta = NEW.estado_ruta AND i.municipio_ruta = NEW.municipio_ruta AND i.nombre_ruta = NEW.nombre_ruta
         AND NOT EXISTS (SELECT 1 FROM paso p
              WHERE p.tipo_documento = NEW.tipo_documento AND p.numero_documento = NEW.numero_documento
                AND p.estado_hito = i.estado_hito AND p.municipio_hito = i.municipio_hito
                AND p.parroquia_hito = i.parroquia_hito AND p.nombre_hito = i.nombre_hito
                AND DATE(p.fecha_hora) <= NEW.fecha_fin)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-40: falta el registro de paso por algún hito de la ruta';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RE-36: una parada cuya vía tiene cierre total no es transbordo
CREATE TRIGGER trg_re36_parada_bi BEFORE INSERT ON parada FOR EACH ROW
BEGIN
  IF NEW.es_transbordo = TRUE AND (SELECT estado FROM via WHERE nombre_estado = NEW.estado_via
      AND nombre_municipio = NEW.municipio_via AND nombre_via = NEW.nombre_via) = 'cierre total' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-36: la vía tiene cierre total; la parada no puede ser de transbordo';
  END IF;
END$$

CREATE TRIGGER trg_re36_parada_bu BEFORE UPDATE ON parada FOR EACH ROW
BEGIN
  IF NEW.es_transbordo = TRUE AND (SELECT estado FROM via WHERE nombre_estado = NEW.estado_via
      AND nombre_municipio = NEW.municipio_via AND nombre_via = NEW.nombre_via) = 'cierre total' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-36: la vía tiene cierre total; la parada no puede ser de transbordo';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RE-36: al cerrar totalmente una vía, sus paradas dejan de ofrecer transbordo
CREATE TRIGGER trg_re36_via_au AFTER UPDATE ON via FOR EACH ROW
BEGIN
  IF NEW.estado = 'cierre total' AND OLD.estado <> 'cierre total' THEN
    UPDATE parada SET es_transbordo = FALSE
     WHERE estado_via = NEW.nombre_estado AND municipio_via = NEW.nombre_municipio AND nombre_via = NEW.nombre_via;
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RE-46: una parada que sirve a una ruta colinda con algún hito de esa ruta
CREATE TRIGGER trg_re46_sirve_bi BEFORE INSERT ON sirve FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM colinda c JOIN incluye i
        ON i.estado_hito = c.estado_hito AND i.municipio_hito = c.municipio_hito
       AND i.parroquia_hito = c.parroquia_hito AND i.nombre_hito = c.nombre_hito
      WHERE c.codigo_parada = NEW.codigo_parada AND i.estado_ruta = NEW.estado_ruta
        AND i.municipio_ruta = NEW.municipio_ruta AND i.nombre_ruta = NEW.nombre_ruta) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-46: la parada no colinda con ningún hito de la ruta';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RE-46: no se quita una colindancia que sostiene un "sirve"
CREATE TRIGGER trg_re46_colinda_bd BEFORE DELETE ON colinda FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM sirve s
      WHERE s.codigo_parada = OLD.codigo_parada
        AND NOT EXISTS (SELECT 1 FROM colinda c JOIN incluye i
              ON i.estado_hito = c.estado_hito AND i.municipio_hito = c.municipio_hito
             AND i.parroquia_hito = c.parroquia_hito AND i.nombre_hito = c.nombre_hito
            WHERE c.codigo_parada = s.codigo_parada
              AND i.estado_ruta = s.estado_ruta AND i.municipio_ruta = s.municipio_ruta AND i.nombre_ruta = s.nombre_ruta
              AND NOT (c.estado_hito = OLD.estado_hito AND c.municipio_hito = OLD.municipio_hito
                   AND c.parroquia_hito = OLD.parroquia_hito AND c.nombre_hito = OLD.nombre_hito))) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-46: la parada sirve a una ruta gracias a este hito; retire primero el "sirve"';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RE-28: la experiencia conserva al menos un hito o un servicio
CREATE TRIGGER trg_re28_comprende_bd BEFORE DELETE ON comprende FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM comprende WHERE titulo_experiencia = OLD.titulo_experiencia
        AND fecha_activacion = OLD.fecha_activacion) = 1
     AND NOT EXISTS (SELECT 1 FROM incorpora WHERE titulo_experiencia = OLD.titulo_experiencia
        AND fecha_activacion = OLD.fecha_activacion) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-28: la experiencia debe incluir al menos un hito o un servicio';
  END IF;
END$$

CREATE TRIGGER trg_re28_incorpora_bd BEFORE DELETE ON incorpora FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM incorpora WHERE titulo_experiencia = OLD.titulo_experiencia
        AND fecha_activacion = OLD.fecha_activacion) = 1
     AND NOT EXISTS (SELECT 1 FROM comprende WHERE titulo_experiencia = OLD.titulo_experiencia
        AND fecha_activacion = OLD.fecha_activacion) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-28: la experiencia debe incluir al menos un hito o un servicio';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RE-25 y RE-41: evaluación de ruta exclusiva y con recorrido completado previo
CREATE TRIGGER trg_re41_evalua_ruta_bi BEFORE INSERT ON evalua_ruta FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM evalua_hito WHERE codigo_resena = NEW.codigo_resena) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-25: la evaluación ya es sobre un hito';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM evaluacion e JOIN recorrido r
        ON r.tipo_documento = e.tipo_documento AND r.numero_documento = e.numero_documento
      WHERE e.codigo_resena = NEW.codigo_resena AND r.completado = TRUE
        AND r.estado_ruta = NEW.estado_ruta AND r.municipio_ruta = NEW.municipio_ruta AND r.nombre_ruta = NEW.nombre_ruta
        AND r.fecha_fin <= DATE(e.fecha_emision)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-41: el visitante no ha completado un recorrido de esta ruta';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RE-25 y RE-42: evaluación de hito exclusiva y con paso previo registrado
CREATE TRIGGER trg_re42_evalua_hito_bi BEFORE INSERT ON evalua_hito FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM evalua_ruta WHERE codigo_resena = NEW.codigo_resena) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-25: la evaluación ya es sobre una ruta';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM evaluacion e JOIN paso p
        ON p.tipo_documento = e.tipo_documento AND p.numero_documento = e.numero_documento
      WHERE e.codigo_resena = NEW.codigo_resena
        AND p.estado_hito = NEW.estado_hito AND p.municipio_hito = NEW.municipio_hito
        AND p.parroquia_hito = NEW.parroquia_hito AND p.nombre_hito = NEW.nombre_hito
        AND p.fecha_hora <= e.fecha_emision) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-42: el visitante no registró su paso por este hito';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RE-25: el objetivo de una evaluación no se cambia ni se quita
CREATE TRIGGER trg_re25_evalua_ruta_bd BEFORE DELETE ON evalua_ruta FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-25: elimine la evaluación completa, no su objetivo';
END$$
CREATE TRIGGER trg_re25_evalua_hito_bd BEFORE DELETE ON evalua_hito FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-25: elimine la evaluación completa, no su objetivo';
END$$

-- [Autor: Isaac Rodriguez] RE-33 y RE-34: canje único, desde 'emitido', en la fecha programada
-- y dentro del horario operativo del hito (ese día) o del comercio que presta el servicio.
CREATE TRIGGER trg_re34_credencial_bu BEFORE UPDATE ON credencial FOR EACH ROW
BEGIN
  DECLARE v_dia VARCHAR(10);
  IF OLD.estado <> 'emitido' AND (NEW.estado <> OLD.estado OR NOT (NEW.fecha_hora_canje <=> OLD.fecha_hora_canje)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-33: la credencial ya fue canjeada, cancelada o vencida';
  END IF;
  IF NEW.estado = 'canjeado' AND NEW.fecha_hora_canje IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-33: una credencial canjeada debe tener fecha y hora de canje';
  END IF;
  IF NEW.estado = 'canjeado' AND OLD.estado = 'emitido' THEN
    IF DATE(NEW.fecha_hora_canje) <> DATE(NEW.fecha_hora_visita) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-34: el canje debe ocurrir en la fecha programada';
    END IF;
    SET v_dia = ELT(WEEKDAY(NEW.fecha_hora_visita) + 1,
                    'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo');
    IF EXISTS (SELECT 1 FROM reserva_hito WHERE codigo_verificacion = NEW.codigo_verificacion)
       AND NOT EXISTS (SELECT 1 FROM reserva_hito r JOIN horario h
              ON h.estado_hito = r.estado_hito AND h.municipio_hito = r.municipio_hito
             AND h.parroquia_hito = r.parroquia_hito AND h.nombre_hito = r.nombre_hito
           WHERE r.codigo_verificacion = NEW.codigo_verificacion AND h.dia_semana = v_dia
             AND TIME(NEW.fecha_hora_canje) BETWEEN h.hora_apertura AND h.hora_cierre) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-34: el hito no está abierto a esa hora';
    END IF;
    IF EXISTS (SELECT 1 FROM reserva_servicio WHERE codigo_verificacion = NEW.codigo_verificacion)
       AND NOT EXISTS (SELECT 1 FROM reserva_servicio r JOIN comercio c ON c.rif = r.rif_comercio
           WHERE r.codigo_verificacion = NEW.codigo_verificacion
             AND TIME(NEW.fecha_hora_canje) BETWEEN c.hora_apertura AND c.hora_cierre) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-34: el comercio no está abierto a esa hora';
    END IF;
  END IF;
END$$

-- ---------------------------------------------------------------------
-- Módulo evaluaciones y credenciales: reservas y validadores (RE-26, RE-35, categoría VALIDADOR)
-- ---------------------------------------------------------------------
-- [Autor: Isaac Rodriguez] Reserva exclusiva; la de hito solo para recinto pagado
CREATE TRIGGER trg_re35_reserva_hito_bi BEFORE INSERT ON reserva_hito FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM reserva_servicio WHERE codigo_verificacion = NEW.codigo_verificacion) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-26: la credencial ya reserva un servicio';
  END IF;
  IF (SELECT libre_acceso FROM hito WHERE nombre_estado = NEW.estado_hito AND nombre_municipio = NEW.municipio_hito
      AND nombre_parroquia = NEW.parroquia_hito AND nombre_hito = NEW.nombre_hito) = TRUE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-35: un hito de libre acceso no emite credenciales';
  END IF;
END$$

CREATE TRIGGER trg_re26_reserva_servicio_bi BEFORE INSERT ON reserva_servicio FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM reserva_hito WHERE codigo_verificacion = NEW.codigo_verificacion) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-26: la credencial ya reserva un hito';
  END IF;
END$$

CREATE TRIGGER trg_re26_reserva_hito_bd BEFORE DELETE ON reserva_hito FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-26: elimine o cancele la credencial completa';
END$$
CREATE TRIGGER trg_re26_reserva_servicio_bd BEFORE DELETE ON reserva_servicio FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-26: elimine o cancele la credencial completa';
END$$

-- [Autor: Isaac Rodriguez] Categoría VALIDADOR: un solo validador por credencial
CREATE TRIGGER trg_valida_comercio_bi BEFORE INSERT ON valida_comercio FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM valida_guia WHERE codigo_verificacion = NEW.codigo_verificacion) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La credencial ya fue validada por un guía';
  END IF;
END$$
CREATE TRIGGER trg_valida_guia_bi BEFORE INSERT ON valida_guia FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM valida_comercio WHERE codigo_verificacion = NEW.codigo_verificacion) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La credencial ya fue validada por un comercio';
  END IF;
END$$

DELIMITER ;
