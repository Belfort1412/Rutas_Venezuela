<?php
/*
 * Consultas del enunciado desarrolladas por CARLOS BELFORT
 * Módulo: actores, servicios y operaciones.
 * La consulta 3 (servicios a lo largo de una ruta) está en modelo/reportes/isaac.php.
 * Mecanismo: consulta SQL nativa en la aplicación web, ejecutada con la cuenta
 * de la sesión (los permisos los decide la base de datos). Usa las funciones
 * almacenada fn_validar_credencial y la vista
 * v_experiencias_vigentes; no repite en PHP ninguna regla de la base.
 */

// Lista de rutas para los filtros: el valor lleva la clave completa de la ruta
$rutasSql = "SELECT CONCAT_WS('|', estado_origen, municipio_origen, nombre_ruta),
                             CONCAT(nombre_ruta, ' (', municipio_origen, ', ', estado_origen, ')')
                        FROM ruta ORDER BY nombre_ruta";

/** "estado|municipio|nombre" => [estado, municipio, nombre] */
if (!function_exists('rv_clave_ruta')) {
    function rv_clave_ruta($valor) {
        $partes = explode('|', $valor, 3);
        return count($partes) === 3 ? $partes : [null, null, null];
    }
}

return [

    'verificar_credenciales' => [
        'titulo'    => 'Verificación de credenciales y promociones',
        'historia'  => 'Consulta 7 del enunciado: verificación de boletos y promociones',
        'dirigido'  => 'Guía, comercio o visitante',
        'proposito' => 'Validar la autenticidad de una credencial digital de acceso y consultar las experiencias '
                     . 'promocionales vigentes aplicables a un recorrido.',
        'filtros'   => [
            'codigo' => ['etiqueta' => 'Código de la credencial', 'tipo' => 'text'],
            'ruta'   => ['etiqueta' => 'Recorrido', 'tipo' => 'select', 'todos' => 'Todas las rutas',
                         'opciones' => $rutasSql],
        ],
        'secciones' => function ($f, $con) {
            $secciones = [];

            if ($f['codigo'] !== '') {
                // La regla de validez vive en la base (fn_validar_credencial); validar no consume la credencial.
                try {
                    $filas = $con->consultar("
                        SELECT ? AS codigo, fn_validar_credencial(?) AS resultado", [$f['codigo'], $f['codigo']]);
                    $nota = 'Resultado de fn_validar_credencial: existe, está emitida (no canjeada ni vencida) y su fecha no ha pasado.';
                } catch (mysqli_sql_exception $e) {
                    $sinPermiso = in_array($e->getCode(), [1142, 1370]);
                    $filas = [['codigo' => $f['codigo'], 'resultado' => $sinPermiso
                        ? 'Tu cuenta no tiene permiso para validar credenciales.' : ConexionBD::mensajeError($e)]];
                    $nota = 'Tu cuenta no puede validar credenciales; las promociones sí se muestran.';
                }
                $secciones[] = ['titulo' => 'Validación de la credencial', 'filas' => $filas, 'nota' => $nota];
            }

            [$estado, $municipio, $ruta] = $f['ruta'] !== '' ? rv_clave_ruta($f['ruta']) : [null, null, null];
            $promos = $con->consultar("
                SELECT nombre_ruta AS ruta, titulo, comercio, guia, fecha_vencimiento,
                       precio_total, descuento_porcentaje, precio_final, cupo_maximo
                  FROM v_experiencias_vigentes
                 WHERE (? IS NULL OR (estado_ruta = ? AND municipio_ruta = ? AND nombre_ruta = ?))
                 ORDER BY nombre_ruta, precio_final", [$ruta, $estado, $municipio, $ruta]);
            $secciones[] = ['titulo' => 'Experiencias promocionales vigentes', 'filas' => $promos,
                            'nota' => 'Vigentes hoy según la vista v_experiencias_vigentes (precio final = precio − descuento).'];

            return $secciones;
        },
    ],
];
