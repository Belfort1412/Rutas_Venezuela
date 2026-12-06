-- =====================================================================
-- 09_triggers_isaac.sql: triggers de territorio, hitos, vías y transporte (7 triggers)
-- Autor: Isaac Rodriguez
-- Gestor: MariaDB 10.4
-- =====================================================================
-- Nota: los borrados en cascada de una clave foránea no disparan triggers,
-- así que eliminar un hito o una vía completa no choca con los mínimos de abajo.
USE rutasvenezuela;
DELIMITER $$

-- [Autor: Isaac Rodriguez] Todo hito pertenece al menos a una categoría
CREATE TRIGGER trg_pertenece_bd_minimo BEFORE DELETE ON pertenece FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM pertenece WHERE estado_hito = OLD.estado_hito
      AND municipio_hito = OLD.municipio_hito AND parroquia_hito = OLD.parroquia_hito
      AND nombre_hito = OLD.nombre_hito) <= 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Todo hito debe pertenecer al menos a una categoría';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] Toda vía tiene al menos un tramo
CREATE TRIGGER trg_tramo_bd_minimo BEFORE DELETE ON tramo FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM tramo WHERE estado_via = OLD.estado_via
      AND municipio_via = OLD.municipio_via AND nombre_via = OLD.nombre_via) <= 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Toda vía debe tener al menos un tramo';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] Una parada nueva no se ubica en una vía con cierre total
CREATE TRIGGER trg_parada_bi_via BEFORE INSERT ON parada FOR EACH ROW
BEGIN
  IF (SELECT estado FROM via WHERE nombre_estado = NEW.estado_via
      AND nombre_municipio = NEW.municipio_via AND nombre_via = NEW.nombre_via) = 'cierre total' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La parada no puede ubicarse en una vía con cierre total';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] Lo mismo al mudar una parada a otra vía
CREATE TRIGGER trg_parada_bu_via BEFORE UPDATE ON parada FOR EACH ROW
BEGIN
  IF (NEW.estado_via <> OLD.estado_via OR NEW.municipio_via <> OLD.municipio_via
      OR NEW.nombre_via <> OLD.nombre_via)
     AND (SELECT estado FROM via WHERE nombre_estado = NEW.estado_via
          AND nombre_municipio = NEW.municipio_via AND nombre_via = NEW.nombre_via) = 'cierre total' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La parada no puede ubicarse en una vía con cierre total';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RR-10: una parada sirve a una ruta solo si colinda con un hito de esa ruta
CREATE TRIGGER trg_rr10_sirve_bi BEFORE INSERT ON sirve FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM colinda c JOIN incluye i
      ON i.estado_hito = c.estado_hito AND i.municipio_hito = c.municipio_hito
     AND i.parroquia_hito = c.parroquia_hito AND i.nombre_hito = c.nombre_hito
      WHERE c.codigo_parada = NEW.codigo_parada AND i.estado_ruta = NEW.estado_ruta
        AND i.municipio_ruta = NEW.municipio_ruta AND i.nombre_ruta = NEW.nombre_ruta) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RR-10: la parada no colinda con ningún hito de la ruta';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RR-10 al cambiar la parada o la ruta de un sirve
CREATE TRIGGER trg_rr10_sirve_bu BEFORE UPDATE ON sirve FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM colinda c JOIN incluye i
      ON i.estado_hito = c.estado_hito AND i.municipio_hito = c.municipio_hito
     AND i.parroquia_hito = c.parroquia_hito AND i.nombre_hito = c.nombre_hito
      WHERE c.codigo_parada = NEW.codigo_parada AND i.estado_ruta = NEW.estado_ruta
        AND i.municipio_ruta = NEW.municipio_ruta AND i.nombre_ruta = NEW.nombre_ruta) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RR-10: la parada no colinda con ningún hito de la ruta';
  END IF;
END$$

-- [Autor: Isaac Rodriguez] RR-10: no se quita el último vecino que sostiene un sirve
CREATE TRIGGER trg_rr10_colinda_bd BEFORE DELETE ON colinda FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM sirve s JOIN incluye i
      ON i.estado_ruta = s.estado_ruta AND i.municipio_ruta = s.municipio_ruta
     AND i.nombre_ruta = s.nombre_ruta
      WHERE s.codigo_parada = OLD.codigo_parada AND i.estado_hito = OLD.estado_hito
        AND i.municipio_hito = OLD.municipio_hito AND i.parroquia_hito = OLD.parroquia_hito
        AND i.nombre_hito = OLD.nombre_hito
        AND NOT EXISTS (SELECT 1 FROM colinda c JOIN incluye i2
            ON i2.estado_hito = c.estado_hito AND i2.municipio_hito = c.municipio_hito
           AND i2.parroquia_hito = c.parroquia_hito AND i2.nombre_hito = c.nombre_hito
            WHERE c.codigo_parada = OLD.codigo_parada
              AND NOT (c.estado_hito = OLD.estado_hito AND c.municipio_hito = OLD.municipio_hito
                   AND c.parroquia_hito = OLD.parroquia_hito AND c.nombre_hito = OLD.nombre_hito)
              AND i2.estado_ruta = s.estado_ruta AND i2.municipio_ruta = s.municipio_ruta
              AND i2.nombre_ruta = s.nombre_ruta)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RR-10: la parada dejaría de colindar con la ruta que sirve';
  END IF;
END$$

DELIMITER ;
