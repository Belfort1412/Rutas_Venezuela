<?php
/*
 * Código común de todos los controladores:
 *  - abre la sesión y exige haber iniciado sesión,
 *  - conecta con la cuenta de la base de quien entró,
 *  - funciones de ayuda para las vistas.
 */

require_once(__DIR__ . "/../config/config.php");
require_once(__DIR__ . "/../modelo/ConexionBD.php");
require_once(__DIR__ . "/../modelo/Esquema.php");
require_once(__DIR__ . "/../modelo/Modulos.php");

session_start();

/** Exige sesión iniciada; si no, manda al login. */
function exigirSesion() {
    if (empty($_SESSION['bd_usuario'])) {
        header("Location: Login.php");
        exit;
    }
    ConexionBD::usarCuenta($_SESSION['bd_usuario'], $_SESSION['bd_clave']);
}

/** Escapa texto para HTML (evita que un dato de la base rompa la página). */
function h($texto) {
    return htmlspecialchars((string)$texto, ENT_QUOTES, 'UTF-8');
}

/** Arma una URL con parámetros GET, conservando los actuales si se pide. */
function url($pagina, $params = []) {
    $params = array_filter($params, fn($v) => $v !== null && $v !== '' && $v !== []);
    return $pagina . ($params ? '?' . http_build_query($params) : '');
}

/** Token contra envíos de formularios desde otros sitios (CSRF). */
function tokenFormulario() {
    if (empty($_SESSION['token'])) $_SESSION['token'] = bin2hex(random_bytes(16));
    return '<input type="hidden" name="token" value="' . h($_SESSION['token']) . '">';
}

function verificarToken() {
    if (empty($_POST['token']) || !hash_equals($_SESSION['token'] ?? '', $_POST['token'])) {
        http_response_code(400);
        exit("Formulario vencido. Vuelve atrás y recarga la página.");
    }
}

/** Tipo de <input> según el tipo de la columna o parámetro. */
function tipoInput($tipo, $tipoCompleto = '') {
    $tipo = strtolower($tipo);
    if ($tipo === 'tinyint' && str_contains(strtolower($tipoCompleto), '(1)')) return 'checkbox';
    if ($tipo === 'tinyint' && $tipoCompleto === 'tinyint') return 'number';
    return match ($tipo) {
        'int', 'smallint', 'mediumint', 'bigint', 'tinyint' => 'number',
        'decimal', 'float', 'double' => 'number',
        'date' => 'date',
        'datetime', 'timestamp' => 'datetime-local',
        'time' => 'time',
        default => 'text',
    };
}

/** Paso del <input type=number> según el tipo (decimales). */
function pasoInput($tipoCompleto) {
    if (preg_match('/decimal\(\d+,(\d+)\)/i', $tipoCompleto, $m)) return $m[1] > 0 ? '0.' . str_repeat('0', $m[1] - 1) . '1' : '1';
    if (preg_match('/float|double/i', $tipoCompleto)) return 'any';
    return '1';
}

/** Valor de la base listo para un <input> (fechas con "T" para datetime-local). */
function valorInput($valor, $tipoInput) {
    if ($valor === null) return '';
    if ($tipoInput === 'datetime-local') return str_replace(' ', 'T', substr($valor, 0, 16));
    if ($tipoInput === 'time') return substr($valor, 0, 5);
    return $valor;
}

/** Nombre del integrante para mostrar. */
function integrante($clave) {
    return INTEGRANTES[$clave] ?? $clave;
}

/*
 * Iconos de la interfaz: dibujos SVG en línea (trazos tomados de Feather Icons,
 * licencia MIT). Van dentro del código para que la app funcione sin internet.
 */
