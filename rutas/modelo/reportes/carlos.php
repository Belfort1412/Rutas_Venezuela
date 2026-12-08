<?php
/*
 * Reportes desarrollados por CARLOS BELFORT
 * Módulo: actores, servicios y operaciones.
 * Mecanismo: reporte nativo de la aplicación web (PHP + SQL sobre MariaDB),
 * con impresión a PDF desde el navegador y exportación a CSV.
 */
return [

    'seguimiento_incidencias' => [
        'titulo'    => 'Seguimiento de incidencias',
        'historia'  => 'HU-51',
        'dirigido'  => 'Institución (autoridad competente)',
        'proposito' => 'Identificar reportes que necesitan verificación, atención o revisión de plazo.',
        'filtros'   => [
            'severidad' => ['etiqueta' => 'Severidad', 'tipo' => 'select', 'todos' => 'Todas',
                            'opciones' => ['bajo' => 'bajo', 'medio' => 'medio', 'crítico' => 'crítico']],
            'estado'    => ['etiqueta' => 'Estado', 'tipo' => 'select', 'todos' => 'Todos',
                            'opciones' => ['activo' => 'activo', 'resuelto' => 'resuelto']],
            'verificacion' => ['etiqueta' => 'Verificación', 'tipo' => 'select', 'todos' => 'Todas',
                            'opciones' => ['confirmada' => 'Confirmada', 'pendiente' => 'Pendiente de confirmar']],
            'desde'     => ['etiqueta' => 'Detectada desde', 'tipo' => 'date'],
            'hasta'     => ['etiqueta' => 'Detectada hasta', 'tipo' => 'date'],
        ],
        'secciones' => function ($f, $con) {
            $where = [];
            $p = [];
            if (!empty($f['severidad'])) { $where[] = 'i.severidad = ?'; $p[] = $f['severidad']; }
            if (!empty($f['estado']))    { $where[] = 'i.estado = ?'; $p[] = $f['estado']; }
            if (($f['verificacion'] ?? '') === 'confirmada') $where[] = 'c.numero_reporte IS NOT NULL';
            if (($f['verificacion'] ?? '') === 'pendiente')  $where[] = 'c.numero_reporte IS NULL';
            if (!empty($f['desde'])) { $where[] = 'DATE(i.fecha_hora_deteccion) >= ?'; $p[] = $f['desde']; }
            if (!empty($f['hasta'])) { $where[] = 'DATE(i.fecha_hora_deteccion) <= ?'; $p[] = $f['hasta']; }
            $w = $where ? 'WHERE ' . implode(' AND ', $where) : '';

            $filas = $con->consultar("
                SELECT i.numero_reporte, i.fecha_hora_deteccion, i.severidad, i.estado,
                       IF(c.numero_reporte IS NULL, 'Pendiente', 'Confirmada') AS verificacion,
                       COALESCE(CONCAT('Hito: ', ah.nombre_hito, ' (', ah.estado_hito, ')'),
                                CONCAT('Vía: ', at.nombre_via, ' tramo ', at.numero_tramo, ' (', at.estado_via, ')')) AS lugar,
                       i.fecha_estimada_resolucion,
                       (SELECT MAX(pr.nueva_fecha_estimada) FROM prorroga pr WHERE pr.numero_reporte = i.numero_reporte) AS ultima_prorroga,
                       IF(fn_incidencia_vencida(i.numero_reporte, CURDATE()), 'Sí', 'No') AS plazo_vencido,
                       ci.fecha_cierre
                  FROM incidencia i
                  LEFT JOIN confirma c ON c.numero_reporte = i.numero_reporte
                  LEFT JOIN cierra ci ON ci.numero_reporte = i.numero_reporte
                  LEFT JOIN afecta_hito ah ON ah.numero_reporte = i.numero_reporte
                  LEFT JOIN afecta_tramo at ON at.numero_reporte = i.numero_reporte
                  $w
                 ORDER BY FIELD(i.severidad, 'crítico', 'medio', 'bajo'), i.fecha_hora_deteccion DESC", $p);

            $resumen = [];
            foreach ($filas as $x) {
                $k = $x['severidad'];
                $resumen[$k] ??= ['severidad' => $k, 'total' => 0, 'activas' => 0, 'pendientes_confirmar' => 0, 'plazo_vencido' => 0];
                $resumen[$k]['total']++;
                if ($x['estado'] === 'activo') $resumen[$k]['activas']++;
                if ($x['verificacion'] === 'Pendiente') $resumen[$k]['pendientes_confirmar']++;
                if ($x['plazo_vencido'] === 'Sí') $resumen[$k]['plazo_vencido']++;
            }
            return [
                ['titulo' => 'Resumen por severidad', 'filas' => array_values($resumen), 'grafico' => ['severidad', 'total']],
                ['titulo' => 'Incidencias', 'filas' => $filas,
                 'nota' => 'Plazo vencido se calcula con fn_incidencia_vencida (RE-31): activa, fecha estimada superada y sin prórroga vigente.'],
            ];
        },
    ],

    'promociones' => [
        'titulo'    => 'Promociones (experiencias)',
        'historia'  => 'HU-52 (parte promociones)',
        'dirigido'  => 'Comercio o guía autorizado',
        'proposito' => 'Revisar las experiencias promocionales que gestiona: vigencia, precio final y cupo.',
        'filtros'   => [
            'comercio' => ['etiqueta' => 'Comercio promotor', 'tipo' => 'select', 'todos' => 'Todos los comercios',
                           'opciones' => "SELECT rif, razon_social FROM comercio ORDER BY 2"],
            'vigencia' => ['etiqueta' => 'Promociones', 'tipo' => 'select', 'todos' => 'Todas',
                           'opciones' => ['vigentes' => 'Solo vigentes', 'vencidas' => 'Solo vencidas']],
        ],
        'secciones' => function ($f, $con) {
            $c = $f['comercio'] ?? '';
            $v = $f['vigencia'] ?? '';
            $experiencias = $con->consultar("
                SELECT x.titulo, x.fecha_activacion, x.fecha_vencimiento, co.razon_social AS comercio,
                       x.nombre_ruta AS ruta, x.precio_total, x.descuento_porcentaje,
                       ROUND(x.precio_total * (1 - x.descuento_porcentaje / 100), 2) AS precio_final,
                       x.cupo_maximo,
                       IF(CURDATE() BETWEEN x.fecha_activacion AND x.fecha_vencimiento, 'Vigente', 'No vigente') AS vigencia
                  FROM experiencia x
                  JOIN comercio co ON co.rif = x.rif_promotor
                 WHERE (? IS NULL OR x.rif_promotor = ?)
                   AND (? IS NULL OR (? = 'vigentes') = (CURDATE() BETWEEN x.fecha_activacion AND x.fecha_vencimiento))
                 ORDER BY x.fecha_vencimiento DESC", [$c, $c, $v, $v]);

            $porComercio = [];
            foreach ($experiencias as $x) {
                $porComercio[$x['comercio']] ??= ['comercio' => $x['comercio'], 'experiencias' => 0, 'vigentes' => 0];
                $porComercio[$x['comercio']]['experiencias']++;
                if ($x['vigencia'] === 'Vigente') $porComercio[$x['comercio']]['vigentes']++;
            }
            $porComercio = array_values($porComercio);

            return [
                ['titulo' => 'Experiencias por comercio', 'filas' => $porComercio, 'grafico' => ['comercio', 'experiencias']],
                ['titulo' => 'Experiencias promocionales', 'filas' => $experiencias],
            ];
        },
    ],

    'uso_rutas' => [
        'titulo'    => 'Uso de rutas y recorridos',
        'historia'  => 'Módulo rutas y recorridos',
        'dirigido'  => 'Institución y administrador de la plataforma',
        'proposito' => 'Ver qué rutas recorren los visitantes, cuántos recorridos terminan y cuántos guías las acompañan.',
        'filtros'   => [
            'estado' => ['etiqueta' => 'Estado de origen', 'tipo' => 'select', 'todos' => 'Todos los estados',
                         'opciones' => "SELECT nombre_estado, nombre_estado FROM estado ORDER BY 1"],
            'tipo'   => ['etiqueta' => 'Tipo de ruta', 'tipo' => 'select', 'todos' => 'Fijas y dinámicas',
                         'opciones' => "SELECT DISTINCT tipo, tipo FROM ruta ORDER BY 1"],
            'desde'  => ['etiqueta' => 'Recorridos desde', 'tipo' => 'date'],
            'hasta'  => ['etiqueta' => 'Recorridos hasta', 'tipo' => 'date'],
        ],
        'secciones' => function ($f, $con) {
            $e = $f['estado'] ?? ''; $t = $f['tipo'] ?? '';
            $d = $f['desde'] ?? ''; $h = $f['hasta'] ?? '';
            $filas = $con->consultar("
                SELECT r.nombre_ruta, r.estado_origen, r.tipo, r.nivel_dificultad,
                       COUNT(rc.fecha_hora_inicio) AS recorridos,
                       COALESCE(SUM(rc.completado), 0) AS completados,
                       ROUND(100 * COALESCE(SUM(rc.completado), 0) / NULLIF(COUNT(rc.fecha_hora_inicio), 0), 1) AS completado_pct,
                       COUNT(DISTINCT rc.tipo_documento, rc.numero_documento) AS visitantes,
                       (SELECT COUNT(*) FROM acompana a WHERE a.estado_ruta = r.estado_origen
                           AND a.municipio_ruta = r.municipio_origen AND a.nombre_ruta = r.nombre_ruta) AS guias
                  FROM ruta r
                  LEFT JOIN recorrido rc ON rc.estado_ruta = r.estado_origen AND rc.municipio_ruta = r.municipio_origen
                        AND rc.nombre_ruta = r.nombre_ruta
                        AND (? IS NULL OR DATE(rc.fecha_hora_inicio) >= ?)
                        AND (? IS NULL OR DATE(rc.fecha_hora_inicio) <= ?)
                 WHERE (? IS NULL OR r.estado_origen = ?) AND (? IS NULL OR r.tipo = ?)
                 GROUP BY r.estado_origen, r.municipio_origen, r.nombre_ruta, r.tipo, r.nivel_dificultad
                 ORDER BY recorridos DESC", [$d, $d, $h, $h, $e, $e, $t, $t]);
            return [['titulo' => 'Recorridos por ruta', 'filas' => $filas, 'grafico' => ['nombre_ruta', 'recorridos']]];
        },
    ],
];
