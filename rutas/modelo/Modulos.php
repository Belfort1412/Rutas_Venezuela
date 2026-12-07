<?php
/*
 * Organización de la aplicación por integrante y por módulo.
 *
 * Sigue el mismo reparto de autoría de los scripts del backend
 * (NOTAS_BACKEND.md, sección 4; desde el 05/12/2026 el módulo de evaluaciones y
 * credenciales es de Isaac): cada tabla y cada procedimiento aparece en el
 * módulo de quien lo escribió, para que la contribución individual se vea
 * también en la web.
 *
 * Aquí NO hay reglas de negocio. Solo:
 *  - el menú,
 *  - qué tablas se crean con un procedimiento en vez de un INSERT directo
 *    (NOTAS_BACKEND.md, sección 2),
 *  - qué tablas solo se llenan desde un procedimiento (solo lectura en la web).
 */
class Modulos {

    /** integrante => [módulo => [tablas]] */
    const MENU = [
        'isaac' => [
            'Territorio y hitos' => ['estado', 'municipio', 'parroquia', 'hito', 'categoria', 'pertenece',
                                     'horario', 'actividad', 'recurso_3d', 'anclaje'],
            'Vías y transporte'  => ['via', 'tramo', 'modo', 'permite', 'parada', 'colinda', 'sirve'],
            'Evaluaciones y credenciales' => ['evaluacion', 'evalua_ruta', 'evalua_hito', 'credencial',
                                        'reserva_hito', 'reserva_servicio', 'valida_comercio', 'valida_guia'],
        ],
        'carlos' => [
            'Actores'               => ['visitante', 'guia', 'comercio', 'institucion', 'idioma', 'especialidad',
                                        'accesibilidad', 'domina', 'ejerce', 'requiere'],
            'Rutas y recorridos'    => ['ruta', 'clasifica', 'incluye', 'prefiere', 'acompana', 'recorrido', 'paso'],
            'Servicios y experiencias' => ['servicio', 'complementa', 'experiencia', 'comprende', 'incorpora'],
            'Incidencias'           => ['incidencia', 'afecta_hito', 'afecta_tramo', 'emite_visitante', 'emite_guia',
                                        'emite_institucion', 'confirma', 'cierra', 'prorroga'],
        ],
    ];

    /** Vistas de la base (solo lectura) => autor */
    const VISTAS = [
        'v_paradas_ruta'          => 'isaac',
        'v_valoracion_rutas'      => 'isaac',
        'v_incidencias_vencidas'  => 'carlos',
        'v_experiencias_vigentes' => 'carlos',
    ];

    /**
     * Procedimientos que la web ofrece como formulario.
     * procedimiento => [título, autor, tabla donde aparece el botón]
     */
    const PROCEDIMIENTOS = [
        'sp_registrar_territorio'  => ['Registrar estado, municipio y parroquia', 'isaac', 'parroquia'],
        'sp_registrar_hito'        => ['Registrar hito (con categoría y horario)', 'isaac', 'hito'],
        'sp_registrar_via'         => ['Registrar vía (con primer tramo y modo)', 'isaac', 'via'],
        'sp_evaluar_ruta'          => ['Evaluar una ruta', 'isaac', 'evalua_ruta'],
        'sp_evaluar_hito'          => ['Evaluar un hito', 'isaac', 'evalua_hito'],
        'sp_canjear_credencial'    => ['Canjear credencial', 'isaac', 'credencial'],
        'sp_hitos_cercanos'        => ['Hitos y recursos 3D cercanos a un punto', 'isaac', 'anclaje'],
        'sp_registrar_guia'        => ['Registrar guía (con su primer idioma)', 'carlos', 'guia'],
        'sp_reordenar_hito'        => ['Reordenar un hito dentro de una ruta', 'carlos', 'incluye'],
        'sp_crear_experiencia'     => ['Crear experiencia (con hito o servicio)', 'carlos', 'experiencia'],
        'sp_reportar_incidencia'   => ['Reportar incidencia', 'carlos', 'incidencia'],
        'sp_confirmar_incidencia'  => ['Confirmar incidencia', 'carlos', 'incidencia'],
        'sp_cerrar_incidencia'     => ['Cerrar incidencia', 'carlos', 'incidencia'],
        'sp_prorrogar_incidencia'  => ['Prorrogar incidencia', 'carlos', 'incidencia'],
        'sp_emitir_credencial_hito'     => ['Emitir credencial para un hito', 'isaac', 'credencial'],
        'sp_emitir_credencial_servicio' => ['Emitir credencial para un servicio', 'isaac', 'credencial'],
        'sp_vencer_credenciales'   => ['Vencer credenciales pasadas de fecha', 'isaac', 'credencial'],
    ];

