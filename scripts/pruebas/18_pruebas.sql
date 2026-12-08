-- =====================================================================
-- 18_pruebas.sql : casos de prueba de las restricciones (generado por gen_pruebas.py; casos 63-65 agregados a mano)
-- Ejecutar DESPUÉS de ejecutar_todo.sql con:  mysql --force rutasvenezuela < 12_pruebas.sql
-- Cada caso [FALLA] debe devolver un error; cada caso [OK] debe funcionar.
-- Autores: Isaac Rodriguez (territorio, vías, evaluaciones, credenciales y canje) y
--          Carlos Belfort (rutas, actores, economía, incidencias)
-- =====================================================================
USE rutasvenezuela;
-- ---------- Preparación ----------
CALL sp_registrar_territorio('Nueva Esparta','Arismendi','La Asunción');
INSERT INTO visitante VALUES ('cédula','99999999','Español','Prueba',NULL,'Integridad',NULL,'Venezuela','O+','0414-0000000',SHA2('x',256));
CALL sp_emitir_credencial_hito('TEST-CRED-1','cédula','99999999','2027-01-05 09:30:00',5,1,'Distrito Capital','Libertador','Catedral','Casa Natal del Libertador');
CALL sp_emitir_credencial_hito('TEST-CRED-2','cédula','99999999','2027-01-05 09:30:00',5,1,'Distrito Capital','Libertador','Catedral','Casa Natal del Libertador');
SET @n = 0;
CALL sp_reportar_incidencia('visitante','cédula','99999999','hito','Distrito Capital','Libertador','Catedral','Plaza Bolívar de Caracas','2026-12-01 10:00:00','2026-12-10','Prueba de flujo','medio',@n);
SET @inc_vis = @n;
CALL sp_reportar_incidencia('institucion','G-20000152-4',NULL,'hito','Distrito Capital','Libertador','Catedral','Plaza Bolívar de Caracas','2026-12-01 10:00:00','2026-12-10','Prueba institucional','bajo',@n);
SET @inc_inst = @n;

-- ---------- Casos ----------

-- 01. [FALLA] RE-1: estado operativo fuera del dominio
UPDATE hito SET estado_operativo='volando' WHERE nombre_hito='Panteón Nacional';

-- 02. [FALLA] RE-16: latitud fuera de rango
UPDATE hito SET latitud=200 WHERE nombre_hito='Panteón Nacional';

-- 03. [FALLA] RE-2: modalidad de parada inválida
UPDATE parada SET modalidad='tren bala' WHERE codigo_oficial='MC-L1-CAP';

-- 04. [FALLA] RE-5: tipo de documento inválido
INSERT INTO visitante VALUES ('licencia','1','Español','A',NULL,'B',NULL,'Venezuela',NULL,'0',SHA2('x',256));

-- 05. [FALLA] RE-6: estado de vía inválido
UPDATE via SET estado='inundada' WHERE nombre_via='Avenida Universidad';

-- 06. [FALLA] RE-9: horario con apertura posterior al cierre
INSERT INTO horario VALUES ('Distrito Capital','Libertador','Catedral','Casa Natal del Libertador','lunes','18:00','08:00');

-- 07. [FALLA] RE-9: día de la semana inválido
INSERT INTO horario VALUES ('Distrito Capital','Libertador','Catedral','Casa Natal del Libertador','lunez','08:00','12:00');

-- 08. [FALLA] RE-13: actividad que termina antes de empezar
INSERT INTO actividad VALUES ('Distrito Capital','Libertador','Catedral','Casa Natal del Libertador','Prueba','2026-12-20','2026-12-10',NULL);

-- 09. [FALLA] RE-15: experiencia con descuento > 100
UPDATE experiencia SET descuento_porcentaje=150 WHERE titulo='Aventura Mukumbarí';

-- 10. [FALLA] RE-18: azimut de 360 grados
UPDATE anclaje SET azimut=360 WHERE nombre_hito='Panteón Nacional';

