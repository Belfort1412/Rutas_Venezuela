<?php
/*
 * Formulario y ejecución de un procedimiento almacenado (CALL).
 *   GET  ?p=sp_nombre  -> formulario con los parámetros del procedimiento
 *   POST               -> CALL; muestra el resultado o el error de la base
 */
require_once(__DIR__ . "/comun.php");
require_once(__DIR__ . "/../modelo/ManejadorProcedimiento.php");
exigirSesion();

$nombre = $_GET['p'] ?? $_POST['p'] ?? '';
try {
    $manejador = new ManejadorProcedimiento($nombre);
} catch (Throwable $e) {
    $_SESSION['msg'] = $e->getMessage();
    $_SESSION['msg_error'] = true;
    header("Location: Inicio.php");
    exit;
}

$msg = null;
$msgError = false;
$resultado = null;
$valores = $_POST['v'] ?? [];

if (!$manejador->permitido()) {
    $msg = "Tu rol no tiene permiso EXECUTE sobre $nombre.";
    $msgError = true;
} elseif ($_SERVER['REQUEST_METHOD'] === 'POST') {
    verificarToken();
    try {
        $resultado = $manejador->ejecutar($valores);
        $msg = "Procedimiento ejecutado correctamente.";
        foreach ($resultado['salidas'] as $n => $v) $msg .= " " . Modulos::etiqueta($n) . ": " . $v . ".";
        if (!$resultado['filas']) $valores = [];   // éxito: formulario limpio
    } catch (mysqli_sql_exception $e) {
        $msg = ConexionBD::mensajeError($e);
        $msgError = true;
    }
}

$parametros = [];
try {
    $parametros = $manejador->parametros();
} catch (mysqli_sql_exception $e) {
    $msg = ConexionBD::mensajeError($e);
    $msgError = true;
}

$titulo = $manejador->titulo();
$autor = $manejador->autor();
$tablaRelacionada = $manejador->tabla();
include(__DIR__ . "/../vista/procedimiento.php");