    /**
     * Tablas cuyo alta NO se hace con INSERT directo, sino con este procedimiento
     * (insertar directo dejaría sin cumplir un mínimo del ERE).
     * Editar y borrar siguen siendo directos; los triggers validan.
     */
    const ALTA_POR_PROCEDIMIENTO = [
        'estado'      => 'sp_registrar_territorio',
        'municipio'   => 'sp_registrar_territorio',
        'parroquia'   => 'sp_registrar_territorio',
        'hito'        => 'sp_registrar_hito',
        'via'         => 'sp_registrar_via',
        'guia'        => 'sp_registrar_guia',
        'experiencia' => 'sp_crear_experiencia',
        'incidencia'  => 'sp_reportar_incidencia',
        'evaluacion'  => 'sp_evaluar_ruta',
        'credencial'  => 'sp_emitir_credencial_hito',
    ];

    /**
     * Tablas que solo llenan los procedimientos (relaciones de las
     * transacciones de incidencias, evaluaciones y credenciales).
     * En la web se consultan, pero no se insertan ni se editan a mano.
     */
    const SOLO_LECTURA = [
        'afecta_hito', 'afecta_tramo', 'emite_visitante', 'emite_guia', 'emite_institucion',
        'confirma', 'cierra', 'prorroga', 'evalua_ruta', 'evalua_hito',
        'reserva_hito', 'reserva_servicio', 'valida_comercio', 'valida_guia',
    ];

    /** Columnas que nunca se muestran en listados (contraseñas en hash). */
    const OCULTAS = ['contrasena'];

    public static function autorDeTabla($tabla) {
        foreach (self::MENU as $autor => $modulos) {
            foreach ($modulos as $modulo => $tablas) {
                if (in_array($tabla, $tablas)) return $autor;
            }
        }
        return self::VISTAS[$tabla] ?? null;
    }

    public static function moduloDeTabla($tabla) {
        foreach (self::MENU as $modulos) {
            foreach ($modulos as $modulo => $tablas) {
                if (in_array($tabla, $tablas)) return $modulo;
            }
        }
        return isset(self::VISTAS[$tabla]) ? 'Vistas' : null;
    }

    /** Procedimientos que se ofrecen en la pantalla de una tabla. */
    public static function procedimientosDeTabla($tabla) {
        $r = [];
        foreach (self::PROCEDIMIENTOS as $sp => $d) {
            if ($d[2] === $tabla) $r[$sp] = $d[0];
        }
        return $r;
    }

