# RutasVenezuela: autoría de la segunda entrega

Sistemas de Bases de Datos, UCAB. Grupo 3: **Isaac Rodriguez** y **Carlos Belfort**.
Estado: rama `main` al 08/12/2026.

Este documento responde a lo que pide el enunciado: la autoría de cada integrante sobre los scripts, tablas y sentencias;
qué constraints, triggers, procedimientos y funciones hizo cada uno; y qué reportes desarrolló cada uno y con qué tecnología.

## Herramientas comunes (las mismas para los dos)

| Parte | Tecnología |
|---|---|
| Gestor de base de datos | MariaDB 10.4 (XAMPP), compatible con MySQL 8 |
| Integridad | CHECK, PRIMARY/FOREIGN KEY, UNIQUE, triggers, procedimientos y funciones almacenadas del gestor |
| Seguridad lógica | Roles, cuentas, privilegios de sistema y privilegios sobre objetos (por tabla y por columna) de MariaDB |
| Aplicación web | PHP 8 con patrón MVC sin framework, MySQLi con consultas preparadas, w3.css y jQuery |
| Reportes | Integrados de forma nativa en la aplicación web (motor `rutas/modelo/Reportes.php`): filtros, tablas, gráfico de barras, imprimir y exportar CSV |
| Control de versiones | GitHub, cada integrante sube su parte desde su cuenta |

## Cómo se ve la autoría en el repositorio

1. **Carpetas:** `scripts/isaac/` son de Isaac y `scripts/carlos/` son de Carlos. `scripts/00_comun_database.sql`, `scripts/ejecutar_todo.sql` y `scripts/pruebas/` son comunes.
2. **Comentarios:** cada archivo empieza con `Autor:` y cada objeto (tabla, trigger, procedimiento, rol) lleva `[Autor: …]`.
3. **Reportes y consultas de la web:** cada integrante tiene su archivo (`rutas/modelo/reportes/<nombre>.php`, `rutas/modelo/consultas/<nombre>.php`) y la web muestra el autor en cada reporte.
4. **Historial de GitHub:** cada integrante subió sus archivos desde su propia cuenta (Isaac: `Isaac150305`; Carlos: `Belfort1412`).
5. **Restricción por restricción:** `scripts/LEEME_trazabilidad.md` dice qué mecanismo implementa cada RE-1…RE-47, en qué archivo y quién lo hizo.

## Isaac Rodriguez: territorio, hitos y realidad aumentada; vías y transporte; evaluaciones y credenciales

**Tablas (25):**
- `01`: estado, municipio, parroquia, hito, categoria, pertenece, horario, actividad, recurso_3d, anclaje; índice `idx_hito_coordenadas`.
- `03`: modo, via, tramo, permite, parada, colinda.
- `05`: sirve.
- `08`: evaluacion, evalua_ruta, evalua_hito, credencial, reserva_hito, reserva_servicio, valida_comercio, valida_guia; índice `idx_credencial_estado_visita`.

**Triggers (25), archivo `09_triggers_isaac.sql`:**
`trg_municipio_bd_minimo`, `trg_parroquia_bd_minimo`, `trg_tramo_bd_minimo`, `trg_permite_bd_minimo`, `trg_pertenece_bd_minimo`,
`trg_re40_recorrido_bi`, `trg_re40_recorrido_bu`, `trg_re36_parada_bi`, `trg_re36_parada_bu`, `trg_re36_via_au`,
`trg_re46_sirve_bi`, `trg_re46_colinda_bd`, `trg_re28_comprende_bd`, `trg_re28_incorpora_bd`,
`trg_re41_evalua_ruta_bi`, `trg_re42_evalua_hito_bi`, `trg_re25_evalua_ruta_bd`, `trg_re25_evalua_hito_bd`,
`trg_re34_credencial_bu`, `trg_re35_reserva_hito_bi`, `trg_re26_reserva_servicio_bi`, `trg_re26_reserva_hito_bd`, `trg_re26_reserva_servicio_bd`,
`trg_valida_comercio_bi`, `trg_valida_guia_bi`.

**Procedimientos (17), funciones (3), vistas (2) y evento (1), archivo `11_procedimientos_isaac.sql`:**
- Funciones: `fn_distancia_m` (distancia 3D), `fn_tiempo_hasta_hito`, `fn_validar_credencial` (consulta 7, valida sin consumir el pase).
- Registro: `sp_registrar_territorio`, `sp_registrar_via`, `sp_registrar_hito`.
- Evaluaciones y credenciales: `sp_evaluar_ruta`, `sp_evaluar_hito`, `sp_emitir_credencial_hito`, `sp_emitir_credencial_servicio`, `sp_canjear_credencial`, `sp_vencer_credenciales` y el evento diario `ev_vencer_credenciales`.
- Consultas del enunciado: `sp_ficha_hito` (1), `sp_rutas_por_categoria` (2), `sp_servicios_ruta` (3), `sp_comentarios_ruta` (4), `sp_hitos_cercanos` (5), `sp_paradas_ruta` y `sp_incidencias_ruta` (6).
- Valor agregado: `sp_recomendar_rutas` (recomendador de recorridos, VA01).
- Vistas: `v_paradas_ruta`, `v_valoracion_rutas`.

**Datos de prueba:** `13_datos_isaac.sql` (territorio, hitos, realidad aumentada, modos, vías y paradas) y `15_datos_isaac_complemento.sql` (sirve, evaluaciones y credenciales).

**Seguridad, archivo `17_seguridad_isaac.sql`:** roles `rol_dba` (privilegios de sistema), `rol_institucion` y `rol_guia`; cuentas `rv_dba`, `rv_app_institucion` y `rv_app_guia`; privilegios del módulo de evaluaciones y credenciales para `rol_visitante` y `rol_comercio`.

