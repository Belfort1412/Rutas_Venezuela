<?php

require_once(__DIR__ . "/ConexionBD.php");

/*
 * Motor de reportes integrado en la aplicación web (sin herramienta externa).
 *
 * Cada integrante define sus reportes en su propio archivo:
 *   modelo/reportes/isaac.php  y  modelo/reportes/carlos.php
 * Un reporte es un arreglo con:
 *   titulo, autor, dirigido (rol interesado), proposito, historia (HU),
 *   filtros   => [nombre => ['etiqueta', 'tipo' (select|date|text), 'opciones' (SQL), 'todos' (texto)]]
 *   secciones => function(array $filtros, ConexionBD $con): [ ['titulo', 'filas', 'grafico' => [col_etiqueta, col_valor]] ]
 *
 * Las consultas se ejecutan con la cuenta de quien inició sesión: si su rol no
 * tiene SELECT sobre alguna tabla, la base niega el reporte.
 */
class Reportes {

    const CARPETA = 'reportes';
    protected static $todos = null;

    /** id => definición, de todos los integrantes */
    public static function todos() {
        if (static::$todos === null) {
            static::$todos = [];
            foreach (array_keys(INTEGRANTES) as $integrante) {
                $archivo = __DIR__ . "/" . static::CARPETA . "/$integrante.php";
                if (!file_exists($archivo)) continue;
                foreach (require($archivo) as $id => $r) {
                    static::$todos[$id] = $r + ['autor' => $integrante];
                }
            }
        }
        return static::$todos;
    }

    public static function obtener($id) {
        return static::todos()[$id] ?? null;
    }

    /** Opciones de un filtro tipo select (o [] si el rol no puede leerlas). */
    public static function opciones($filtro) {
        if (empty($filtro['opciones'])) return [];
        if (is_array($filtro['opciones'])) return $filtro['opciones'];
        try {
            $r = [];
            foreach ((new ConexionBD())->consultar($filtro['opciones']) as $f) {
                $v = array_values($f);
                $r[$v[0]] = $v[1] ?? $v[0];
            }
            return $r;
        } catch (mysqli_sql_exception $e) {
            return [];
        }
    }

    /** Ejecuta el reporte con los filtros elegidos. */
    public static function generar($id, $filtros) {
        $r = static::obtener($id);
        return ($r['secciones'])($filtros, new ConexionBD());
    }
}

/*
 * Consultas del enunciado (sección "motor de búsqueda y consulta").
 * Mismo motor que los reportes, definidas por integrante en modelo/consultas/.
 */
class Consultas extends Reportes {
    const CARPETA = 'consultas';
    protected static $todos = null;
}