-- 11. [FALLA] RE-19: calificación de 6 estrellas
UPDATE evaluacion SET calificacion=6 WHERE codigo_resena='RES-2026-0001';

-- 12. [FALLA] RE-23: duración de ruta negativa
UPDATE ruta SET duracion_estimada=-5 WHERE nombre_ruta='Ruta del Orinoco';

-- 13. [FALLA] RE-47: razón social repetida (AK)
UPDATE comercio SET razon_social='Café La Cumbre' WHERE rif='J-40123456-7';

-- 14. [FALLA] Mínimo: borrar el último municipio de un estado
DELETE FROM parroquia WHERE nombre_estado='Nueva Esparta';

-- 15. [FALLA] Mínimo: guía sin idiomas
DELETE FROM domina WHERE numero_rtn=(SELECT numero_rtn FROM (SELECT * FROM domina) d GROUP BY numero_rtn HAVING COUNT(*)=1 LIMIT 1);

-- 16. [FALLA] RE-27: horario para un hito de libre acceso
INSERT INTO horario VALUES ('Distrito Capital','Libertador','Catedral','Plaza Bolívar de Caracas','lunes','08:00','12:00');

-- 17. [FALLA] RE-27: quitar el libre acceso a un hito sin horario
UPDATE hito SET libre_acceso=FALSE WHERE nombre_hito='Plaza Bolívar de Caracas';

-- 18. [FALLA] RE-37: insertar un hito con salto en el orden
INSERT INTO incluye VALUES ('Distrito Capital','Libertador','Ruta del Casco Histórico de Caracas','Distrito Capital','Libertador','La Pastora','Cuartel de la Montaña',9,10);

-- 19. [FALLA] RE-37: retirar un hito intermedio de la ruta
DELETE FROM incluye WHERE nombre_ruta='Ruta del Casco Histórico de Caracas' AND orden=2;

-- 20. [FALLA] RE-37: editar el orden directamente
UPDATE incluye SET orden=7 WHERE nombre_ruta='Ruta del Casco Histórico de Caracas' AND orden=5;

-- 21. [OK] RE-37: reordenar con el procedimiento
CALL sp_reordenar_hito('Distrito Capital','Libertador','Ruta del Casco Histórico de Caracas',5,2);

-- 22. [FALLA] RE-38: hito no inicial sin tiempo desde el anterior
INSERT INTO incluye VALUES ('Distrito Capital','Libertador','Ruta del Casco Histórico de Caracas','Distrito Capital','Libertador','La Pastora','Cuartel de la Montaña',6,NULL);

-- 23. [FALLA] Mínimo: ruta con menos de dos hitos
DELETE FROM incluye WHERE nombre_ruta='Ruta del Cacao' AND estado_ruta='Miranda' AND orden=2;

-- 24. [FALLA] Disjunta: preferencia de modo en una ruta fija
INSERT INTO prefiere VALUES ('Distrito Capital','Libertador','Ruta del Casco Histórico de Caracas','a pie');

-- 25. [FALLA] Disjunta: ruta fija con creador
UPDATE ruta SET tipo_documento_creador='cédula', numero_documento_creador='99999999' WHERE nombre_ruta='Ruta del Orinoco';

-- 26. [FALLA] RE-39: recorrido con fecha de fin pero no marcado como completado
INSERT INTO recorrido VALUES ('cédula','99999999','2026-11-01 08:00','Distrito Capital','Libertador','Ruta del Casco Histórico de Caracas','2026-11-01',FALSE);

-- 27. [FALLA] RE-40: recorrido completado sin pasos por los hitos
INSERT INTO recorrido VALUES ('cédula','99999999','2026-11-01 08:00','Distrito Capital','Libertador','Ruta del Casco Histórico de Caracas','2026-11-01',TRUE);

-- 28. [FALLA] RE-36: parada de transbordo en vía con cierre total
UPDATE parada SET es_transbordo=TRUE WHERE codigo_oficial='BUS-MER-PDP';

-- 29. [OK] RE-36: al cerrar la vía, sus paradas dejan de ser transbordo
UPDATE via SET estado='cierre total' WHERE nombre_via='Avenida Urdaneta';

