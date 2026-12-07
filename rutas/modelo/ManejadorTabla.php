<?php

require_once(__DIR__ . "/Esquema.php");
require_once(__DIR__ . "/Modulos.php");

/*
 * CRUD genérico para cualquier tabla de la base.
 *
 * Reemplaza a ManejadorAccesabilidad del modelo: en vez de escribir un manejador
 * por tabla, este lee las columnas y la clave primaria de information_schema.
 * Los nombres de tabla y columna se validan contra esa lista (nunca se pega en
 * el SQL un nombre que no exista) y todos los valores van con "?".
 *
 * Las reglas de negocio NO están aquí: si un INSERT/UPDATE/DELETE viola una
 * regla, el trigger o el CHECK lo rechaza y se muestra su mensaje.
 */
class ManejadorTabla {

    const OPERADORES = [
        'contiene'  => 'contiene',
        'igual'     => '=',
        'distinto'  => '≠',
        'empieza'   => 'empieza con',
        'mayor'     => '>',
        'menor'     => '<',
        'entre'     => 'entre',
        'vacio'     => 'está vacío',
        'no_vacio'  => 'no está vacío',
    ];

    private $tabla;
    private $esquema;
    private $con;
    private $columnas;

    public function __construct($tabla) {
        $this->esquema = new Esquema();
        if (!$this->esquema->existe($tabla)) {
            throw new InvalidArgumentException("La tabla '$tabla' no existe o tu rol no puede verla.");
        }
        $this->tabla = $tabla;
        $this->con = new ConexionBD();
        $this->columnas = $this->esquema->columnas($tabla);
    }

    public function columnas() { return $this->columnas; }
    public function clavePrimaria() { return $this->esquema->clavePrimaria($this->tabla); }
    public function esquema() { return $this->esquema; }

    /** Columnas que se muestran en el listado (sin contraseñas). */
    public function columnasVisibles() {
        return array_filter($this->columnas, fn($c) => !in_array($c['nombre'], Modulos::OCULTAS));
    }

    private function q($identificador) {
        return '`' . str_replace('`', '``', $identificador) . '`';
    }

    private function validarColumna($col) {
        if (!isset($this->columnas[$col])) throw new InvalidArgumentException("Columna desconocida: $col");
        return $this->q($col);
    }

    // ------------------------------------------------------------------
    // Consultar: paginado + orden + búsqueda avanzada (todo en el servidor)
    // ------------------------------------------------------------------

    /**
     * $op = [
     *   'pagina' => 1, 'por_pagina' => 25,
     *   'orden' => 'columna', 'dir' => 'asc'|'desc',
     *   'q' => 'texto libre (busca en todas las columnas)',
     *   'filtros' => [ ['col' => .., 'op' => .., 'v' => .., 'v2' => ..], ... ],
     *   'union' => 'AND'|'OR'   (cómo se combinan los filtros)
     * ]
     * Retorna ['filas' => [...], 'total' => n, 'paginas' => n, 'pagina' => n]
     */
    public function consultar($op = []) {
        $visibles = array_keys($this->columnasVisibles());
        // Si no hay ninguna columna sin ocultar, se usan todas
        if (!$visibles) $visibles = array_keys($this->columnas);
        $select = implode(', ', array_map([$this, 'q'], $visibles));

        [$where, $params] = $this->construirWhere($op, $visibles);

        $total = (int)$this->con->valor(
            "SELECT COUNT(*) FROM " . $this->q($this->tabla) . " WHERE $where", $params);

        $porPagina = in_array((int)($op['por_pagina'] ?? 0), FILAS_POR_PAGINA) ? (int)$op['por_pagina'] : FILAS_POR_PAGINA[1];
        $paginas = max(1, (int)ceil($total / $porPagina));
        $pagina = min(max(1, (int)($op['pagina'] ?? 1)), $paginas);

        // Orden: la columna elegida y, para que el paginado sea estable, la PK
        $orden = [];
        if (!empty($op['orden']) && isset($this->columnas[$op['orden']])) {
            $dir = strtolower($op['dir'] ?? 'asc') === 'desc' ? 'DESC' : 'ASC';
            $orden[] = $this->q($op['orden']) . " $dir";
        }
        foreach ($this->clavePrimaria() as $pk) {
            if (in_array($pk, $visibles)) $orden[] = $this->q($pk);
        }
        $orderBy = $orden ? ' ORDER BY ' . implode(', ', $orden) : '';

        $offset = ($pagina - 1) * $porPagina;
        $filas = $this->con->consultar(
            "SELECT $select FROM " . $this->q($this->tabla) . " WHERE $where $orderBy LIMIT $porPagina OFFSET $offset",
            $params);

        return ['filas' => $filas, 'total' => $total, 'paginas' => $paginas,
                'pagina' => $pagina, 'por_pagina' => $porPagina];
    }

