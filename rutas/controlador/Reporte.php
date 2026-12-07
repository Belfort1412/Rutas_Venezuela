<?php
/*
 * Genera un reporte: formulario de filtros, fecha de generación, filtros
 * aplicados, gráfico simple y tabla de resultados. Se imprime a PDF desde el
 * navegador (Ctrl+P) y cada sección se puede exportar a CSV.
 */
require_once(__DIR__ . "/comun.php");
require_once(__DIR__ . "/../modelo/Reportes.php");
exigirSesion();

// Esta misma página sirve para reportes y para consultas (Consulta.php la reutiliza)
$clase = $clase ?? 'Reportes';
$pagina = $pagina ?? 'Reporte.php';
$listado = $listado ?? 'Reportes.php';
$id = $_GET['r'] ?? '';
$reporte = $clase::obtener($id);
if (!$reporte) { header("Location: $listado"); exit; }

// Filtros elegidos (solo los definidos en el reporte)
$filtros = [];
foreach ($reporte['filtros'] as $nombre => $def) $filtros[$nombre] = trim($_GET['f'][$nombre] ?? '');

$secciones = null;
$msg = null;
$msgError = false;
$faltan = array_filter($reporte['requeridos'] ?? [], fn($n) => $filtros[$n] === '');
if ((isset($_GET['generar']) || isset($_GET['csv'])) && $faltan) {
    $msg = "Falta elegir: " . implode(', ', array_map(fn($n) => $reporte['filtros'][$n]['etiqueta'], $faltan)) . ".";
    $msgError = true;
    $msgEncabezado = false;
} elseif (isset($_GET['generar']) || isset($_GET['csv'])) {
    try {
        $secciones = $clase::generar($id, $filtros);
    } catch (mysqli_sql_exception $e) {
        $msg = ConexionBD::mensajeError($e);
        $msgError = true;
    }
}

if (isset($_GET['csv']) && $secciones && isset($secciones[(int)$_GET['csv']])) {
    $s = $secciones[(int)$_GET['csv']];
    header('Content-Type: text/csv; charset=utf-8');
    header('Content-Disposition: attachment; filename="' . $id . '_' . (int)$_GET['csv'] . '.csv"');
    $out = fopen('php://output', 'w');
    fwrite($out, "\xEF\xBB\xBF");
    if ($s['filas']) fputcsv($out, array_keys($s['filas'][0]), ';');
    foreach ($s['filas'] as $f) fputcsv($out, $f, ';');
    exit;
}

// Texto de los filtros aplicados (para el encabezado del reporte)
$aplicados = [];
foreach ($reporte['filtros'] as $nombre => $def) {
    $v = $filtros[$nombre];
    if ($v === '') { if (!empty($def['todos'])) $aplicados[] = $def['etiqueta'] . ': ' . $def['todos']; continue; }
    $ops = $def['tipo'] === 'select' ? $clase::opciones($def) : [];
    $aplicados[] = $def['etiqueta'] . ': ' . ($ops[$v] ?? $v);
}

$titulo = $reporte['titulo'];
include(__DIR__ . "/../vista/reporte.php");
