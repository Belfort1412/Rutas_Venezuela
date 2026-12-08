<?php
/*
 * Inicio de sesión. Dos formas de entrar:
 *
 * 1) ACTOR (HU-53, autor: Carlos Belfort). Visitante, guía, comercio o
 *    institución escriben su identificador y su contraseña, como pide el
 *    enunciado ("cada actor se autenticará mediante la combinación de su
 *    identificador (Cédula, RIF, etc) y una contraseña").
 *    - La web se conecta con rv_login, que solo puede ejecutar
 *      fn_autenticar_actor (19_login_carlos.sql). La función compara el hash
 *      SHA2-256 de la contraseña y devuelve el nombre del actor o NULL.
 *    - Si es correcto, la sesión sigue con la cuenta del rol de ese actor
 *      (ACTORES en config.php), así sus privilegios siguen saliendo de MariaDB.
 *
 * 2) ADMINISTRADOR. Escribe una cuenta de la base (rv_admin u otra de
 *    CUENTAS_WEB) y su clave. Si MariaDB acepta la conexión, la sesión usa esa
 *    cuenta.
 */
require_once(__DIR__ . "/comun.php");

$error = null;
$tipo = $_POST['tipo'] ?? 'visitante';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $clave = $_POST['clave'] ?? '';

    try {
        if (isset(ACTORES[$tipo])) {
            // 1) Actor: identificador + contraseña, verificados por la base
            $id1 = trim($_POST['id1'] ?? '');
            $id2 = trim($_POST['id2'] ?? '');
            ConexionBD::usarCuenta(CUENTA_LOGIN[0], CUENTA_LOGIN[1]);
            $nombre = (new ConexionBD())->valor("SELECT fn_autenticar_actor(?, ?, ?, ?)",
                                                [$tipo, $id1, $id2 === '' ? null : $id2, $clave]);
            if ($nombre === null) {
                $error = "El identificador o la contraseña no son correctos.";
            } else {
                [$etiqueta, $usuario, $claveCuenta] = ACTORES[$tipo];
                ConexionBD::usarCuenta($usuario, $claveCuenta);
                $rol = (new Esquema())->rolActual();
                session_regenerate_id(true);
                $_SESSION['bd_usuario'] = $usuario;
                $_SESSION['bd_clave'] = $claveCuenta;
                $_SESSION['rol'] = $rol;
                $_SESSION['actor'] = ['tipo' => $tipo, 'etiqueta' => $etiqueta, 'nombre' => $nombre,
                                      'id' => trim("$id1 $id2")];
                header("Location: Inicio.php");
                exit;
            }
        } else {
            // 2) Administrador: cuenta de la base de datos
            $usuario = $_POST['usuario'] ?? '';
            if (!array_key_exists($usuario, CUENTAS_WEB)) {
                $error = "Esa cuenta no tiene acceso a la aplicación web.";
            } else {
                ConexionBD::usarCuenta($usuario, $clave);
                $rol = (new Esquema())->rolActual();
                session_regenerate_id(true);
                $_SESSION['bd_usuario'] = $usuario;
                $_SESSION['bd_clave'] = $clave;
                $_SESSION['rol'] = $rol;
                unset($_SESSION['actor']);
                header("Location: Inicio.php");
                exit;
            }
        }
    } catch (mysqli_sql_exception $e) {
        $error = ConexionBD::mensajeError($e);
    }
}

include(__DIR__ . "/../vista/login.php");
