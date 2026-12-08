<?php
/*
 * Consultas del enunciado desarrolladas por ISAAC RODRIGUEZ (consultas 1 a 6).
 * Se movieron desde modelo/reportes/isaac.php para que aparezcan en la
 * pantalla "Consultas"; usan el mismo motor que los reportes.
 * Mecanismo: consulta nativa de la aplicación web (PHP + procedimientos de MariaDB),
 * con impresión a PDF desde el navegador y exportación a CSV.
 */
return [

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

];
