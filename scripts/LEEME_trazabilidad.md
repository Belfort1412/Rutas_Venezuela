# RutasVenezuela – Segunda entrega: scripts de la base de datos (MariaDB 10.4 / MySQL 8)

Scripts de la segunda entrega, reescritos para coincidir con el documento **"Traducción y restricciones"** de la primera entrega
(mismas relaciones, nombres, claves y numeración RE-1 … RE-47).

## Organización: cada integrante sube su parte

```
scripts/
├── 00_comun_database.sql        común (crea la base)
├── ejecutar_todo.sql            común (corre todo en el orden correcto)
├── LEEME_trazabilidad.md        común
├── pruebas/18_pruebas.sql       común (65 casos)
├── isaac/   01, 03, 05, 08, 09, 11, 13, 15, 17 → Isaac Rodriguez
└── carlos/  02, 04, 06, 07, 10, 12, 14, 16, 19 → Carlos Belfort
```

La numeración global indica el orden de ejecución, porque los módulos dependen entre sí
(rutas usa territorio, sirve usa rutas, los datos de Carlos usan los hitos y tramos de Isaac, etc.).

| # | Archivo | Contenido | Autor |
|---|---|---|---|
| 00 | 00_comun_database.sql | DROP/CREATE de la base | Común |
| 01 | isaac/01_territorio_hitos_ra.sql | estado, municipio, parroquia, hito, categoria, pertenece, horario, actividad, recurso_3d, anclaje (10 tablas) e índice `idx_hito_coordenadas` | Isaac |
| 02 | carlos/02_actores.sql | idioma, especialidad, accesibilidad, visitante, guia, comercio, institucion, domina, ejerce, requiere (10) | Carlos |
| 03 | isaac/03_vias_transporte.sql | modo, via, tramo, permite, parada, colinda (6) | Isaac |
| 04 | carlos/04_rutas_recorridos.sql | ruta, clasifica, incluye, prefiere, acompana, recorrido, paso (7) | Carlos |
| 05 | isaac/05_sirve.sql | sirve (1) | Isaac |
| 06 | carlos/06_economia_experiencias.sql | servicio, experiencia, comprende, incorpora, complementa (5) | Carlos |
| 07 | carlos/07_incidencias.sql | incidencia, afecta_*, emite_*, confirma, cierra, prorroga (9) | Carlos |
| 08 | isaac/08_evaluaciones_credenciales.sql | evaluacion, evalua_*, credencial, reserva_*, valida_* (8) e índice `idx_credencial_estado_visita` | Isaac |
| 09 | isaac/09_triggers_isaac.sql | 25 triggers | Isaac |
| 10 | carlos/10_triggers_carlos.sql | 29 triggers | Carlos |
| 11 | isaac/11_procedimientos_isaac.sql | 17 procedimientos, 3 funciones, 2 vistas y el evento | Isaac |
| 12 | carlos/12_procedimientos_carlos.sql | 7 procedimientos, 1 función y 2 vistas | Carlos |
| 13 | isaac/13_datos_isaac.sql | datos de territorio, hitos, RA, modos, vías y paradas | Isaac |
| 14 | carlos/14_datos_carlos.sql | datos de actores, rutas, recorridos, economía e incidencias | Carlos |
| 15 | isaac/15_datos_isaac_complemento.sql | datos de sirve, evaluaciones y credenciales (necesitan las rutas, visitantes y comercios del 14) | Isaac |
| 16 | carlos/16_seguridad_carlos.sql | roles rol_consulta, rol_admin_plataforma, rol_visitante, rol_comercio y sus cuentas | Carlos |
| 17 | isaac/17_seguridad_isaac.sql | roles rol_dba, rol_institucion, rol_guia, privilegios de sistema y cuentas; privilegios del módulo evaluaciones y credenciales para rol_visitante y rol_comercio | Isaac |
| 18 | pruebas/18_pruebas.sql | 65 casos de prueba (63-65: login, Carlos) | Común |
| 19 | carlos/19_login_carlos.sql | función `fn_autenticar_actor`, rol `rol_autenticacion` y cuenta `rv_login` (login por actor, HU-53) | Carlos |

