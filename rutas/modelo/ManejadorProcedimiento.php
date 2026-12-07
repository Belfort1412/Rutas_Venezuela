<?php

require_once(__DIR__ . "/Esquema.php");
require_once(__DIR__ . "/Modulos.php");

/*
 * Ejecuta los procedimientos almacenados del backend con CALL.
 *
 * Los parámetros se leen de information_schema.parameters, así el formulario
 * siempre coincide con la firma real del procedimiento. Los parámetros OUT se
 * reciben en variables de sesión (@out_...) y se leen después del CALL.
 *
 * Toda la validación la hace el procedimiento (y los triggers que dispara):
 * si algo falla, la base hace ROLLBACK y devuelve el mensaje que se muestra.
 */
class ManejadorProcedimiento {

    private $nombre;
    private $esquema;
    private $con;

    /**
     * Sugerencias para los campos del formulario (listas <datalist>).
     * Solo ayudan a escribir: no restringen nada.
     * patrón del parámetro => consulta
     */
    const SUGERENCIAS = [
        '/^p_(hito_)?estado(_ruta|_origen)?$/'        => "SELECT nombre_estado FROM estado ORDER BY 1",
        '/^p_(hito_)?municipio(_ruta)?$/'            => "SELECT DISTINCT nombre_municipio FROM municipio ORDER BY 1",
        '/^p_(hito_)?parroquia$/'                    => "SELECT DISTINCT nombre_parroquia FROM parroquia ORDER BY 1",
        '/^p_(hito|nombre)$/'                        => "SELECT DISTINCT nombre_hito FROM hito ORDER BY 1",
        '/^p_ruta$/'                                 => "SELECT DISTINCT nombre_ruta FROM ruta ORDER BY 1",
        '/^p_via$/'                                  => "SELECT DISTINCT nombre_via FROM via ORDER BY 1",
        '/^p_categoria$/'                            => "SELECT nombre_categoria FROM categoria ORDER BY 1",
        '/^p_modo$/'                                 => "SELECT nombre_modo FROM modo ORDER BY 1",
        '/^p_idioma$/'                               => "SELECT nombre_idioma FROM idioma ORDER BY 1",
        '/^p_(serv_)?rif$/'                          => "SELECT rif FROM comercio UNION SELECT rif FROM institucion ORDER BY 1",
        '/^p_servicio$/'                             => "SELECT DISTINCT nombre_servicio FROM servicio ORDER BY 1",
        '/^p_rtn$/'                                  => "SELECT numero_rtn FROM guia ORDER BY 1",
        '/^p_licencia$/'                             => "SELECT codigo_licencia FROM guia ORDER BY 1",
        '/^p_numero$/'                               => "SELECT numero_reporte FROM incidencia ORDER BY 1 DESC",
        '/^p_tipo_doc$/'                             => "SELECT DISTINCT tipo_documento FROM visitante ORDER BY 1",
        '/^p_num_doc$/'                              => "SELECT numero_documento FROM visitante ORDER BY 1",
    ];

    public function __construct($nombre) {
        if (!isset(Modulos::PROCEDIMIENTOS[$nombre])) {
            throw new InvalidArgumentException("Procedimiento no disponible: $nombre");
        }
        $this->nombre = $nombre;
        $this->esquema = new Esquema();
        $this->con = new ConexionBD();
    }

    public function titulo() { return Modulos::PROCEDIMIENTOS[$this->nombre][0]; }
    public function autor() { return Modulos::PROCEDIMIENTOS[$this->nombre][1]; }
    public function tabla() { return Modulos::PROCEDIMIENTOS[$this->nombre][2]; }
    public function permitido() { return $this->esquema->puedeEjecutar($this->nombre); }

    /** Parámetros del procedimiento (vacío si el rol no puede verlo). */
    public function parametros() {
        return $this->esquema->parametros($this->nombre);
    }

    /** Valores sugeridos para un parámetro (o [] si no hay o el rol no puede leerlos). */
    public function sugerencias($parametro) {
        foreach (self::SUGERENCIAS as $patron => $sql) {
            if (preg_match($patron, $parametro)) {
                try {
                    return array_map(fn($f) => reset($f), $this->con->consultar($sql . " LIMIT 500"));
                } catch (mysqli_sql_exception $e) {
                    return [];
                }
            }
        }
        return [];
    }

    /**
     * Ejecuta el CALL. $valores = [nombre_parametro => valor] (solo los IN).
     * Retorna ['filas' => resultado si el procedimiento hace SELECT,
     *          'salidas' => [parametro OUT => valor]]
     */
    public function ejecutar($valores) {
        $marcas = [];
        $params = [];
        $salidas = [];
        foreach ($this->parametros() as $p) {
            if ($p['modo'] === 'IN') {
                $marcas[] = '?';
                $v = $valores[$p['nombre']] ?? '';
                // Los checkbox de BOOLEAN llegan como "1" o no llegan
                if (strtolower($p['tipo']) === 'tinyint' && $v === '') $v = '0';
                // datetime-local del navegador viene con "T"
                if (in_array(strtolower($p['tipo']), ['datetime', 'timestamp'])) $v = str_replace('T', ' ', $v);
                $params[] = $v;
            } else {
                $var = '@out_' . preg_replace('/\W/', '', $p['nombre']);
                $marcas[] = $var;
                $salidas[$p['nombre']] = $var;
            }
        }

        $filas = $this->con->consultar("CALL `{$this->nombre}`(" . implode(', ', $marcas) . ")", $params);

        $out = [];
        if ($salidas) {
            $sel = [];
            foreach ($salidas as $n => $var) $sel[] = "$var AS `$n`";
            $out = $this->con->consultar("SELECT " . implode(', ', $sel))[0] ?? [];
        }
        return ['filas' => $filas, 'salidas' => $out];
    }
}