    /** Todas las filas que cumplen la búsqueda, sin paginar (para exportar CSV). */
    public function exportar($op = []) {
        $visibles = array_keys($this->columnasVisibles());
        [$where, $params] = $this->construirWhere($op, $visibles);
        $select = implode(', ', array_map([$this, 'q'], $visibles));
        return $this->con->consultar("SELECT $select FROM " . $this->q($this->tabla) . " WHERE $where", $params);
    }

    private function construirWhere($op, $visibles) {
        $partes = [];
        $params = [];

        // Búsqueda rápida: el texto en cualquier columna visible
        $q = trim($op['q'] ?? '');
        if ($q !== '') {
            $o = [];
            foreach ($visibles as $c) {
                $o[] = "CAST(" . $this->q($c) . " AS CHAR) LIKE ?";
                $params[] = "%$q%";
            }
            $partes[] = '(' . implode(' OR ', $o) . ')';
        }

        // Búsqueda avanzada: condiciones por columna
        $condiciones = [];
        $paramsAvanzada = [];
        foreach ($op['filtros'] ?? [] as $f) {
            $col = $f['col'] ?? '';
            $tipo = $f['op'] ?? '';
            $v = $f['v'] ?? '';
            $v2 = $f['v2'] ?? '';
            if (!in_array($col, $visibles) || !isset(self::OPERADORES[$tipo])) continue;
            if ($v === '' && !in_array($tipo, ['vacio', 'no_vacio'])) continue;
            $c = $this->q($col);
            switch ($tipo) {
                case 'contiene': $condiciones[] = "CAST($c AS CHAR) LIKE ?"; $paramsAvanzada[] = "%$v%"; break;
                case 'empieza':  $condiciones[] = "CAST($c AS CHAR) LIKE ?"; $paramsAvanzada[] = "$v%"; break;
                case 'igual':    $condiciones[] = "$c = ?";  $paramsAvanzada[] = $v; break;
                case 'distinto': $condiciones[] = "($c <> ? OR $c IS NULL)"; $paramsAvanzada[] = $v; break;
                case 'mayor':    $condiciones[] = "$c > ?";  $paramsAvanzada[] = $v; break;
                case 'menor':    $condiciones[] = "$c < ?";  $paramsAvanzada[] = $v; break;
                case 'entre':
                    if ($v2 === '') continue 2;
                    $condiciones[] = "$c BETWEEN ? AND ?"; $paramsAvanzada[] = $v; $paramsAvanzada[] = $v2; break;
                case 'vacio':    $condiciones[] = "($c IS NULL OR CAST($c AS CHAR) = '')"; break;
                case 'no_vacio': $condiciones[] = "($c IS NOT NULL AND CAST($c AS CHAR) <> '')"; break;
            }
        }
        if ($condiciones) {
            $union = strtoupper($op['union'] ?? 'AND') === 'OR' ? ' OR ' : ' AND ';
            $partes[] = '(' . implode($union, $condiciones) . ')';
            $params = array_merge($params, $paramsAvanzada);
        }

        return [$partes ? implode(' AND ', $partes) : '1=1', $params];
    }

    // ------------------------------------------------------------------
    // Ingresar, modificar, eliminar (por clave primaria, simple o compuesta)
    // ------------------------------------------------------------------

    /** Busca una fila por su clave primaria. $clave = [columna => valor] */
    public function obtener($clave) {
        [$where, $params] = $this->wherePorClave($clave);
        $select = implode(', ', array_map([$this, 'q'], array_keys($this->columnas)));
        $filas = $this->con->consultar(
            "SELECT $select FROM " . $this->q($this->tabla) . " WHERE $where", $params);
        return $filas[0] ?? null;
    }