**Reportes y consultas en la web (`rutas/modelo/reportes/isaac.php`), tecnología: reportes nativos en PHP sobre vistas y procedimientos:**

| Reporte | Historia | Dirigido a |
|---|---|---|
| Cobertura territorial | HU-50 | Institución |
| Valoración y seguridad de rutas | Consulta 4 | Visitante e institución |
| Comentarios de una ruta | Consulta 4 | Visitante e institución |
| Hitos y recursos 3D cercanos | Consulta 5 | Visitante (realidad aumentada) |
| Credenciales y canjes | HU-52 (credenciales) | Comercio o guía |
| Recomendador de rutas | VA01 | Visitante |
| Ficha de un hito y sus rutas | Consulta 1 | Visitante e institución |
| Rutas por categoría y territorio | Consulta 2 | Visitante e institución |
| Paradas, vías e incidencias de una ruta | Consulta 6 | Visitante y guía |
| Servicios de una ruta y tiempo de llegada | Consulta 3 | Visitante |

**Aplicación web:** vistas (`rutas/vista/`), estilos, scripts e imágenes (`rutas/css/`, `rutas/js/`, `rutas/img/`).

## Carlos Belfort: actores; rutas y recorridos; servicios y experiencias; incidencias

**Tablas (31):**
- `02`: idioma, especialidad, accesibilidad, visitante, guia, comercio, institucion, domina, ejerce, requiere.
- `04`: ruta, clasifica, incluye, prefiere, acompana, recorrido, paso.
- `06`: servicio, experiencia, comprende, incorpora, complementa.
- `07`: incidencia, afecta_hito, afecta_tramo, emite_visitante, emite_guia, emite_institucion, confirma, cierra, prorroga.

**Triggers (29), archivo `10_triggers_carlos.sql`:**
`trg_re27_horario_bi`, `trg_re27_horario_bd`, `trg_re27_hito_bu`, `trg_re37_incluye_bi`, `trg_re37_incluye_bu`, `trg_re37_incluye_bd`,
`trg_prefiere_bi`, `trg_ruta_bu_tipo`, `trg_domina_bd_minimo`, `trg_re45_experiencia_bi`, `trg_re45_experiencia_bu`, `trg_re44_comprende_bi`,
`trg_re24_afecta_hito_bi`, `trg_re24_afecta_tramo_bi`, `trg_re24_afecta_hito_bd`, `trg_re24_afecta_tramo_bd`,
`trg_emisor_visitante_bi`, `trg_emisor_guia_bi`, `trg_emisor_institucion_bi`, `trg_re29_emisor_institucion_ai`,
`trg_emisor_visitante_bd`, `trg_emisor_guia_bd`, `trg_emisor_institucion_bd`, `trg_re32_confirma_bi`, `trg_re29_confirma_ai`,
`trg_re30_cierra_bi`, `trg_re30_cierra_ai`, `trg_re29_incidencia_bu`, `trg_re12_prorroga_bi`.

**Procedimientos (7), funciones (2) y vistas (2):**
- `12_procedimientos_carlos.sql`: `sp_registrar_guia`, `sp_reordenar_hito`, `sp_crear_experiencia`, `sp_reportar_incidencia`, `sp_confirmar_incidencia`, `sp_cerrar_incidencia`, `sp_prorrogar_incidencia`; función `fn_incidencia_vencida` (RE-31); vistas `v_incidencias_vencidas` y `v_experiencias_vigentes` (consulta 7).
- `19_login_carlos.sql`: función `fn_autenticar_actor` (login por actor, HU-53).

**Datos de prueba:** `14_datos_carlos.sql` (actores, rutas, recorridos, servicios, experiencias e incidencias).

**Seguridad:**
- `16_seguridad_carlos.sql`: roles `rol_consulta` (catálogo público, con privilegios por columna que ocultan contraseñas y cuentas bancarias), `rol_admin_plataforma`, `rol_visitante` y `rol_comercio`; cuentas `rv_admin`, `rv_app_visitante` y `rv_app_comercio`.
- `19_login_carlos.sql`: rol `rol_autenticacion` y cuenta `rv_login`, que solo puede ejecutar `fn_autenticar_actor` y no lee ninguna tabla.

**Reportes y consultas en la web, tecnología: reportes nativos en PHP sobre vistas, funciones y procedimientos:**

| Reporte o consulta | Archivo | Historia | Dirigido a |
|---|---|---|---|
| Seguimiento de incidencias | `rutas/modelo/reportes/carlos.php` | HU-51 | Institución |
| Promociones (experiencias) | `rutas/modelo/reportes/carlos.php` | HU-52 (promociones) | Comercio o guía |
| Uso de rutas y recorridos | `rutas/modelo/reportes/carlos.php` | Módulo rutas y recorridos | Institución y administrador |
| Verificación de credenciales y promociones | `rutas/modelo/consultas/carlos.php` | Consulta 7 | Guía, comercio o visitante |

**Aplicación web:** `rutas/index.php`, configuración (`rutas/config/`), modelo (`rutas/modelo/`: conexión, esquema, CRUD genérico con paginado, orden y búsqueda avanzada, procedimientos, motor de reportes) y controladores (`rutas/controlador/`). Login por actor con cédula, pasaporte, RTN o RIF y contraseña (HU-53): `rutas/controlador/Login.php`, cambios en `rutas/vista/login.php` y `rutas/vista/plantilla_inicio.php`.

## Común

- `scripts/00_comun_database.sql` (crea la base), `scripts/ejecutar_todo.sql` (orden de ejecución) y `scripts/pruebas/18_pruebas.sql` (65 casos: Isaac y Carlos, cada uno los de sus restricciones).
- ERE corregido y diseño general: trabajo de los dos.
