<?php

require_once(__DIR__ . "/ConexionBD.php");

/*
 * Lee la estructura de la base desde information_schema y los privilegios de
 * la cuenta conectada desde SHOW GRANTS.
 *
 * Así la web no repite la definición de las 56 tablas: columnas, claves
 * primarias, claves foráneas y tipos salen de la propia base. Y como
 * information_schema solo muestra lo que la cuenta tiene permitido ver,
 * cada rol ve únicamente sus tablas y columnas (por ejemplo, rol_consulta no
 * ve la contraseña ni la cuenta bancaria de guía y comercio).
 */
class Esquema {

    private $con;
    private static $cacheColumnas = [];
    private static $permisos = null;

    public function __construct() {
        $this->con = new ConexionBD();
    }

    /** Tablas y vistas visibles para la cuenta conectada. */
    public function tablas() {
        $filas = $this->con->consultar(
            "SELECT table_name AS nombre, table_type AS tipo
               FROM information_schema.tables
              WHERE table_schema = DATABASE()
              ORDER BY table_name");
        $r = [];
        foreach ($filas as $f) $r[$f['nombre']] = $f['tipo'];
        return $r;
    }

    public function existe($tabla) {
        return array_key_exists($tabla, $this->tablas());
    }

    /**
     * Columnas visibles de una tabla, en orden. Cada columna trae:
     * nombre, tipo (int, varchar, date...), tipo_completo, largo, nula,
     * por_defecto, auto (auto_increment), pk (true/false), fk (tabla y columna referenciadas)
     */
    public function columnas($tabla) {
        if (isset(self::$cacheColumnas[$tabla])) return self::$cacheColumnas[$tabla];

        $filas = $this->con->consultar(
            "SELECT column_name AS nombre, data_type AS tipo, column_type AS tipo_completo,
                    character_maximum_length AS largo, is_nullable = 'YES' AS nula,
                    column_default AS por_defecto, extra LIKE '%auto_increment%' AS auto
               FROM information_schema.columns
              WHERE table_schema = DATABASE() AND table_name = ?
              ORDER BY ordinal_position", [$tabla]);

        $pk = $this->clavePrimaria($tabla);
        $fks = $this->clavesForaneas($tabla);

        $columnas = [];
        foreach ($filas as $f) {
            $f['pk'] = in_array($f['nombre'], $pk);
            $f['fk'] = $fks[$f['nombre']] ?? null;
            $f['nula'] = (bool)$f['nula'];
            $f['auto'] = (bool)$f['auto'];
            $columnas[$f['nombre']] = $f;
        }
        return self::$cacheColumnas[$tabla] = $columnas;
    }

    /** Nombres de las columnas de la clave primaria, en orden. */
    public function clavePrimaria($tabla) {
        $filas = $this->con->consultar(
            "SELECT column_name AS c FROM information_schema.statistics
              WHERE table_schema = DATABASE() AND table_name = ? AND index_name = 'PRIMARY'
              ORDER BY seq_in_index", [$tabla]);
        return array_column($filas, 'c');
    }

    /** columna => ['tabla' => ..., 'columna' => ...] de cada clave foránea. */
    public function clavesForaneas($tabla) {
        $filas = $this->con->consultar(
            "SELECT column_name AS c, referenced_table_name AS t, referenced_column_name AS rc
               FROM information_schema.key_column_usage
              WHERE table_schema = DATABASE() AND table_name = ?
                AND referenced_table_name IS NOT NULL", [$tabla]);
        $r = [];
        foreach ($filas as $f) $r[$f['c']] = ['tabla' => $f['t'], 'columna' => $f['rc']];
        return $r;
    }

    /**
     * Claves foráneas agrupadas por restricción (sirve para las compuestas):
     * nombre => ['tabla' => tabla_ref, 'columnas' => [col_local => col_ref, ...]]
     */
    public function restriccionesForaneas($tabla) {
        $filas = $this->con->consultar(
            "SELECT constraint_name AS n, column_name AS c, referenced_table_name AS t,
                    referenced_column_name AS rc
               FROM information_schema.key_column_usage
              WHERE table_schema = DATABASE() AND table_name = ?
                AND referenced_table_name IS NOT NULL
              ORDER BY constraint_name, ordinal_position", [$tabla]);
        $r = [];
        foreach ($filas as $f) {
            $r[$f['n']]['tabla'] = $f['t'];
            $r[$f['n']]['columnas'][$f['c']] = $f['rc'];
        }
        return $r;
    }

    /** Parámetros (IN/OUT) de un procedimiento, en orden. */
    public function parametros($procedimiento) {
        return $this->con->consultar(
            "SELECT parameter_name AS nombre, parameter_mode AS modo,
                    data_type AS tipo, dtd_identifier AS tipo_completo,
                    character_maximum_length AS largo
               FROM information_schema.parameters
              WHERE specific_schema = DATABASE() AND specific_name = ?
                AND parameter_mode IS NOT NULL
              ORDER BY ordinal_position", [$procedimiento]);
    }

    // ------------------------------------------------------------------
    // Privilegios de la cuenta conectada (incluye los heredados por rol)
    // ------------------------------------------------------------------

    /**
     * Devuelve ['*' => [privilegios sobre toda la base], 'tabla' => [...],
     *           'procedure:sp_x' => ['EXECUTE']]
     */
    public function permisos() {
        if (self::$permisos !== null) return self::$permisos;
        $p = [];
        foreach ($this->con->consultar("SHOW GRANTS") as $fila) {
            $g = reset($fila);
            if (!preg_match('/^GRANT (.+?) ON (PROCEDURE |FUNCTION )?`?([^`.\s]+)`?\.`?([^`\s]+?)`? TO/', $g, $m)) continue;
            [, $privs, $tipo, $bd, $objeto] = $m;
            if ($bd !== BD_NOMBRE && $bd !== '*') continue;
            $clave = $objeto === '*' ? '*' : (trim($tipo) ? strtolower(trim($tipo)) . ':' . $objeto : $objeto);
            // Quita las listas de columnas: "SELECT (a, b)" cuenta como SELECT parcial
            $privs = preg_replace('/\([^)]*\)/', '', $privs);
            foreach (explode(',', $privs) as $priv) {
                $priv = strtoupper(trim($priv));
                if ($priv === 'ALL PRIVILEGES') $priv = 'ALL';
                if ($priv !== '' && $priv !== 'USAGE') $p[$clave][] = $priv;
            }
        }
        return self::$permisos = $p;
    }

    /** ¿La cuenta puede hacer $privilegio (SELECT, INSERT, UPDATE, DELETE) sobre $tabla? */
    public function puede($privilegio, $tabla) {
        $p = $this->permisos();
        foreach (['*', $tabla] as $k) {
            if (isset($p[$k]) && (in_array($privilegio, $p[$k]) || in_array('ALL', $p[$k]))) return true;
        }
        return false;
    }

    /** ¿La cuenta puede ejecutar el procedimiento? */
    public function puedeEjecutar($procedimiento) {
        $p = $this->permisos();
        foreach (['*', 'procedure:' . $procedimiento] as $k) {
            if (isset($p[$k]) && (in_array('EXECUTE', $p[$k]) || in_array('ALL', $p[$k]))) return true;
        }
        return false;
    }

    /** Rol activo de la sesión (para mostrarlo en pantalla). */
    public function rolActual() {
        return $this->con->valor("SELECT CURRENT_ROLE()");
    }
}
