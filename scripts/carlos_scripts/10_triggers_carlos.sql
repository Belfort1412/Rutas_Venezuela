-- =====================================================================
-- 10_triggers_carlos.sql: triggers de las restricciones a su cargo (35 triggers)
-- Autor: Carlos Belfort
-- Gestor: MariaDB 10.4 / MySQL 8 (probado en ambos)
-- =====================================================================
USE rutasvenezuela;
DELIMITER $$

-- [Autor: Carlos Belfort] RE-27: un hito de libre acceso no tiene horario
CREATE TRIGGER trg_re27_horario_bi BEFORE INSERT ON horario FOR EACH ROW
BEGIN
  IF (SELECT libre_acceso FROM hito
      WHERE nombre_estado = NEW.estado_hito AND nombre_municipio = NEW.municipio_hito
        AND nombre_parroquia = NEW.parroquia_hito AND nombre_hito = NEW.nombre_hito) = TRUE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-27: un hito de libre acceso no tiene horario de visita';
  END IF;
END$$

-- [Autor: Carlos Belfort] RE-27: un hito que no es de libre acceso conserva al menos un horario
CREATE TRIGGER trg_re27_horario_bd BEFORE DELETE ON horario FOR EACH ROW
BEGIN
  IF (SELECT libre_acceso FROM hito
      WHERE nombre_estado = OLD.estado_hito AND nombre_municipio = OLD.municipio_hito
        AND nombre_parroquia = OLD.parroquia_hito AND nombre_hito = OLD.nombre_hito) = FALSE
     AND (SELECT COUNT(*) FROM horario
          WHERE estado_hito = OLD.estado_hito AND municipio_hito = OLD.municipio_hito
            AND parroquia_hito = OLD.parroquia_hito AND nombre_hito = OLD.nombre_hito) <= 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-27: un hito sin libre acceso debe tener al menos un horario';
  END IF;
END$$

-- [Autor: Carlos Belfort] RE-27 y RE-35 al cambiar libre_acceso de un hito
CREATE TRIGGER trg_re27_hito_bu BEFORE UPDATE ON hito FOR EACH ROW
BEGIN
  IF NEW.libre_acceso <> OLD.libre_acceso THEN
    IF NEW.libre_acceso = TRUE AND EXISTS (SELECT 1 FROM horario
        WHERE estado_hito = OLD.nombre_estado AND municipio_hito = OLD.nombre_municipio
          AND parroquia_hito = OLD.nombre_parroquia AND nombre_hito = OLD.nombre_hito) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-27: elimine los horarios antes de declarar el hito de libre acceso';
    END IF;
    IF NEW.libre_acceso = TRUE AND EXISTS (SELECT 1 FROM reserva_hito r JOIN credencial c USING (codigo_verificacion)
        WHERE r.estado_hito = OLD.nombre_estado AND r.municipio_hito = OLD.nombre_municipio
          AND r.parroquia_hito = OLD.nombre_parroquia AND r.nombre_hito = OLD.nombre_hito
          AND c.estado = 'emitido') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-35: el hito tiene credenciales emitidas; no puede pasar a libre acceso';
    END IF;
    IF NEW.libre_acceso = FALSE AND NOT EXISTS (SELECT 1 FROM horario
        WHERE estado_hito = OLD.nombre_estado AND municipio_hito = OLD.nombre_municipio
          AND parroquia_hito = OLD.nombre_parroquia AND nombre_hito = OLD.nombre_hito) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-27: registre un horario antes de quitar el libre acceso';
    END IF;
  END IF;
END$$

-- [Autor: Carlos Belfort] RE-37: los hitos de una ruta se numeran 1..n sin saltos (se agregan al final)
CREATE TRIGGER trg_re37_incluye_bi BEFORE INSERT ON incluye FOR EACH ROW
BEGIN
  IF COALESCE(@rv_reordenando, 0) = 0 AND NEW.orden <> (SELECT COUNT(*) + 1 FROM incluye
      WHERE estado_ruta = NEW.estado_ruta AND municipio_ruta = NEW.municipio_ruta
        AND nombre_ruta = NEW.nombre_ruta) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-37: el orden debe ser el siguiente consecutivo de la ruta';
  END IF;
END$$

