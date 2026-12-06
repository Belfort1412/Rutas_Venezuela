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
        'historia'  => 'Consulta 4 del enunciado',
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
];