## Cómo ejecutar

- **Consola (XAMPP Shell o terminal), desde la carpeta scripts:**
  `mysql -u root --default-character-set=utf8mb4 < ejecutar_todo.sql`
  `mysql -u root --force rutasvenezuela < pruebas/18_pruebas.sql`
- **phpMyAdmin:** importar los archivos uno por uno en el orden 00 → 17 y después 19 (phpMyAdmin no admite SOURCE).
  No importar las pruebas en phpMyAdmin: fallan a propósito y phpMyAdmin se detiene en el primer error.

Probado en MariaDB 10.11 con lo que hay en main al 08/12/2026: todo corre sin errores y los 65 casos dan el resultado esperado.
Seguridad escrita para MariaDB (XAMPP 10.4).

## Trazabilidad: restricción → mecanismo

> **Cambio de autoría (05/12/2026):** para balancear la carga, la implementación del módulo de evaluaciones y credenciales pasó de Carlos a Isaac: tablas (08), los triggers de reservas y validadores, `sp_emitir_credencial_hito`, `sp_emitir_credencial_servicio`, `sp_vencer_credenciales`, sus datos y sus privilegios. En el PDF de traducción ese módulo figuraba como de Carlos. En la tabla de abajo, "Formuló" es la autoría del PDF de la 1ra entrega y "Implementó" sale del archivo donde está cada mecanismo (también lo dice el comentario `[Autor: …]` de cada objeto). Carga final (main, 08/12/2026): Isaac 25 tablas, 25 triggers, 17 procedimientos, 3 funciones, 2 vistas, 1 evento y 2 índices; Carlos 31 tablas, 29 triggers, 7 procedimientos, 2 funciones y 2 vistas.
> Si se reimporta `16_seguridad_carlos.sql` (que recrea sus roles), hay que reimportar también `17_seguridad_isaac.sql`.

> Un CHECK vive dentro de su tabla. Por eso algunas restricciones de un integrante quedan en el archivo de tabla del otro (p. ej. RE-16, de Carlos, en las tablas de Isaac). La autoría de la restricción es la de esta tabla; la del archivo, la de la tabla.