-- [Autor: Carlos Belfort] RE-37: el orden no se edita directamente (use sp_reordenar_hito).
-- @rv_reordenando solo lo activa sp_reordenar_hito dentro de su transacción.
CREATE TRIGGER trg_re37_incluye_bu BEFORE UPDATE ON incluye FOR EACH ROW
BEGIN
  IF NEW.orden <> OLD.orden AND COALESCE(@rv_reordenando, 0) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-37: para cambiar el orden use el procedimiento sp_reordenar_hito';
  END IF;
END$$

-- [Autor: Carlos Belfort] RE-37 y "toda ruta incluye al menos dos hitos": solo se quita el último
-- y nunca por debajo de dos
CREATE TRIGGER trg_re37_incluye_bd BEFORE DELETE ON incluye FOR EACH ROW
BEGIN
  DECLARE v_total INT;
  SELECT COUNT(*) INTO v_total FROM incluye
   WHERE estado_ruta = OLD.estado_ruta AND municipio_ruta = OLD.municipio_ruta AND nombre_ruta = OLD.nombre_ruta;
  IF COALESCE(@rv_reordenando, 0) = 1 THEN
    SET v_total = v_total; -- reordenamiento controlado por sp_reordenar_hito
  ELSEIF OLD.orden <> v_total THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-37: solo se puede retirar el último hito de la ruta';
  END IF;
  IF COALESCE(@rv_reordenando, 0) = 0 AND v_total <= 2 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Toda ruta debe incluir al menos dos hitos';
  END IF;
END$$

-- [Autor: Carlos Belfort] Las preferencias de modo corresponden solo a rutas dinámicas
CREATE TRIGGER trg_prefiere_bi BEFORE INSERT ON prefiere FOR EACH ROW
BEGIN
  IF (SELECT tipo FROM ruta WHERE estado_origen = NEW.estado_ruta AND municipio_origen = NEW.municipio_ruta
      AND nombre_ruta = NEW.nombre_ruta) <> 'dinámica' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo las rutas dinámicas registran preferencias de transporte';
  END IF;
END$$

-- [Autor: Carlos Belfort] Especialización disjunta: una ruta no cambia de fija a dinámica ni al revés
CREATE TRIGGER trg_ruta_bu_tipo BEFORE UPDATE ON ruta FOR EACH ROW
BEGIN
  IF NEW.tipo <> OLD.tipo THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una ruta no puede cambiar de tipo (fija/dinámica)';
  END IF;
END$$

-- [Autor: Carlos Belfort] Todo Guia domina al menos un Idioma
CREATE TRIGGER trg_domina_bd_minimo BEFORE DELETE ON domina FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM domina WHERE numero_rtn = OLD.numero_rtn
      AND codigo_licencia = OLD.codigo_licencia) <= 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Todo guía debe dominar al menos un idioma';
  END IF;
END$$

-- [Autor: Carlos Belfort] RE-45: el guía que dirige la experiencia acompaña su ruta
CREATE TRIGGER trg_re45_experiencia_bi BEFORE INSERT ON experiencia FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM acompana a WHERE a.numero_rtn = NEW.numero_rtn
      AND a.codigo_licencia = NEW.codigo_licencia AND a.estado_ruta = NEW.estado_ruta
      AND a.municipio_ruta = NEW.municipio_ruta AND a.nombre_ruta = NEW.nombre_ruta) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-45: el guía no acompaña la ruta de la experiencia';
  END IF;
END$$

CREATE TRIGGER trg_re45_experiencia_bu BEFORE UPDATE ON experiencia FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM acompana a WHERE a.numero_rtn = NEW.numero_rtn
      AND a.codigo_licencia = NEW.codigo_licencia AND a.estado_ruta = NEW.estado_ruta
      AND a.municipio_ruta = NEW.municipio_ruta AND a.nombre_ruta = NEW.nombre_ruta) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-45: el guía no acompaña la ruta de la experiencia';
  END IF;
END$$

-- [Autor: Carlos Belfort] RE-44: los hitos de la experiencia pertenecen a su ruta
CREATE TRIGGER trg_re44_comprende_bi BEFORE INSERT ON comprende FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM experiencia x JOIN incluye i
        ON i.estado_ruta = x.estado_ruta AND i.municipio_ruta = x.municipio_ruta AND i.nombre_ruta = x.nombre_ruta
      WHERE x.titulo = NEW.titulo_experiencia AND x.fecha_activacion = NEW.fecha_activacion
        AND i.estado_hito = NEW.estado_hito AND i.municipio_hito = NEW.municipio_hito
        AND i.parroquia_hito = NEW.parroquia_hito AND i.nombre_hito = NEW.nombre_hito) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-44: el hito no forma parte de la ruta de la experiencia';
  END IF;
