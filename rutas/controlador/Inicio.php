<?php
/*
 * Pantalla principal: módulos por integrante, con las tablas, vistas y
 * procedimientos que el rol conectado puede usar.
 */
require_once(__DIR__ . "/comun.php");
exigirSesion();

try {
    $esquema = new Esquema();
    $visibles = $esquema->tablas();
    $con = new ConexionBD();

    // Cantidad de filas por tabla (aproximada, de information_schema)
    $cantidades = [];
    foreach ($con->consultar("SELECT table_name AS t, table_rows AS n FROM information_schema.tables WHERE table_schema = DATABASE()") as $f) {
        $cantidades[$f['t']] = $f['n'];
    }

    $menu = [];
    foreach (Modulos::MENU as $autor => $modulos) {
        foreach ($modulos as $modulo => $tablas) {
            foreach ($tablas as $t) {
                if (!isset($visibles[$t])) continue;   // el rol no la ve
                $menu[$autor][$modulo][$t] = [
                    'filas' => $cantidades[$t] ?? null,
                    // Las tablas que solo llenan los procedimientos no se editan a mano
                    'insertar' => !in_array($t, Modulos::SOLO_LECTURA) && $esquema->puede('INSERT', $t),
                    'modificar' => !in_array($t, Modulos::SOLO_LECTURA) && $esquema->puede('UPDATE', $t),
                    'eliminar' => $esquema->puede('DELETE', $t),
                ];
            }
        }
    }
    $vistas = array_filter(Modulos::VISTAS, fn($a, $v) => isset($visibles[$v]), ARRAY_FILTER_USE_BOTH);
    $procedimientos = array_filter(Modulos::PROCEDIMIENTOS, fn($d, $sp) => $esquema->puedeEjecutar($sp), ARRAY_FILTER_USE_BOTH);
    $permisos = $esquema->permisos();
} catch (mysqli_sql_exception $e) {
    $msg = ConexionBD::mensajeError($e);
}

$titulo = "Inicio";
include(__DIR__ . "/../vista/inicio.php");