| RE | Regla (resumen) | Mecanismo | Archivo | Formuló (1ra entrega) | Implementó |
|---|---|---|---|---|---|
| 1 | Estado operativo del hito | CHECK `dom_hito_estado_operativo` | 01 | Carlos | Isaac |
| 2 | Modalidad y estado de la parada | CHECK `dom_parada_modalidad`, `dom_parada_estado` | 03 | Isaac | Isaac |
| 3 | Estado y severidad de la incidencia | CHECK `dom_incidencia_estado`, `dom_incidencia_severidad` | 07 | Carlos | Carlos |
| 4 | Estado de la credencial | CHECK `dom_credencial_estado` | 08 | Isaac | Isaac |
| 5 | Documento y grupo sanguíneo | CHECK `dom_visitante_tipo_documento`, `dom_visitante_grupo_sanguineo` | 02 | Carlos | Carlos |
| 6 | Tipo y estado de la vía | CHECK `dom_via_tipo`, `dom_via_estado` | 03 | Isaac | Isaac |
| 7 | Modos y desnivel del tramo | CHECK `dom_modo_nombre_modo`, `dom_tramo_tipo_desnivel` | 03 | Isaac | Isaac |
| 8 | Nivel territorial | CHECK `dom_institucion_nivel_territorial` | 02 | Isaac | Carlos |
| 9 | Día y horas del horario | CHECK `dom_horario_dia_semana`, `exp_horario_r_09` | 01 | Isaac | Isaac |
| 10 | Horario de la parada | CHECK `exp_parada_r_10` | 03 | Carlos | Isaac |
| 11 | Fechas de incidencia ≥ detección | CHECK `exp_incidencia_r_11` + triggers `trg_re32_confirma_bi`, `trg_re30_cierra_bi` | 07, 10 | Carlos | Carlos |
| 12 | Prórroga amplía el plazo | `trg_re12_prorroga_bi`; `trg_re29_incidencia_bu` impide editar la fecha a mano | 10 | Carlos | Carlos |
| 13 | Actividad no termina antes de empezar | CHECK | 01 | Isaac | Isaac |
| 14 | Recorrido no termina antes de empezar | CHECK | 04 | Isaac | Carlos |
| 15 | Vigencia, cupo, descuento y precio de la experiencia | CHECK `exp_experiencia_r_15`, `dom_experiencia_cupo_maximo`, `dom_experiencia_descuento_porcentaje`, `dom_experiencia_precio_total` | 06 | Carlos | Carlos |
| 16 | Coordenadas de hito, parada y anclaje | CHECK `dom_parada_latitud`, `dom_parada_longitud`, `dom_hito_latitud`, `dom_hito_longitud`, `dom_anclaje_latitud`, `dom_anclaje_longitud` | 01, 03 | Carlos | Isaac |
| 17 | Coordenadas y longitud del tramo | CHECK `exp_tramo_r_17`, `dom_tramo_longitud_m` | 03 | Carlos | Isaac |
| 18 | Orientación, radio y escala del anclaje | CHECK `dom_anclaje_azimut`, `dom_anclaje_rotacion`, `dom_anclaje_inclinacion`, `dom_anclaje_radio_activacion_m`, `dom_anclaje_escala` | 01 | Carlos | Isaac |
| 19 | Calificación y seguridad 1–5 | CHECK | 08 | Isaac | Isaac |
| 20 | Beneficiarios ≥ 1 y monto ≥ 0 | CHECK | 08 | Isaac | Isaac |
| 21 | Frecuencia, aforo y tarifa de la parada | CHECK | 03 | Isaac | Isaac |
| 22 | Aforo/horario de comercio; años/tarifa del guía | CHECK | 02 | Isaac | Carlos |
| 23 | Duración de ruta > 0 | CHECK | 04 | Isaac | Carlos |
| 24 | Incidencia afecta hito XOR tramo | `trg_re24_*` (4) + `sp_reportar_incidencia` | 10, 12 | Carlos | Carlos |
| 25 | Evaluación de ruta XOR hito | `trg_re41_*`, `trg_re42_*`, `trg_re25_*_bd` + `sp_evaluar_ruta/hito` | 09, 11 | Isaac | Isaac |
| 26 | Credencial reserva hito XOR servicio | `trg_re35_reserva_hito_bi`, `trg_re26_*` + `sp_emitir_credencial_*` | 09, 11 | Carlos | Isaac |
| 27 | Libre acceso ↔ sin horario | `trg_re27_*` (3) + `sp_registrar_hito` | 10, 11 | Carlos | Carlos y Isaac |
| 28 | Experiencia con ≥ 1 hito o servicio | `trg_re28_*_bd` + `sp_crear_experiencia` | 09, 12 | Isaac | Carlos y Isaac |
| 29 | Preliminar ↔ reporte de visitante/guía sin confirmar | `trg_emisor_*_bi`, `trg_re29_*` | 10 | Carlos | Carlos |
| 30 | Resuelta ↔ cierre institucional | `trg_re30_cierra_bi/ai`, `trg_re29_incidencia_bu` | 10 | Carlos | Carlos |
| 31 | Activa no vencida salvo prórroga | `fn_incidencia_vencida` + vista `v_incidencias_vencidas` (ver decisión 4) | 12 | Carlos | Carlos |
| 32 | Solo se confirman reportes de visitante/guía | `trg_re32_confirma_bi` | 10 | Carlos | Carlos |
| 33 | Canjeado ↔ fecha de canje; canje único | CHECK `exp_credencial_r_33` + `trg_re34_credencial_bu` + `sp_canjear_credencial` (FOR UPDATE) | 08, 09, 11 | Isaac | Isaac |
| 34 | Canje en la fecha y el horario operativo | `trg_re34_credencial_bu` | 09 | Isaac | Isaac |
| 35 | Credencial de hito solo si no es de libre acceso | `trg_re35_reserva_hito_bi`, `trg_re27_hito_bu` | 09 | Isaac | Isaac |
| 36 | Parada en vía con cierre total no es transbordo | `trg_re36_parada_bi/bu`, `trg_re36_via_au` | 09 | Isaac | Isaac |
| 37 | Orden 1..n sin saltos ni repeticiones | UNIQUE `ak_incluye_orden` + `trg_re37_*` (3) + `sp_reordenar_hito` | 04, 10, 12 | Carlos | Carlos |
| 38 | Solo el origen no tiene tiempo desde el anterior | CHECK `exp_incluye_r_38` | 04 | Carlos | Carlos |
| 39 | Completado ↔ fecha de fin | CHECK `exp_recorrido_r_39` | 04 | Carlos | Carlos |
| 40 | Completado exige paso por todos los hitos | `trg_re40_recorrido_bi/bu` | 09 | Isaac | Isaac |
| 41 | Evaluar ruta exige recorrido completado previo | `trg_re41_evalua_ruta_bi` | 09 | Isaac | Isaac |
| 42 | Evaluar hito exige paso previo | `trg_re42_evalua_hito_bi` | 09 | Isaac | Isaac |
| 43 | recorrido_verificado siempre verdadero | CHECK `dom_evaluacion_recorrido_verificado` | 08 | Carlos | Isaac |
| 44 | Hitos de la experiencia ∈ su ruta | `trg_re44_comprende_bi` | 10 | Carlos | Carlos |
| 45 | Guía de la experiencia acompaña su ruta | `trg_re45_experiencia_bi/bu` | 10 | Carlos | Carlos |
| 46 | Parada que sirve a una ruta colinda con un hito de ella | `trg_re46_sirve_bi`, `trg_re46_colinda_bd` | 09 | Isaac | Isaac |
| 47 | Razón social y denominación únicas | UNIQUE `ak_re47_*` | 02 | Isaac | Carlos |