END$$

-- [Autor: Carlos Belfort] RE-24: exactamente un lugar afectado (hito XOR tramo)
CREATE TRIGGER trg_re24_afecta_hito_bi BEFORE INSERT ON afecta_hito FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM afecta_tramo WHERE numero_reporte = NEW.numero_reporte) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-24: la incidencia ya afecta a un tramo';
  END IF;
END$$

CREATE TRIGGER trg_re24_afecta_tramo_bi BEFORE INSERT ON afecta_tramo FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM afecta_hito WHERE numero_reporte = NEW.numero_reporte) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-24: la incidencia ya afecta a un hito';
  END IF;
END$$

CREATE TRIGGER trg_re24_afecta_hito_bd BEFORE DELETE ON afecta_hito FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-24: el lugar afectado no se elimina; elimine la incidencia completa';
END$$

CREATE TRIGGER trg_re24_afecta_tramo_bd BEFORE DELETE ON afecta_tramo FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-24: el lugar afectado no se elimina; elimine la incidencia completa';
END$$

-- [Autor: Carlos Belfort] Categoría REPORTANTE: exactamente un emisor; RE-29: el reporte de
-- visitante o guía nace preliminar; el de institución nace activo.
CREATE TRIGGER trg_emisor_visitante_bi BEFORE INSERT ON emite_visitante FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM emite_guia WHERE numero_reporte = NEW.numero_reporte)
     OR EXISTS (SELECT 1 FROM emite_institucion WHERE numero_reporte = NEW.numero_reporte) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La incidencia ya tiene un emisor';
  END IF;
  IF (SELECT estado FROM incidencia WHERE numero_reporte = NEW.numero_reporte) <> 'preliminar' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-29: el reporte de un visitante nace en estado preliminar';
  END IF;
END$$

CREATE TRIGGER trg_emisor_guia_bi BEFORE INSERT ON emite_guia FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM emite_visitante WHERE numero_reporte = NEW.numero_reporte)
     OR EXISTS (SELECT 1 FROM emite_institucion WHERE numero_reporte = NEW.numero_reporte) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La incidencia ya tiene un emisor';
  END IF;
  IF (SELECT estado FROM incidencia WHERE numero_reporte = NEW.numero_reporte) <> 'preliminar' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-29: el reporte de un guía nace en estado preliminar';
  END IF;
END$$

CREATE TRIGGER trg_emisor_institucion_bi BEFORE INSERT ON emite_institucion FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM emite_visitante WHERE numero_reporte = NEW.numero_reporte)
     OR EXISTS (SELECT 1 FROM emite_guia WHERE numero_reporte = NEW.numero_reporte) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La incidencia ya tiene un emisor';
  END IF;
END$$

CREATE TRIGGER trg_re29_emisor_institucion_ai AFTER INSERT ON emite_institucion FOR EACH ROW
BEGIN
  UPDATE incidencia SET estado = 'activo'
   WHERE numero_reporte = NEW.numero_reporte AND estado = 'preliminar';
END$$

CREATE TRIGGER trg_emisor_visitante_bd BEFORE DELETE ON emite_visitante FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El emisor de una incidencia no se elimina';
END$$
CREATE TRIGGER trg_emisor_guia_bd BEFORE DELETE ON emite_guia FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El emisor de una incidencia no se elimina';
END$$
CREATE TRIGGER trg_emisor_institucion_bd BEFORE DELETE ON emite_institucion FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El emisor de una incidencia no se elimina';
END$$

-- [Autor: Carlos Belfort] RE-11, RE-32: confirmación por institución, solo de reportes de
-- visitante o guía, en estado preliminar y no antes de la detección.
CREATE TRIGGER trg_re32_confirma_bi BEFORE INSERT ON confirma FOR EACH ROW
BEGIN
  DECLARE v_estado VARCHAR(12);
  DECLARE v_det DATETIME;
  SELECT estado, fecha_hora_deteccion INTO v_estado, v_det FROM incidencia WHERE numero_reporte = NEW.numero_reporte;
  IF NOT EXISTS (SELECT 1 FROM emite_visitante WHERE numero_reporte = NEW.numero_reporte)
     AND NOT EXISTS (SELECT 1 FROM emite_guia WHERE numero_reporte = NEW.numero_reporte) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-32: solo se confirman reportes de visitantes o guías';
  END IF;
  IF v_estado <> 'preliminar' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-29: solo se confirma una incidencia en estado preliminar';
  END IF;
  IF NEW.fecha_confirmacion < DATE(v_det) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-11: la confirmación no puede ser anterior a la detección';
  END IF;
