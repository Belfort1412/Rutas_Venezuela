<?php
/*
 * Ingresar o modificar una fila de cualquier tabla.
 *   GET  ?t=tabla                      -> formulario vacío (ingresar)
 *   GET  ?t=tabla&pk[col]=valor...     -> formulario con la fila (modificar)
 *   POST                               -> INSERT o UPDATE; si la base lo
 *                                         rechaza, se muestra su mensaje y
 *                                         se conservan los datos escritos.
 */
require_once(__DIR__ . "/comun.php");
require_once(__DIR__ . "/../modelo/ManejadorTabla.php");
exigirSesion();

$tabla = $_GET['t'] ?? $_POST['t'] ?? '';
try {
    $manejador = new ManejadorTabla($tabla);
} catch (Throwable $e) {
    $_SESSION['msg'] = $e->getMessage();
    $_SESSION['msg_error'] = true;
    header("Location: Inicio.php");
    exit;
}

$columnas = $manejador->columnas();
$pk = $manejador->clavePrimaria();
$claveOriginal = $_GET['pk'] ?? $_POST['pk_original'] ?? null;
$modificando = is_array($claveOriginal) && $claveOriginal;
$volver = $_GET['volver'] ?? $_POST['volver'] ?? url('TablaConsultar.php', ['t' => $tabla]);
// Solo se permite volver a una página de esta misma aplicación
if (!preg_match('/^TablaConsultar\.php(\?|$)/', $volver)) $volver = url('TablaConsultar.php', ['t' => $tabla]);
$msg = null;
$msgError = false;
$fila = [];

if (in_array($tabla, Modulos::SOLO_LECTURA) || isset(Modulos::VISTAS[$tabla])
    || (!$modificando && isset(Modulos::ALTA_POR_PROCEDIMIENTO[$tabla]))) {
    $_SESSION['msg'] = "Esta operación se hace con el procedimiento correspondiente, no con este formulario.";
    $_SESSION['msg_error'] = true;
    header("Location: " . $volver);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    verificarToken();
    $datos = [];
    foreach ($columnas as $c) {
        $n = $c['nombre'];
        if ($c['auto']) continue;
        $tipo = tipoInput($c['tipo'], $c['tipo_completo']);
        if ($tipo === 'checkbox') {
            $datos[$n] = isset($_POST['c'][$n]) ? '1' : '0';
        } elseif (array_key_exists($n, $_POST['c'] ?? [])) {
            $v = $_POST['c'][$n];
            if ($tipo === 'datetime-local') $v = str_replace('T', ' ', $v);
            $datos[$n] = $v;
        }
    }
    try {
        if ($modificando) {
            $manejador->modificar($claveOriginal, $datos);
            $_SESSION['msg'] = "Registro modificado.";
        } else {
            $manejador->ingresar($datos);
            $_SESSION['msg'] = "Registro ingresado.";
        }
        header("Location: " . $volver);
        exit;
    } catch (mysqli_sql_exception $e) {
        // La base rechazó la operación: se muestra el mensaje del trigger/CHECK
        $msg = ConexionBD::mensajeError($e);
        $msgError = true;
        $fila = $datos;
    }
} elseif ($modificando) {
    try {
        $fila = $manejador->obtener($claveOriginal);
        if (!$fila) { $msg = "No se encontró el registro."; $msgError = true; }
    } catch (mysqli_sql_exception $e) {
        $msg = ConexionBD::mensajeError($e);
        $msgError = true;
    }
}

try {
    $foraneas = $manejador->opcionesForaneas();
} catch (mysqli_sql_exception $e) {
    $foraneas = [];
}
// columna local => nombre de la FK a la que pertenece
$columnaEnFk = [];
foreach ($foraneas as $nombreFk => $fk) {
    foreach ($fk['columnas'] as $local => $ref) $columnaEnFk[$local][] = $nombreFk;
}

$autor = Modulos::autorDeTabla($tabla);
$titulo = ($modificando ? "Modificar: " : "Ingresar: ") . Modulos::titulo($tabla);
include(__DIR__ . "/../vista/tabla_formulario.php");