**Restricciones del modelo relacional (viñetas del PDF):** todo estado ≥ 1 municipio y todo municipio ≥ 1 parroquia (`trg_municipio_bd_minimo`, `trg_parroquia_bd_minimo`, `sp_registrar_territorio`, Isaac); todo hito ≥ 1 categoría (`trg_pertenece_bd_minimo`, `sp_registrar_hito`, Isaac); toda vía ≥ 1 tramo y ≥ 1 modo permitido, por compone y permite (1,N) del ERE (`trg_tramo_bd_minimo`, `trg_permite_bd_minimo`, `sp_registrar_via`, Isaac; agregado el 05/12/2026, no estaba en las viñetas del PDF); ruta fija sin creador / dinámica con creador y sin cambio de tipo (CHECK `exp_ruta_tipo_creador`, `trg_ruta_bu_tipo`, Carlos); toda ruta ≥ 2 hitos (`trg_re37_incluye_bd`, `trg_re40_recorrido_bi`, Carlos); preferencias solo en rutas dinámicas (`trg_prefiere_bi`, Carlos); todo guía ≥ 1 idioma (`trg_domina_bd_minimo`, `sp_registrar_guia`, Carlos); un único emisor (`trg_emisor_*`, Carlos) y un único validador (`trg_valida_*`, Isaac); contraseñas como hash SHA2-256 y login por actor con `fn_autenticar_actor` (Carlos).