END$$

-- [Autor: Carlos Belfort] RE-29: la confirmación activa la incidencia
CREATE TRIGGER trg_re29_confirma_ai AFTER INSERT ON confirma FOR EACH ROW
BEGIN
  UPDATE incidencia SET estado = 'activo' WHERE numero_reporte = NEW.numero_reporte;
END$$

-- [Autor: Carlos Belfort] RE-11, RE-30: cierre formal solo de incidencias activas
CREATE TRIGGER trg_re30_cierra_bi BEFORE INSERT ON cierra FOR EACH ROW
BEGIN
  DECLARE v_estado VARCHAR(12);
  DECLARE v_det DATETIME;
  SELECT estado, fecha_hora_deteccion INTO v_estado, v_det FROM incidencia WHERE numero_reporte = NEW.numero_reporte;
  IF v_estado <> 'activo' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-30: solo se cierra una incidencia activa (confirmada)';
  END IF;
  IF NEW.fecha_cierre < DATE(v_det) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-11: el cierre no puede ser anterior a la detección';
  END IF;
END$$

CREATE TRIGGER trg_re30_cierra_ai AFTER INSERT ON cierra FOR EACH ROW
BEGIN
  UPDATE incidencia SET estado = 'resuelto' WHERE numero_reporte = NEW.numero_reporte;
END$$

-- [Autor: Carlos Belfort] RE-29 y RE-30: el estado de la incidencia solo cambia por sus causas
CREATE TRIGGER trg_re29_incidencia_bu BEFORE UPDATE ON incidencia FOR EACH ROW
BEGIN
  IF NEW.estado <> OLD.estado THEN
    IF NEW.estado = 'resuelto' AND NOT EXISTS (SELECT 1 FROM cierra WHERE numero_reporte = NEW.numero_reporte) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-30: una incidencia solo se resuelve con el cierre de una institución';
    END IF;
    IF NEW.estado = 'activo' AND NOT EXISTS (SELECT 1 FROM confirma WHERE numero_reporte = NEW.numero_reporte)
       AND NOT EXISTS (SELECT 1 FROM emite_institucion WHERE numero_reporte = NEW.numero_reporte) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-29: una incidencia de visitante o guía se activa solo con confirmación';
    END IF;
    IF OLD.estado = 'resuelto' OR NEW.estado = 'preliminar' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-29/30: transición de estado no permitida';
    END IF;
  END IF;
  IF NEW.fecha_estimada_resolucion <> OLD.fecha_estimada_resolucion THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-12: la fecha estimada se extiende registrando una prórroga';
  END IF;
END$$

-- [Autor: Carlos Belfort] RE-12: la prórroga amplía el plazo y supera a las anteriores
CREATE TRIGGER trg_re12_prorroga_bi BEFORE INSERT ON prorroga FOR EACH ROW
BEGIN
  DECLARE v_estado VARCHAR(12);
  DECLARE v_fecha DATE;
  DECLARE v_det DATETIME;
  DECLARE v_max DATE;
  SELECT estado, fecha_estimada_resolucion, fecha_hora_deteccion INTO v_estado, v_fecha, v_det
    FROM incidencia WHERE numero_reporte = NEW.numero_reporte;
  SELECT MAX(nueva_fecha_estimada) INTO v_max FROM prorroga
   WHERE numero_reporte = NEW.numero_reporte AND fecha_hora_registro < NEW.fecha_hora_registro;
  IF v_estado = 'resuelto' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-12: no se prorroga una incidencia resuelta';
  END IF;
  IF NEW.fecha_hora_registro < v_det THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-12: la prórroga no puede registrarse antes de la detección';
  END IF;
  IF NEW.nueva_fecha_estimada <= v_fecha OR (v_max IS NOT NULL AND NEW.nueva_fecha_estimada <= v_max) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RE-12: la nueva fecha debe superar la estimada y las prórrogas anteriores';
  END IF;
END$$

-- [Autor: Carlos Belfort (RE-26) e Isaac Rodriguez (RE-35)] Reserva exclusiva; la de hito solo para recinto pagado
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

-- [Autor: Carlos Belfort] Categoría VALIDADOR: un solo validador por credencial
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
