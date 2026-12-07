<?php

require_once(__DIR__ . "/../config/config.php");

/*
 * Conexión a MariaDB con la cuenta de quien inició sesión.
 *
 * Diferencias con el modelo original:
 *  - Usa la cuenta del rol (rv_app_visitante, rv_admin...) y no root.
 *  - Todas las consultas son preparadas (los valores van con "?"), así no hay
 *    inyección SQL y los apóstrofos no rompen la consulta.
 *  - Los errores de la base (triggers con SIGNAL 45000, CHECK, FK, permisos)
 *    se capturan y se devuelven como texto para mostrarlos en pantalla.
 *    La web no valida reglas de negocio: solo muestra lo que dice la base.
 */
class ConexionBD {

    private static $conexion = null;   // una sola conexión por petición
    private static $usuario = null;
    private static $clave = null;

    /** Guarda la cuenta con la que se conectará (la toma de la sesión). */
    public static function usarCuenta($usuario, $clave) {
        self::$usuario = $usuario;
        self::$clave = $clave;
        self::$conexion = null;
    }

    /** Abre (o reutiliza) la conexión. Lanza mysqli_sql_exception si falla. */
    public function conectar() {
        if (self::$conexion === null) {
            mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
            $con = new mysqli(BD_HOST, self::$usuario, self::$clave, BD_NOMBRE);
            $con->set_charset(BD_CHARSET);
            self::$conexion = $con;
        }
        return self::$conexion;
    }

    public function desconectar() {
        if (self::$conexion !== null) {
            self::$conexion->close();
            self::$conexion = null;
        }
    }

    /**
     * Consulta de lectura (SELECT o CALL que devuelve filas).
     * Retorna un arreglo de filas asociativas.
     */
    public function consultar($sql, $parametros = []) {
        $sentencia = $this->preparar($sql, $parametros);
        $sentencia->execute();
        $resultado = $sentencia->get_result();
        $lista = $resultado ? $resultado->fetch_all(MYSQLI_ASSOC) : [];
        // Un CALL puede dejar resultados pendientes: se descartan.
        while ($sentencia->more_results() && $sentencia->next_result()) { }
        $sentencia->close();
        return $lista;
    }

    /** Devuelve el primer valor de la primera fila (útil para COUNT(*)). */
    public function valor($sql, $parametros = []) {
        $filas = $this->consultar($sql, $parametros);
        return $filas ? reset($filas[0]) : null;
    }

    /**
     * Escritura (INSERT, UPDATE, DELETE, CALL).
     * Retorna el número de filas afectadas.
     */
    public function ejecutar($sql, $parametros = []) {
        $sentencia = $this->preparar($sql, $parametros);
        $sentencia->execute();
        $afectadas = $sentencia->affected_rows;
        while ($sentencia->more_results() && $sentencia->next_result()) { }
        $sentencia->close();
        return $afectadas;
    }

    /** Ejecuta varias operaciones en una transacción (todo o nada). */
    public function transaccion(callable $operaciones) {
        $con = $this->conectar();
        $con->begin_transaction();
        try {
            $r = $operaciones($this);
            $con->commit();
            return $r;
        } catch (Throwable $e) {
            $con->rollback();
            throw $e;
        }
    }

    private function preparar($sql, $parametros) {
        $con = $this->conectar();
        $sentencia = $con->prepare($sql);
        if ($parametros) {
            $valores = array_values($parametros);
            // "s" para todo: MariaDB convierte al tipo de la columna.
            // Los vacíos se envían como NULL.
            foreach ($valores as $i => $v) {
                if ($v === '') $valores[$i] = null;
            }
            $sentencia->bind_param(str_repeat('s', count($valores)), ...$valores);
        }
        return $sentencia;
    }

    /**
     * Explica el nombre de un CHECK según la nomenclatura de los scripts:
     * dom_<tabla>_<columna> = dominio de una columna;
     * exp_<tabla>_r_<NN>   = expresión de la restricción explícita RE-NN.
     */
    public static function explicarCheck($nombre) {
        if (preg_match('/^dom_(.+)$/i', $nombre, $m)) {
            return "El valor no pertenece al dominio permitido ($m[1]).";
        }
        if (preg_match('/^exp_(.+?)_r_?(\d+)/i', $nombre, $m)) {
            return "No se cumple la restricción RE-" . (int)$m[2] . " sobre $m[1].";
        }
        return "";
    }

    /**
     * Convierte un error de la base en un mensaje para el usuario.
     * No se inventan reglas: se muestra el texto que generó la base.
     */
    public static function mensajeError(Throwable $e) {
        $codigo = $e->getCode();
        $texto = $e->getMessage();
        switch ($codigo) {
            case 1644: // SIGNAL SQLSTATE '45000' de un trigger o procedimiento
                return $texto;
            case 4025: // CHECK en MariaDB
            case 3819: // CHECK en MySQL
                // MariaDB: CONSTRAINT `dom_x` failed for ...   MySQL: Check constraint 'dom_x' is violated.
                if (preg_match('/CONSTRAINT `([^`]+)`/i', $texto, $m)
                    || preg_match("/constraint '([^']+)'/i", $texto, $m)) {
                    $regla = "";
                    try {   // la condición se lee de la base, no se repite en la web
                        $regla = (new ConexionBD())->valor(
                            "SELECT check_clause FROM information_schema.check_constraints
                              WHERE constraint_schema = DATABASE() AND constraint_name = ?", [$m[1]]);
                    } catch (Throwable $x) { }
                    return "Restricción violada: " . $m[1] . ". " . self::explicarCheck($m[1]) .
                           ($regla ? " Condición: " . $regla : "");
                }
                return "Restricción violada: " . $texto;
            case 1062:
                return "Ya existe un registro con esa clave. (" . $texto . ")";
            case 1451:
                return "No se puede borrar o modificar: otros registros dependen de este. (" . $texto . ")";
            case 1452:
                return "El valor no existe en la tabla referenciada (clave foránea). (" . $texto . ")";
            case 1048:
                return "Falta un dato obligatorio. (" . $texto . ")";
            case 1142: case 1143: case 1370: case 1044:
                return "Tu rol no tiene permiso para esta operación. (" . $texto . ")";
            case 1045:
                return "Usuario o clave incorrectos.";
            case 1862: case 1820:
                return "La clave de esta cuenta venció. Debe cambiarla el administrador de la base.";
            default:
                return "Error de la base de datos [$codigo]: " . $texto;
        }
    }
}