## Nombres de las restricciones CHECK

Siguen la nomenclatura de la lámina de la profesora, en minúscula como el resto de los nombres (`pk_`, `ak_`, `fk_`):

- `dom_<tabla>_<columna>`: restricción de dominio sobre una sola columna. Ejemplo: `dom_hito_estado_operativo` (RE-1).
- `exp_<tabla>_r_<NN>`: restricción explícita que compara varias columnas de la fila; `NN` es el número de la RE. Ejemplo: `exp_recorrido_r_39`.
- `exp_ruta_tipo_creador` no lleva número porque viene de la especialización de RUTA (viñetas del modelo relacional), no de una RE numerada.

## Decisiones tomadas al implementar (documentarlas como acuerdos)

1. **Mínimos de participación** (hito con categoría, guía con idioma, experiencia con hito/servicio, incidencia con lugar y emisor): un trigger no puede exigirlos al insertar la fila padre, así que la creación va por **procedimientos transaccionales** y los triggers impiden **borrar** el último elemento.
2. **Error 3823 de MySQL:** no se permite CHECK sobre columnas de una FK con `ON UPDATE/DELETE`. Por eso la FK `ruta → visitante (creador)` no tiene acciones referenciales, y los XOR van en tablas separadas con triggers (que es justo lo que dice la traducción).
3. **Las acciones en cascada no disparan triggers en MySQL**: borrar un hito, una incidencia o una credencial elimina sus filas hijas sin chocar con las reglas de mínimos.
4. **RE-31 (vencimiento):** el paso del tiempo no dispara triggers, y el ERE no tiene estado "vencido" para incidencias. Se resolvió con la función `fn_incidencia_vencida` y la vista `v_incidencias_vencidas` para el reporte de seguimiento. *Consultar con la profesora si prefiere un estado adicional.*
5. **Cierre (RE-30):** solo se cierra una incidencia activa (confirmada o emitida por institución).
6. **Credenciales:** el evento diario `ev_vencer_credenciales` pasa a "vencido" las emitidas cuya fecha ya pasó. Validar (`fn_validar_credencial`) no consume el pase; canjear (`sp_canjear_credencial`) sí.
7. **Supuestos de dominio:** `nivel_dificultad ∈ {baja, media, alta}` (el enunciado no da valores); `tipologia` del servicio es texto libre; duración y tiempos en minutos.
8. `recorrido_verificado` se agregó a `evaluacion`: la sección de decisiones del PDF dice que se almacena, aunque la relación Evaluacion no lo listaba.

## Qué cambió respecto a los scripts anteriores

- Se corrigieron los encabezados que rompían la ejecución (`--02…`, `00_database.sql`) y los NOT NULL de `segundo_apellido` que tumbaban los inserts.
- Se agregó el módulo de territorio, que faltaba, y las tablas que no estaban: permite, colinda, sirve, comprende, incorpora, complementa, paso (del visitante), emite_*, confirma, cierra, reserva_*, valida_*.
- `credencial` usa `codigo_verificacion` como PK (sin `id_reserva` inventado) y reserva un hito o un servicio; `experiencia` usa (titulo, fecha_activacion); `parada.modalidad` es metro/autobús/embarcadero/teleférico; la secuencia de la ruta es `incluye` y `paso` es el registro del visitante.
- Se eliminaron tablas sin respaldo en la traducción (`ruta_tramo`, `ruta_servicio`, `promocion_ruta`, `ruta_fija`/`ruta_dinamica` separadas, `parada_accesibilidad`, `servicio_accesibilidad`).

## Fuera de estos scripts

- Aplicación web (carpeta `rutas/`): CRUD con paginado, orden por columnas y búsqueda avanzada; reportes y consultas integrados en la web. Autoría en `AUTORIA.md` (raíz del repositorio).
- Pendiente: ERE corregido con estas decisiones y la lista de requisitos acordada con la profesora.