    /** Nombre legible de una columna o tabla: "nombre_estado" -> "Nombre estado". */
    /**
     * Nombre que se muestra para cada tabla o vista. Las relaciones del ERE
     * (pertenece, sirve, domina...) se muestran con un nombre que explica qué
     * guardan. Las tablas que no están aquí usan su propio nombre.
     */
    const TITULOS = [
        // Territorio y hitos (Isaac)
        'estado'     => 'Estados',
        'municipio'  => 'Municipios',
        'parroquia'  => 'Parroquias',
        'hito'       => 'Hitos',
        'categoria'  => 'Categorías',
        'pertenece'  => 'Categorías de cada hito',
        'horario'    => 'Horarios de hitos',
        'actividad'  => 'Actividades en hitos',
        'recurso_3d' => 'Recursos 3D',
        'anclaje'    => 'Recursos 3D por hito',
        // Vías y transporte (Isaac)
        'via'        => 'Vías',
        'parada'     => 'Paradas',
        'modo'       => 'Modos de transporte',
        'tramo'      => 'Tramos de vías',
        'permite'    => 'Transporte permitido por vía',
        'colinda'    => 'Paradas cerca de hitos',
        'sirve'      => 'Paradas de cada ruta',
        // Evaluaciones y credenciales (Isaac)
        'evaluacion'       => 'Evaluaciones',
        'evalua_ruta'      => 'Evaluaciones de rutas',
        'evalua_hito'      => 'Evaluaciones de hitos',
        'credencial'       => 'Credenciales',
        'reserva_hito'     => 'Credenciales para hitos',
        'reserva_servicio' => 'Credenciales para servicios',
        'valida_comercio'  => 'Canjes hechos por comercios',
        'valida_guia'      => 'Canjes hechos por guías',
        // Actores (Carlos)
        'visitante'     => 'Visitantes',
        'guia'          => 'Guías',
        'comercio'      => 'Comercios',
        'institucion'   => 'Instituciones',
        'idioma'        => 'Idiomas',
        'especialidad'  => 'Especialidades',
        'accesibilidad' => 'Tipos de accesibilidad',
        'domina'        => 'Idiomas de cada guía',
        'ejerce'        => 'Especialidades de cada guía',
        'requiere'      => 'Accesibilidad por visitante',
        // Rutas y recorridos (Carlos)
        'ruta'      => 'Rutas',
        'clasifica' => 'Categorías de cada ruta',
        'incluye'   => 'Hitos de cada ruta (en orden)',
        'prefiere'  => 'Transporte preferido por ruta',
        'acompana'  => 'Guías de cada ruta',
        'recorrido' => 'Recorridos de visitantes',
        'paso'      => 'Visitas registradas en hitos',
        // Servicios y experiencias (Carlos)
        'servicio'    => 'Servicios',
        'complementa' => 'Servicios cerca de hitos',
        'experiencia' => 'Experiencias',
        'comprende'   => 'Hitos de cada experiencia',
        'incorpora'   => 'Servicios de cada experiencia',
        // Incidencias (Carlos)
        'incidencia'        => 'Incidencias',
        'afecta_hito'       => 'Incidencias en hitos',
        'afecta_tramo'      => 'Incidencias en tramos de vía',
        'emite_visitante'   => 'Reportadas por visitantes',
        'emite_guia'        => 'Reportadas por guías',
        'emite_institucion' => 'Reportadas por instituciones',
        'confirma'          => 'Confirmaciones de incidencias',
        'cierra'            => 'Cierres de incidencias',
        'prorroga'          => 'Prórrogas de incidencias',
        // Vistas
        'v_paradas_ruta'          => 'Paradas por ruta y estado de la vía',
        'v_valoracion_rutas'      => 'Valoración de rutas',
        'v_incidencias_vencidas'  => 'Incidencias con plazo vencido',
        'v_experiencias_vigentes' => 'Experiencias vigentes',
    ];

    /** Nombre para mostrar de una tabla o vista. */
    public static function titulo($tabla) {
        return self::TITULOS[$tabla] ?? self::etiqueta($tabla);
    }

    /** Palabras que llevan tilde o mayúsculas al mostrarlas. */
    const PALABRAS = [
        'guia' => 'guía', 'via' => 'vía', 'categoria' => 'categoría', 'anios' => 'años',
        'contrasena' => 'contraseña', 'acompana' => 'acompaña', 'prorroga' => 'prórroga',
        'numero' => 'número', 'codigo' => 'código', 'dia' => 'día', 'rif' => 'RIF', 'rtn' => 'RTN',
        '3d' => '3D', 'pagina' => 'página', 'titulo' => 'título', 'razon' => 'razón',
        'telefono' => 'teléfono', 'periodo' => 'período', 'minimo' => 'mínimo', 'maximo' => 'máximo',
        'bancaria' => 'bancaria', 'm' => '(m)', 'min' => '(min)', 'pct' => '(%)', 'tecnica' => 'técnica',
        'vigencia' => 'vigencia', 'hito' => 'hito', 'publico' => 'público', 'electronico' => 'electrónico',
        'sanguineo' => 'sanguíneo', 'genero' => 'género', 'tipologia' => 'tipología', 'linea' => 'línea',
        'resena' => 'reseña', 'opinion' => 'opinión', 'trayectoria' => 'trayectoria', 'num' => 'número',
        'doc' => 'documento', 'ini' => 'inicio', 'fin' => 'fin', 'lat' => 'latitud', 'lon' => 'longitud',
        'elev' => 'elevación', 'serv' => 'servicio', 'basica' => 'básica', 'basico' => 'básico',
    ];

    /** Nombre legible de una columna o tabla: "nombre_estado" -> "Nombre estado". */
    public static function etiqueta($nombre) {
        $nombre = preg_replace('/^p_/', '', $nombre);
        $nombre = preg_replace('/^v_/', 'vista_', $nombre);
        $palabras = explode('_', $nombre);
        foreach ($palabras as $i => $p) {
            if (isset(self::PALABRAS[$p])) $p = self::PALABRAS[$p];
            else $p = preg_replace(['/cion$/', '/sion$/'], ['ción', 'sión'], $p);
            $palabras[$i] = $p;
        }
        $t = implode(' ', $palabras);
        return mb_strtoupper(mb_substr($t, 0, 1)) . mb_substr($t, 1);
    }
}
