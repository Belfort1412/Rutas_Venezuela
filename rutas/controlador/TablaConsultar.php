<?php
/*
 * Consultar una tabla: listado con paginado, orden por columnas, búsqueda
 * rápida y búsqueda avanzada (todo se resuelve en la base con LIMIT/OFFSET,
 * ORDER BY y WHERE). También elimina filas y exporta a CSV.
 *
 * Parámetros GET: t (tabla), pagina, por_pagina, orden, dir, q,
 *                 f[i][col], f[i][op], f[i][v], f[i][v2], union
 */
require_once(__DIR__ . "/comun.php");
require_once(__DIR__ . "/../modelo/ManejadorTabla.php");
exigirSesion();

$tabla = $_GET['t'] ?? '';
$msg = $_SESSION['msg'] ?? null;
$msgError = $_SESSION['msg_error'] ?? false;
unset($_SESSION['msg'], $_SESSION['msg_error']);

try {
    $manejador = new ManejadorTabla($tabla);
} catch (Throwable $e) {
    $_SESSION['msg'] = $e instanceof mysqli_sql_exception ? ConexionBD::mensajeError($e) : $e->getMessage();
    $_SESSION['msg_error'] = true;
    header("Location: Inicio.php");
    exit;
}

// Opciones de la búsqueda (se conservan en los enlaces de página y orden)
$filtros = array_values(array_filter($_GET['f'] ?? [], fn($f) => is_array($f) && ($f['col'] ?? '') !== ''));
$opciones = [
    'pagina'     => $_GET['pagina'] ?? 1,
    'por_pagina' => $_GET['por_pagina'] ?? FILAS_POR_PAGINA[1],
    'orden'      => $_GET['orden'] ?? '',
    'dir'        => $_GET['dir'] ?? 'asc',
    'q'          => $_GET['q'] ?? '',
    'filtros'    => $filtros,
    'union'      => $_GET['union'] ?? 'AND',
];

// Eliminar (POST, con la clave primaria completa)
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['borrar'])) {
    verificarToken();
    try {
        $n = $manejador->eliminar($_POST['pk'] ?? []);
        $_SESSION['msg'] = $n ? "Registro eliminado." : "No se encontró el registro.";
        $_SESSION['msg_error'] = !$n;
    } catch (mysqli_sql_exception $e) {
        $_SESSION['msg'] = ConexionBD::mensajeError($e);
        $_SESSION['msg_error'] = true;
    }
    header("Location: " . ($_POST['volver'] ?? url('TablaConsultar.php', ['t' => $tabla])));
    exit;
}

// Exportar a CSV lo que coincide con la búsqueda
if (isset($_GET['exportar'])) {
    try {
        $filas = $manejador->exportar($opciones);
        header('Content-Type: text/csv; charset=utf-8');
        header('Content-Disposition: attachment; filename="' . $tabla . '.csv"');
        $salida = fopen('php://output', 'w');
        fwrite($salida, "\xEF\xBB\xBF");  // BOM para que Excel lea los acentos
        fputcsv($salida, array_keys($manejador->columnasVisibles()), ';');
        foreach ($filas as $f) fputcsv($salida, $f, ';');
        exit;
    } catch (mysqli_sql_exception $e) {
        $msg = ConexionBD::mensajeError($e);
        $msgError = true;
    }
}

$datos = ['filas' => [], 'total' => 0, 'paginas' => 1, 'pagina' => 1, 'por_pagina' => FILAS_POR_PAGINA[1]];
try {
    $datos = $manejador->consultar($opciones);
} catch (mysqli_sql_exception $e) {
    $msg = ConexionBD::mensajeError($e);
    $msgError = true;
}

$esquema = $manejador->esquema();
$columnas = $manejador->columnasVisibles();
$pk = $manejador->clavePrimaria();
$esVista = isset(Modulos::VISTAS[$tabla]);
$soloLectura = $esVista || in_array($tabla, Modulos::SOLO_LECTURA);
$altaPorProcedimiento = Modulos::ALTA_POR_PROCEDIMIENTO[$tabla] ?? null;
$puedeInsertar = !$soloLectura && !$altaPorProcedimiento && $esquema->puede('INSERT', $tabla);
$puedeModificar = !$soloLectura && $pk && $esquema->puede('UPDATE', $tabla);
$puedeEliminar = !$esVista && $pk && $esquema->puede('DELETE', $tabla);
$procedimientos = array_filter(Modulos::procedimientosDeTabla($tabla), fn($t, $sp) => $esquema->puedeEjecutar($sp), ARRAY_FILTER_USE_BOTH);
if ($altaPorProcedimiento && $esquema->puedeEjecutar($altaPorProcedimiento) && !isset($procedimientos[$altaPorProcedimiento])) {
    $procedimientos = [$altaPorProcedimiento => Modulos::PROCEDIMIENTOS[$altaPorProcedimiento][0]] + $procedimientos;
}
$autor = Modulos::autorDeTabla($tabla);
$modulo = Modulos::moduloDeTabla($tabla);

// Parámetros actuales, para armar enlaces que los conserven
$base = ['t' => $tabla, 'por_pagina' => $datos['por_pagina'], 'orden' => $opciones['orden'],
         'dir' => $opciones['dir'], 'q' => $opciones['q'], 'f' => $filtros, 'union' => $opciones['union']];
$urlActual = url('TablaConsultar.php', $base + ['pagina' => $datos['pagina']]);

$titulo = Modulos::titulo($tabla);
include(__DIR__ . "/../vista/tabla_consultar.php");
