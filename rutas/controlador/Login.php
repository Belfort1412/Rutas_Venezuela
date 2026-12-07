<?php
/*
 * Inicio de sesión con una CUENTA DE LA BASE DE DATOS.
 *
 * No hay tabla de usuarios propia de la web: se intenta conectar a MariaDB con
 * el usuario y la clave escritos. Si MariaDB acepta, la sesión guarda esa
 * cuenta y todas las consultas se hacen con ella. Así los roles, privilegios
 * de sistema y privilegios sobre objetos del script de seguridad son los que
 * controlan la aplicación.
 */
require_once(__DIR__ . "/comun.php");

$error = null;

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $usuario = $_POST['usuario'] ?? '';
    $clave = $_POST['clave'] ?? '';

    if (!array_key_exists($usuario, CUENTAS_WEB)) {
        $error = "Esa cuenta no tiene acceso a la aplicación web.";
    } else {
        try {
            ConexionBD::usarCuenta($usuario, $clave);
            $esquema = new Esquema();
            $rol = $esquema->rolActual();
            session_regenerate_id(true);
            $_SESSION['bd_usuario'] = $usuario;
            $_SESSION['bd_clave'] = $clave;
            $_SESSION['rol'] = $rol;
            header("Location: Inicio.php");
            exit;
        } catch (mysqli_sql_exception $e) {
            $error = ConexionBD::mensajeError($e);
        }
    }
}

include(__DIR__ . "/../vista/login.php");