-- 30. [FALLA] RE-46: sirve sin colindar con hitos de la ruta
INSERT INTO sirve VALUES ('EMB-ANG-01','Distrito Capital','Libertador','Ruta del Casco Histórico de Caracas');

-- 31. [FALLA] RE-45: experiencia con un guía que no acompaña la ruta
UPDATE experiencia SET numero_rtn='RTN-10487', codigo_licencia=(SELECT codigo_licencia FROM guia WHERE numero_rtn='RTN-10487') WHERE titulo='Aventura Mukumbarí';

-- 32. [FALLA] RE-44: experiencia con hito fuera de su ruta
INSERT INTO comprende VALUES ('Aventura Mukumbarí','2026-11-15','Distrito Capital','Libertador','Catedral','Plaza Bolívar de Caracas');

-- 33. [FALLA] RE-28: experiencia sin hitos ni servicios
CALL sp_crear_experiencia('Prueba','2026-12-01','J-40234567-8','x','y','Distrito Capital','Libertador','Ruta del Casco Histórico de Caracas','d',1,1,0,'2027-01-01',NULL,NULL,NULL,NULL,NULL,NULL,NULL);

-- 34. [FALLA] RE-24: incidencia que afecta a la vez hito y tramo
INSERT INTO afecta_tramo SELECT @inc_vis, estado_via, municipio_via, nombre_via, numero_tramo FROM tramo LIMIT 1;

-- 35. [FALLA] Categoría: incidencia con dos emisores
INSERT INTO emite_guia SELECT @inc_vis, numero_rtn, codigo_licencia FROM guia LIMIT 1;

-- 36. [FALLA] RE-29: activar un reporte de visitante sin confirmación
UPDATE incidencia SET estado='activo' WHERE numero_reporte=@inc_vis;

-- 37. [FALLA] RE-30: resolver sin cierre institucional
UPDATE incidencia SET estado='resuelto' WHERE numero_reporte=@inc_inst;

-- 38. [FALLA] RE-30: cerrar un reporte aún preliminar
CALL sp_cerrar_incidencia(@inc_vis,'G-20000152-4','2026-12-02');

-- 39. [FALLA] RE-32: confirmar un reporte hecho por una institución
CALL sp_confirmar_incidencia(@inc_inst,'G-20000289-0','2026-12-02',NULL);

-- 40. [FALLA] RE-11: confirmación anterior a la detección
CALL sp_confirmar_incidencia(@inc_vis,'G-20000289-0','2026-11-20',NULL);

-- 41. [OK] RE-29: confirmar el reporte del visitante lo activa
CALL sp_confirmar_incidencia(@inc_vis,'G-20000289-0','2026-12-02','crítico');

-- 42. [FALLA] RE-12: prórroga que no amplía el plazo
INSERT INTO prorroga VALUES (@inc_vis,'2026-12-03 10:00','2026-12-05','Sin ampliación');

-- 43. [FALLA] RE-12: cambiar la fecha estimada sin prórroga
UPDATE incidencia SET fecha_estimada_resolucion='2027-01-01' WHERE numero_reporte=@inc_vis;

-- 44. [OK] RE-30: cierre institucional resuelve la incidencia
CALL sp_cerrar_incidencia(@inc_vis,'G-20000152-4','2026-12-04');

-- 45. [FALLA] RE-41: evaluar una ruta sin haberla completado
CALL sp_evaluar_ruta('TEST-EV-1','cédula','99999999',5,5,'x','Distrito Capital','Libertador','Ruta del Casco Histórico de Caracas');

-- 46. [FALLA] RE-42: evaluar un hito sin registro de paso
CALL sp_evaluar_hito('TEST-EV-2','cédula','99999999',5,5,'x','Distrito Capital','Libertador','Catedral','Casa Natal del Libertador');

-- 47. [FALLA] RE-25: evaluación con dos objetivos
INSERT INTO evalua_hito SELECT codigo_resena,'Distrito Capital','Libertador','Catedral','Casa Natal del Libertador' FROM evalua_ruta LIMIT 1;