function icono($nombre, $clase = '') {
    static $trazos = [
        'inicio'     => '<path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><polyline points="9 22 9 12 15 12 15 22"/>',
        'buscar'     => '<circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/>',
        'grafico'    => '<line x1="18" y1="20" x2="18" y2="10"/><line x1="12" y1="20" x2="12" y2="4"/><line x1="6" y1="20" x2="6" y2="14"/>',
        'pin'        => '<path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/>',
        'mapa'       => '<polygon points="1 6 1 22 8 18 16 22 23 18 23 2 16 6 8 2 1 6"/><line x1="8" y1="2" x2="8" y2="18"/><line x1="16" y1="6" x2="16" y2="22"/>',
        'personas'   => '<path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/>',
        'persona'    => '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
        'bolsa'      => '<path d="M6 2L3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/><path d="M16 10a4 4 0 0 1-8 0"/>',
        'alerta'     => '<path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"/><line x1="12" y1="9" x2="12" y2="13"/><line x1="12" y1="17" x2="12.01" y2="17"/>',
        'estrella'   => '<polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"/>',
        'transporte' => '<rect x="1" y="3" width="15" height="13"/><polygon points="16 8 20 8 23 11 23 16 16 16 16 8"/><circle cx="5.5" cy="18.5" r="2.5"/><circle cx="18.5" cy="18.5" r="2.5"/>',
        'salir'      => '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/>',
        'mas'        => '<line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/>',
        'editar'     => '<path d="M17 3a2.828 2.828 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5L17 3z"/>',
        'borrar'     => '<polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/>',
        'descargar'  => '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/>',
        'imprimir'   => '<polyline points="6 9 6 2 18 2 18 9"/><path d="M6 18H4a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2h-2"/><rect x="6" y="14" width="12" height="8"/>',
        'candado'    => '<rect x="3" y="11" width="18" height="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
        'ejecutar'   => '<polygon points="5 3 19 12 5 21 5 3"/>',
        'documento'  => '<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/>',
        'brujula'    => '<circle cx="12" cy="12" r="10"/><polygon points="16.24 7.76 14.12 14.12 7.76 16.24 9.88 9.88 16.24 7.76"/>',
        'menu'       => '<line x1="3" y1="12" x2="21" y2="12"/><line x1="3" y1="6" x2="21" y2="6"/><line x1="3" y1="18" x2="21" y2="18"/>',
        'filtro'     => '<polygon points="22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3"/>',
        'base'       => '<ellipse cx="12" cy="5" rx="9" ry="3"/><path d="M21 12c0 1.66-4 3-9 3s-9-1.34-9-3"/><path d="M3 5v14c0 1.66 4 3 9 3s9-1.34 9-3V5"/>',
        'ojo'        => '<path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/>',
        'volver'     => '<line x1="19" y1="12" x2="5" y2="12"/><polyline points="12 19 5 12 12 5"/>',
        'montana'    => '<path d="M8 3l4 8 5-5 5 15H2L8 3z"/>',
        'check'      => '<polyline points="20 6 9 17 4 12"/>',
        'x'          => '<line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/>',
    ];
    $trazo = $trazos[$nombre] ?? $trazos['documento'];
    return '<svg class="icono ' . h($clase) . '" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" '
         . 'stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' . $trazo . '</svg>';
}

/** Icono de cada módulo del menú principal. */
function iconoModulo($modulo) {
    return icono([
        'Territorio y hitos' => 'pin',
        'Vías y transporte' => 'transporte',
        'Evaluaciones y credenciales' => 'estrella',
        'Actores' => 'personas',
        'Rutas y recorridos' => 'mapa',
        'Servicios y experiencias' => 'bolsa',
        'Incidencias' => 'alerta',
    ][$modulo] ?? 'base');
}

/** Marca como activo el enlace del menú de la página actual. */
function menuActivo(...$paginas) {
    return in_array(basename($_SERVER['SCRIPT_NAME']), $paginas) ? 'activo' : '';
}

/*
 * Formato de una celda para mostrarla en tablas y reportes (solo presentación:
 * la base guarda el valor original y el CSV exporta el valor sin formato).
 *  - estados y severidades como etiquetas de color,
 *  - fechas dd/mm/aaaa y horas sin segundos,
 *  - precios con dos decimales y Bs. (moneda nacional), porcentajes con %,
 *  - columnas Sí/No (tinyint(1)) como etiqueta.
 */
const COLORES_ESTADO = [
    'verde'    => ['resuelto', 'canjeado', 'activa', 'abierta', 'confirmada', 'bajo', 'baja', 'no'],
    'amarillo' => ['medio', 'media', 'preliminar', 'emitido', 'pendiente', 'en mantenimiento', 'cierre parcial', 'activo'],
    'rojo'     => ['crítico', 'alta', 'vencido', 'cancelado', 'fuera de servicio', 'cierre total', 'sí'],
];
const COLUMNAS_ESTADO = ['estado', 'severidad', 'nivel_dificultad', 'verificacion', 'plazo_vencido', 'tipo'];

function formatoCelda($valor, $columna, $tipoCompleto = '', $largoMaximo = 0) {
    if ($valor === null) return '<span class="nulo">—</span>';
    $v = (string)$valor;

    // Sí / No
    if (stripos($tipoCompleto, 'tinyint(1)') === 0) {
        return $v === '1' ? '<span class="estado estado-verde">Sí</span>' : '<span class="estado estado-gris">No</span>';
    }
    // Estados y severidades
    if (in_array($columna, COLUMNAS_ESTADO) && !is_numeric($v)) {
        $color = 'gris';
        foreach (COLORES_ESTADO as $c => $valores) {
            if (in_array(mb_strtolower($v), $valores)) $color = $c;
        }
        return '<span class="estado estado-' . $color . '">' . h($v) . '</span>';
    }
    // Fechas y horas
    if (preg_match('/^(\d{4})-(\d{2})-(\d{2})$/', $v, $m)) return "$m[3]/$m[2]/$m[1]";
    if (preg_match('/^(\d{4})-(\d{2})-(\d{2}) (\d{2}:\d{2}):\d{2}$/', $v, $m)) return "$m[3]/$m[2]/$m[1] <small>$m[4]</small>";
    if (preg_match('/^(\d{2}:\d{2}):\d{2}$/', $v, $m)) return $m[1];
    // Dinero y porcentajes
    if (is_numeric($v) && preg_match('/precio|monto|tarifa/', $columna)) return number_format((float)$v, 2, ',', '.') . ' Bs.';
    if (is_numeric($v) && str_contains($columna, 'porcentaje')) return rtrim(rtrim(number_format((float)$v, 2, ',', ''), '0'), ',') . ' %';

    return h($largoMaximo ? mb_strimwidth($v, 0, $largoMaximo, '…') : $v);
}
