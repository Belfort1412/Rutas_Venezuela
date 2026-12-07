<?php
/* Lista de reportes, agrupados por el integrante que los desarrolló. */
require_once(__DIR__ . "/comun.php");
require_once(__DIR__ . "/../modelo/Reportes.php");
exigirSesion();

// Esta misma página lista reportes y consultas (Consultas.php la reutiliza)
$clase = $clase ?? 'Reportes';
$pagina = $pagina ?? 'Reporte.php';
$titulo = $titulo ?? 'Reportes';
$introduccion = $introduccion ?? 'Reportes integrados de forma nativa en la aplicación web (PHP + SQL sobre MariaDB). '
    . 'Se generan con la cuenta de tu sesión, se imprimen a PDF desde el navegador y se exportan a CSV.';

$porAutor = [];
foreach ($clase::todos() as $id => $r) $porAutor[$r['autor']][$id] = $r;

include(__DIR__ . "/../vista/reportes.php");
