<?php
/*
 * Reportes desarrollados por ISAAC RODRIGUEZ
 * Módulos: territorio, vías y transporte, evaluaciones y credenciales.
 * Mecanismo: reporte nativo de la aplicación web (PHP + SQL sobre MariaDB),
 * con impresión a PDF desde el navegador y exportación a CSV.
 */
return [

    'cobertura_territorial' => [
        'titulo'    => 'Cobertura territorial',
        'historia'  => 'HU-50',
        'dirigido'  => 'Institución',
        'proposito' => 'Conocer dónde están los hitos y qué cobertura tienen las rutas en cada municipio.',
        'filtros'   => [
            'estado' => ['etiqueta' => 'Estado', 'tipo' => 'select', 'todos' => 'Todos los estados',
                         'opciones' => "SELECT nombre_estado, nombre_estado FROM estado ORDER BY 1"],
            'tipo'   => ['etiqueta' => 'Tipo de ruta', 'tipo' => 'select', 'todos' => 'Fijas y dinámicas',
                         'opciones' => "SELECT DISTINCT tipo, tipo FROM ruta ORDER BY 1"],
        ],
        'secciones' => function ($f, $con) {
            $params = [$f['tipo'] ?? '', $f['tipo'] ?? '', $f['tipo'] ?? '', $f['tipo'] ?? ''];
            $whereEstado = '';
            if (!empty($f['estado'])) { $whereEstado = 'WHERE m.nombre_estado = ?'; $params[] = $f['estado']; }

            $filas = $con->consultar("
                SELECT m.nombre_estado AS estado, m.nombre_municipio AS municipio,
                       (SELECT COUNT(*) FROM parroquia p
                         WHERE p.nombre_estado = m.nombre_estado AND p.nombre_municipio = m.nombre_municipio) AS parroquias,
                       (SELECT COUNT(*) FROM hito h
                         WHERE h.nombre_estado = m.nombre_estado AND h.nombre_municipio = m.nombre_municipio) AS hitos,
                       (SELECT COUNT(*) FROM hito h
                         WHERE h.nombre_estado = m.nombre_estado AND h.nombre_municipio = m.nombre_municipio
                           AND h.estado_operativo = 'disponible') AS hitos_disponibles,
                       (SELECT COUNT(DISTINCT i.nombre_hito, i.parroquia_hito) FROM incluye i
                          JOIN ruta r ON r.estado_origen = i.estado_ruta AND r.municipio_origen = i.municipio_ruta
                                     AND r.nombre_ruta = i.nombre_ruta
                         WHERE i.estado_hito = m.nombre_estado AND i.municipio_hito = m.nombre_municipio
                           AND (? IS NULL OR r.tipo = ?)) AS hitos_en_rutas,
                       (SELECT COUNT(*) FROM ruta r
                         WHERE r.estado_origen = m.nombre_estado AND r.municipio_origen = m.nombre_municipio
                           AND (? IS NULL OR r.tipo = ?)) AS rutas_originadas
                  FROM municipio m
                  $whereEstado
                 ORDER BY m.nombre_estado, m.nombre_municipio", $params);

            foreach ($filas as &$x) {
                $x['cobertura_pct'] = $x['hitos'] ? round(100 * $x['hitos_en_rutas'] / $x['hitos'], 1) : 0;
            }
            unset($x);

            // Resumen por estado para el gráfico
            $porEstado = [];
            foreach ($filas as $x) {
                $porEstado[$x['estado']]['estado'] = $x['estado'];
                $porEstado[$x['estado']]['hitos'] = ($porEstado[$x['estado']]['hitos'] ?? 0) + $x['hitos'];
                $porEstado[$x['estado']]['rutas'] = ($porEstado[$x['estado']]['rutas'] ?? 0) + $x['rutas_originadas'];
            }

            return [
                ['titulo' => 'Hitos por estado', 'filas' => array_values($porEstado), 'grafico' => ['estado', 'hitos']],
                ['titulo' => 'Detalle por municipio', 'filas' => $filas,
                 'nota' => 'Cobertura = porcentaje de hitos del municipio que forman parte de al menos una ruta.'],
            ];
        },
    ],

    'valoracion_rutas' => [
        'titulo'    => 'Valoración y seguridad de rutas',
        'historia'  => 'Consulta 4 del enunciado (resumen por ruta)',
        'dirigido'  => 'Visitante e institución',
        'proposito' => 'Comparar la calificación y la seguridad percibida de las rutas según las evaluaciones.',
        'filtros'   => [
            'estado' => ['etiqueta' => 'Estado de origen', 'tipo' => 'select', 'todos' => 'Todos los estados',
                         'opciones' => "SELECT nombre_estado, nombre_estado FROM estado ORDER BY 1"],
            'minimo' => ['etiqueta' => 'Mínimo de reseñas', 'tipo' => 'number'],
        ],
        'secciones' => function ($f, $con) {
            $filas = $con->consultar("
                SELECT estado_origen, municipio_origen, nombre_ruta, tipo, total_resenas,
                       calificacion_promedio, seguridad_promedio
                  FROM v_valoracion_rutas
                 WHERE (? IS NULL OR estado_origen = ?) AND total_resenas >= ?
                 ORDER BY calificacion_promedio DESC, total_resenas DESC",
                [$f['estado'] ?? '', $f['estado'] ?? '', (int)($f['minimo'] ?? 0)]);
            return [['titulo' => 'Rutas ordenadas por calificación', 'filas' => $filas,
                     'grafico' => ['nombre_ruta', 'calificacion_promedio']]];
        },
    ],

    'comentarios_ruta' => [
        'titulo'    => 'Comentarios de una ruta',
        'historia'  => 'Consulta 4 del enunciado (Q04)',
        'dirigido'  => 'Visitante e institución',
        'proposito' => 'Leer las valoraciones, la seguridad percibida y los comentarios que dejaron los visitantes sobre una ruta.',
        'requeridos' => ['ruta'],
        'filtros'   => [
            'ruta' => ['etiqueta' => 'Ruta', 'tipo' => 'select', 'todos' => 'Elige una ruta',
                       'opciones' => "SELECT CONCAT_WS('|', estado_origen, municipio_origen, nombre_ruta),
                                             CONCAT(nombre_ruta, ' (', estado_origen, ')') FROM ruta ORDER BY 2"],
        ],
        'secciones' => function ($f, $con) {
            $filas = $con->consultar("CALL sp_comentarios_ruta(?, ?, ?)", explode('|', $f['ruta']));
            $n = count($filas);
            $resumen = $n ? [['comentarios' => $n,
                              'calificacion_promedio' => round(array_sum(array_column($filas, 'calificacion')) / $n, 2),
                              'seguridad_promedio' => round(array_sum(array_column($filas, 'seguridad_percibida')) / $n, 2)]] : [];
            return [['titulo' => 'Resumen', 'filas' => $resumen],
                    ['titulo' => 'Comentarios', 'filas' => $filas,
                     'nota' => 'Solo opinan visitantes que completaron la ruta (recorrido verificado). Del visitante se muestra el nombre y la inicial del apellido.']];
        },
    ],

    'hitos_cercanos' => [
        'titulo'    => 'Hitos y recursos 3D cercanos',
        'historia'  => 'Consulta 5 del enunciado (Q05)',
        'dirigido'  => 'Visitante (visor de realidad aumentada)',
        'proposito' => 'Saber qué hitos y modelos 3D cargar en la cámara desde una posición. Ejemplo: Plaza Bolívar de Caracas, latitud 10.506098, longitud -66.914602, elevación 920, radio 500.',
        'requeridos' => ['lat', 'lon', 'radio'],
        'filtros'   => [
            'lat'   => ['etiqueta' => 'Latitud', 'tipo' => 'decimal'],
            'lon'   => ['etiqueta' => 'Longitud', 'tipo' => 'decimal'],
            'elev'  => ['etiqueta' => 'Elevación (m)', 'tipo' => 'decimal'],
            'radio' => ['etiqueta' => 'Radio (m)', 'tipo' => 'decimal'],
        ],
        'secciones' => function ($f, $con) {
            $filas = $con->consultar("CALL sp_hitos_cercanos(?, ?, ?, ?)",
                                     [$f['lat'], $f['lon'], $f['elev'] !== '' ? $f['elev'] : 0, $f['radio']]);
            return [['titulo' => 'Hitos dentro del radio', 'filas' => $filas,
                     'nota' => 'Distancia en metros calculada con fn_distancia_m (haversine más la diferencia de elevación). Un hito sin recurso 3D aparece con el código vacío.']];
        },
    ],

    'credenciales' => [
        'titulo'    => 'Credenciales y canjes',
        'historia'  => 'HU-52 (parte credenciales)',
        'dirigido'  => 'Comercio o guía autorizado',
        'proposito' => 'Revisar los pases emitidos para los servicios y hitos: cuántos se canjearon, vencieron o cancelaron y cuánto suman.',
        'filtros'   => [
            'comercio' => ['etiqueta' => 'Comercio', 'tipo' => 'select', 'todos' => 'Todos los comercios',
                           'opciones' => "SELECT rif, razon_social FROM comercio ORDER BY 2"],
            'estado'   => ['etiqueta' => 'Estado del pase', 'tipo' => 'select', 'todos' => 'Todos',
                           'opciones' => ['emitido' => 'emitido', 'canjeado' => 'canjeado', 'vencido' => 'vencido', 'cancelado' => 'cancelado']],
            'desde'    => ['etiqueta' => 'Visitas desde', 'tipo' => 'date'],
            'hasta'    => ['etiqueta' => 'Visitas hasta', 'tipo' => 'date'],
        ],
        'secciones' => function ($f, $con) {
            $c = $f['comercio'] ?? ''; $st = $f['estado'] ?? '';
            $d = $f['desde'] ?? ''; $h = $f['hasta'] ?? '';
            $comun = "(? IS NULL OR cr.estado = ?) AND (? IS NULL OR DATE(cr.fecha_hora_visita) >= ?)
                      AND (? IS NULL OR DATE(cr.fecha_hora_visita) <= ?)";
            $pc = [$st, $st, $d, $d, $h, $h];

            $servicios = $con->consultar("
                SELECT rs.nombre_servicio AS servicio, co.razon_social AS comercio,
                       COUNT(*) AS credenciales,
                       SUM(cr.estado = 'emitido') AS emitidas, SUM(cr.estado = 'canjeado') AS canjeadas,
                       SUM(cr.estado = 'vencido') AS vencidas, SUM(cr.estado = 'cancelado') AS canceladas,
                       SUM(cr.cantidad_beneficiarios) AS beneficiarios, SUM(cr.monto) AS monto_total
                  FROM credencial cr
                  JOIN reserva_servicio rs ON rs.codigo_verificacion = cr.codigo_verificacion
                  JOIN comercio co ON co.rif = rs.rif_comercio
                 WHERE (? IS NULL OR rs.rif_comercio = ?) AND $comun
                 GROUP BY rs.rif_comercio, rs.nombre_servicio, co.razon_social
                 ORDER BY credenciales DESC", array_merge([$c, $c], $pc));

            // Los pases de hitos no dependen de un comercio: se muestran si no se filtró por comercio
            $hitos = $c !== '' ? [] : $con->consultar("
                SELECT rh.nombre_hito AS hito, rh.estado_hito AS estado,
                       COUNT(*) AS credenciales,
                       SUM(cr.estado = 'canjeado') AS canjeadas, SUM(cr.estado = 'vencido') AS vencidas,
                       SUM(cr.cantidad_beneficiarios) AS beneficiarios, SUM(cr.monto) AS monto_total
                  FROM credencial cr
                  JOIN reserva_hito rh ON rh.codigo_verificacion = cr.codigo_verificacion
                 WHERE $comun
                 GROUP BY rh.estado_hito, rh.municipio_hito, rh.parroquia_hito, rh.nombre_hito
                 ORDER BY credenciales DESC", $pc);

            $r = [['titulo' => 'Credenciales por servicio', 'filas' => $servicios, 'grafico' => ['servicio', 'credenciales']]];
            if ($c === '') $r[] = ['titulo' => 'Credenciales por hito', 'filas' => $hitos, 'grafico' => ['hito', 'credenciales']];
            return $r;
        },
    ],

    'recomendador' => [
        'titulo'    => 'Recomendador de rutas',
        'historia'  => 'VA01',
        'dirigido'  => 'Visitante',
        'proposito' => 'Sugerir rutas fijas según el tiempo disponible, el modo de movilidad, los intereses y la hora de inicio.',
        'filtros'   => [
            'estado'    => ['etiqueta' => 'Estado', 'tipo' => 'select', 'todos' => 'Todos los estados',
                            'opciones' => "SELECT nombre_estado, nombre_estado FROM estado ORDER BY 1"],
            'categoria' => ['etiqueta' => 'Interés', 'tipo' => 'select', 'todos' => 'Cualquier categoría',
                            'opciones' => "SELECT nombre_categoria, nombre_categoria FROM categoria ORDER BY 1"],
            'modo'      => ['etiqueta' => 'Me muevo en', 'tipo' => 'select', 'todos' => 'Cualquier modo',
                            'opciones' => "SELECT nombre_modo, nombre_modo FROM modo ORDER BY 1"],
            'minutos'   => ['etiqueta' => 'Tiempo disponible', 'tipo' => 'select', 'todos' => 'Sin límite',
                            'opciones' => ['60' => '1 hora', '90' => '1 hora y media', '120' => '2 horas',
                                           '180' => '3 horas', '240' => '4 horas', '300' => '5 horas', '480' => '8 horas']],
            'hora'      => ['etiqueta' => 'Hora de inicio', 'tipo' => 'time'],
        ],
        'secciones' => function ($f, $con) {
            $hora = preg_match('/^\d{2}:\d{2}$/', $f['hora'] ?? '') ? $f['hora'] : '';
            $min  = ctype_digit($f['minutos'] ?? '') ? $f['minutos'] : '';
            $filas = $con->consultar("CALL sp_recomendar_rutas(?, ?, ?, ?, ?)",
                [$f['estado'] ?? '', $f['categoria'] ?? '', $f['modo'] ?? '', $min, $hora]);
            return [['titulo' => 'Rutas recomendadas', 'filas' => $filas,
                     'nota' => 'Orden: primero las que mejor encajan con la hora de inicio, luego las mejor calificadas. '
                             . '"Hitos no disponibles" avisa si algún hito de la ruta está cerrado o en restauración.']];
        },
    ],

    'ficha_hito' => [
        'titulo'    => 'Ficha de un hito y sus rutas',
        'historia'  => 'Consulta 1 del enunciado (Q01)',
        'dirigido'  => 'Visitante e institución',
        'proposito' => 'Ver los datos de un hito, sus categorías y horario, y todas las rutas fijas o dinámicas donde aparece.',
        'requeridos' => ['hito'],
        'filtros'   => [
            'hito' => ['etiqueta' => 'Hito', 'tipo' => 'select', 'todos' => 'Elige un hito',
                       'opciones' => "SELECT CONCAT_WS('|', nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito),
                                             CONCAT(nombre_hito, ' (', nombre_estado, ')') FROM hito ORDER BY 2"],
        ],
        'secciones' => function ($f, $con) {
            $k = explode('|', $f['hito'] ?? '');
            if (count($k) !== 4) return [['titulo' => 'Ficha', 'filas' => [], 'nota' => 'Elige un hito y genera el reporte.']];
            $filas = $con->consultar("CALL sp_ficha_hito(?, ?, ?, ?)", $k);
            $ficha = $filas ? [array_slice($filas[0], 0, 11)] : [];
            $rutas = array_values(array_filter(array_map(fn($x) => array_slice($x, 11), $filas), fn($x) => $x['ruta'] !== null));
            return [['titulo' => 'Ficha', 'filas' => $ficha],
                    ['titulo' => 'Rutas donde aparece', 'filas' => $rutas,
                     'nota' => 'Minutos desde inicio = tiempo estimado desde el primer hito de la ruta hasta este.']];
        },
    ],

    'rutas_categoria' => [
        'titulo'    => 'Rutas por categoría y territorio',
        'historia'  => 'Consulta 2 del enunciado (Q02)',
        'dirigido'  => 'Visitante e institución',
        'proposito' => 'Encontrar las rutas de una categoría que salen de un estado o municipio o pasan por él.',
        'filtros'   => [
            'categoria'  => ['etiqueta' => 'Categoría', 'tipo' => 'select', 'todos' => 'Todas las categorías',
                             'opciones' => "SELECT nombre_categoria, nombre_categoria FROM categoria ORDER BY 1"],
            'territorio' => ['etiqueta' => 'Estado o municipio', 'tipo' => 'select', 'todos' => 'Todo el país',
                             'opciones' => "SELECT nombre_estado, nombre_estado, nombre_estado AS orden FROM estado
                                            UNION ALL
                                            SELECT CONCAT(nombre_estado, '|', nombre_municipio),
                                                   CONCAT('· ', nombre_municipio, ' (', nombre_estado, ')'),
                                                   CONCAT(nombre_estado, '|', nombre_municipio) FROM municipio
                                            ORDER BY 3"],
        ],
        'secciones' => function ($f, $con) {
            $t = explode('|', $f['territorio'] ?? '');
            $filas = $con->consultar("CALL sp_rutas_por_categoria(?, ?, ?)",
                [$f['categoria'] ?? '', $t[0], $t[1] ?? '']);
            $porCategoria = [];
            foreach ($filas as $x) {
                $porCategoria[$x['categoria']] = ['categoria' => $x['categoria'],
                                                  'rutas' => ($porCategoria[$x['categoria']]['rutas'] ?? 0) + 1];
            }
            return [['titulo' => 'Rutas por categoría', 'filas' => array_values($porCategoria), 'grafico' => ['categoria', 'rutas']],
                    ['titulo' => 'Detalle', 'filas' => $filas,
                     'nota' => 'Una ruta con varias categorías aparece una vez por cada una.']];
        },
    ],

    'paradas_ruta' => [
        'titulo'    => 'Paradas, vías e incidencias de una ruta',
        'historia'  => 'Consulta 6 del enunciado (Q06)',
        'dirigido'  => 'Visitante y guía',
        'proposito' => 'Saber qué paradas sirven a la ruta, si sus vías están operativas y qué incidencias la afectan antes de salir.',
        'requeridos' => ['ruta'],
        'filtros'   => [
            'ruta' => ['etiqueta' => 'Ruta', 'tipo' => 'select', 'todos' => 'Elige una ruta',
                       'opciones' => "SELECT CONCAT_WS('|', estado_origen, municipio_origen, nombre_ruta),
                                             CONCAT(nombre_ruta, ' (', estado_origen, ')') FROM ruta ORDER BY 2"],
        ],
        'secciones' => function ($f, $con) {
            $k = explode('|', $f['ruta'] ?? '');
            if (count($k) !== 3) return [['titulo' => 'Paradas', 'filas' => [], 'nota' => 'Elige una ruta y genera el reporte.']];
            return [['titulo' => 'Paradas de la ruta', 'filas' => $con->consultar("CALL sp_paradas_ruta(?, ?, ?)", $k),
                     'nota' => 'Transbordo disponible = 1 solo si la parada es de transbordo, está activa y su vía no tiene cierre total.'],
                    ['titulo' => 'Incidencias no resueltas en la ruta', 'filas' => $con->consultar("CALL sp_incidencias_ruta(?, ?, ?)", $k),
                     'nota' => 'activo = verificada por la autoridad; preliminar = reportada, aún sin verificar.']];
        },
    ],

    'servicios_ruta' => [
        'titulo'    => 'Servicios a lo largo de una ruta',
        'historia'  => 'Consulta 3 del enunciado (Q03)',
        'dirigido'  => 'Visitante',
        'proposito' => 'Ver qué servicios hay junto a los hitos de la ruta y cuánto falta para llegar a cada uno desde donde estoy.',
        'requeridos' => ['ruta'],
        'filtros'   => [
            'ruta'      => ['etiqueta' => 'Ruta', 'tipo' => 'select', 'todos' => 'Elige una ruta',
                            'opciones' => "SELECT CONCAT_WS('|', estado_origen, municipio_origen, nombre_ruta),
                                                  CONCAT(nombre_ruta, ' (', estado_origen, ')') FROM ruta ORDER BY 2"],
            'tipologia' => ['etiqueta' => 'Tipo de servicio', 'tipo' => 'select', 'todos' => 'Todos',
                            'opciones' => "SELECT DISTINCT tipologia, tipologia FROM servicio ORDER BY 1"],
            'desde'     => ['etiqueta' => 'Estoy en', 'tipo' => 'select', 'todos' => 'El inicio de la ruta',
                            'opciones' => ['2' => 'Hito 2', '3' => 'Hito 3', '4' => 'Hito 4', '5' => 'Hito 5',
                                           '6' => 'Hito 6', '7' => 'Hito 7', '8' => 'Hito 8']],
        ],
        'secciones' => function ($f, $con) {
            $k = explode('|', $f['ruta'] ?? '');
            if (count($k) !== 3) return [['titulo' => 'Servicios', 'filas' => [], 'nota' => 'Elige una ruta y genera el reporte.']];
            $desde = ctype_digit($f['desde'] ?? '') ? $f['desde'] : '';
            $filas = $con->consultar("CALL sp_servicios_ruta(?, ?, ?, ?, ?)", array_merge($k, [$f['tipologia'] ?? '', $desde]));
            return [['titulo' => 'Servicios por hito', 'filas' => $filas,
                     'nota' => 'Minutos para llegar = tiempo estimado por la ruta desde la posición elegida hasta el hito del servicio.']];
        },
    ],
];