    public function ingresar($datos) {
        $cols = [];
        $marcas = [];
        $vals = [];
        foreach ($datos as $col => $v) {
            if (!isset($this->columnas[$col]) || $this->columnas[$col]['auto']) continue;
            $cols[] = $this->validarColumna($col);
            $marcas[] = $this->marcador($col);
            $vals[] = $v;
        }
        $sql = "INSERT INTO " . $this->q($this->tabla) . " (" . implode(', ', $cols) . ") VALUES (" .
               implode(', ', $marcas) . ")";
        return $this->con->ejecutar($sql, $vals);
    }

    /** $clave = valores originales de la PK; $datos = valores nuevos */
    public function modificar($clave, $datos) {
        $sets = [];
        $vals = [];
        foreach ($datos as $col => $v) {
            if (!isset($this->columnas[$col]) || $this->columnas[$col]['auto']) continue;
            // Contraseña vacía en el formulario = no se cambia
            if (in_array($col, Modulos::OCULTAS) && $v === '') continue;
            $sets[] = $this->validarColumna($col) . " = " . $this->marcador($col);
            $vals[] = $v;
        }
        if (!$sets) return 0;
        [$where, $params] = $this->wherePorClave($clave);
        $sql = "UPDATE " . $this->q($this->tabla) . " SET " . implode(', ', $sets) . " WHERE $where";
        return $this->con->ejecutar($sql, array_merge($vals, $params));
    }

    public function eliminar($clave) {
        [$where, $params] = $this->wherePorClave($clave);
        return $this->con->ejecutar("DELETE FROM " . $this->q($this->tabla) . " WHERE $where", $params);
    }

    /**
     * Las contraseñas se guardan como SHA2-256 (igual que sp_registrar_guia).
     * El hash lo calcula la base, no PHP.
     */
    private function marcador($col) {
        return in_array($col, Modulos::OCULTAS) ? "SHA2(?, 256)" : "?";
    }

    private function wherePorClave($clave) {
        $pk = $this->clavePrimaria();
        if (!$pk) throw new InvalidArgumentException("La tabla {$this->tabla} no tiene clave primaria.");
        $partes = [];
        $params = [];
        foreach ($pk as $col) {
            if (!array_key_exists($col, $clave)) throw new InvalidArgumentException("Falta la clave: $col");
            $partes[] = $this->q($col) . " = ?";
            $params[] = $clave[$col];
        }
        return [implode(' AND ', $partes), $params];
    }

    // ------------------------------------------------------------------
    // Opciones para las listas desplegables de claves foráneas
    // ------------------------------------------------------------------

    /**
     * Para cada FK (simple o compuesta) devuelve las combinaciones que existen
     * en la tabla referenciada, para elegirlas en un <select>.
     * nombre_fk => ['tabla' => .., 'columnas' => [local => ref], 'opciones' => [[local => valor, ...], ...]]
     */
    public function opcionesForaneas($limite = 1000) {
        $r = [];
        foreach ($this->esquema->restriccionesForaneas($this->tabla) as $nombre => $fk) {
            $ref = $fk['tabla'];
            if (!$this->esquema->existe($ref)) continue;
            $refCols = $this->esquema->columnas($ref);
            $sel = [];
            foreach ($fk['columnas'] as $local => $col) {
                if (!isset($refCols[$col])) continue 2;  // el rol no puede ver esa columna
                $sel[] = $this->q($col) . " AS " . $this->q($local);
            }
            try {
                $opciones = $this->con->consultar(
                    "SELECT DISTINCT " . implode(', ', $sel) . " FROM " . $this->q($ref) .
                    " ORDER BY " . implode(', ', array_map([$this, 'q'], array_values($fk['columnas']))) .
                    " LIMIT " . (int)$limite);
            } catch (mysqli_sql_exception $e) {
                continue;   // sin permiso de lectura: se escribe a mano
            }
            $r[$nombre] = $fk + ['opciones' => $opciones];
        }
        return $r;
    }
}