-- 48. [FALLA] RE-35: credencial para un hito de libre acceso
CALL sp_emitir_credencial_hito('TEST-CRED-3','cédula','99999999','2027-01-05 09:30:00',5,1,'Distrito Capital','Libertador','Catedral','Plaza Bolívar de Caracas');

-- 49. [FALLA] RE-26: credencial que reserva hito y servicio
INSERT INTO reserva_servicio SELECT 'TEST-CRED-1', rif_comercio, nombre_servicio FROM servicio LIMIT 1;

-- 50. [FALLA] RE-34: canje en una fecha distinta a la programada
CALL sp_canjear_credencial('TEST-CRED-1','guia','RTN-10450','LIC-DIS-201800','2027-01-06 10:00:00');

-- 51. [FALLA] RE-34: canje fuera del horario del hito
CALL sp_canjear_credencial('TEST-CRED-1','guia','RTN-10450','LIC-DIS-201800','2027-01-05 20:00:00');

-- 52. [OK] RE-33: canje válido
CALL sp_canjear_credencial('TEST-CRED-1','guia','RTN-10450','LIC-DIS-201800','2027-01-05 10:00:00');

-- 53. [FALLA] RE-33: segundo canje de la misma credencial
CALL sp_canjear_credencial('TEST-CRED-1','comercio','J-40234567-8',NULL,'2027-01-05 10:30:00');

-- 54. [FALLA] RE-33: reactivar una credencial canjeada
UPDATE credencial SET estado='emitido', fecha_hora_canje=NULL WHERE codigo_verificacion='TEST-CRED-1';

-- 55. [FALLA] RE-33: canjeado sin fecha de canje
UPDATE credencial SET estado='canjeado' WHERE codigo_verificacion='TEST-CRED-2';

-- 56. [FALLA] Categoría: credencial validada por comercio y guía
INSERT INTO valida_comercio VALUES ('TEST-CRED-1','J-40234567-8');

-- 57. [OK] Consulta 7: validar sin consumir
SELECT fn_validar_credencial('TEST-CRED-2');

-- 58. [OK] Consulta 5: hitos cercanos a la Plaza Bolívar (500 m)
CALL sp_hitos_cercanos(10.506098,-66.914602,920,500);

-- ---------- Mínimos de VIA (agregados el 05/12/2026) ----------

-- 59. [OK] Mínimos de VIA: registrar una vía con su tramo y su modo por procedimiento
CALL sp_registrar_via('Nueva Esparta','Arismendi','Calle de Prueba','calle','abierta','asfalto',11.0333,-63.8628,40,11.0340,-63.8620,42,'ninguno',120,'a pie');

-- 60. [FALLA] Mínimos de VIA: borrar el único tramo de la vía
DELETE FROM tramo WHERE nombre_via='Calle de Prueba';

-- 61. [FALLA] Mínimos de VIA: borrar el único modo permitido de la vía
DELETE FROM permite WHERE nombre_via='Calle de Prueba';

-- 62. [OK] Mínimos de VIA: borrar la vía completa (la cascada no choca con los mínimos)
DELETE FROM via WHERE nombre_via='Calle de Prueba';

-- ---------- Login por actor HU-53 (agregados el 08/12/2026, Carlos Belfort; requieren 19_login_carlos.sql) ----------

-- 63. [OK] HU-53: identificador y contraseña correctos devuelven el nombre del actor (debe mostrar "Prueba Integridad")
SELECT fn_autenticar_actor('visitante','cédula','99999999','x') AS actor;

-- 64. [OK] HU-53: contraseña incorrecta no autentica (debe mostrar 1)
SELECT fn_autenticar_actor('visitante','cédula','99999999','otra') IS NULL AS rechazado;

-- 65. [OK] HU-53: comercio con su RIF (debe mostrar 1)
SELECT fn_autenticar_actor('comercio','J-41567890-1',NULL,'J-41567890-1') IS NOT NULL AS aceptado;
