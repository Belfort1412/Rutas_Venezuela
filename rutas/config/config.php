<?php
/*
 * Configuración general de la aplicación RutasVenezuela.
 *
 * La aplicación NO usa root. Hay dos formas de entrar (controlador/Login.php):
 *  1) Actor (HU-53): visitante, guía, comercio o institución escriben su
 *     identificador (cédula o pasaporte, RTN + licencia, RIF) y su contraseña.
 *     La web los verifica con la cuenta rv_login y la función
 *     fn_autenticar_actor (19_login_carlos.sql) y luego trabaja con la cuenta
 *     del rol de ese actor (tabla ACTORES de abajo).
 *  2) Administrador: escribe una cuenta de la base (rv_admin) y su clave.
 * Cada consulta se ejecuta con una cuenta de la base, así que los roles y
 * privilegios de MariaDB deciden qué puede ver y hacer cada usuario en la web.
 */

define('BD_HOST', 'localhost');
define('BD_NOMBRE', 'rutasvenezuela');
define('BD_CHARSET', 'utf8mb4');

// Cuentas que pueden entrar a la web. rv_dba queda fuera a propósito:
// administra la base desde phpMyAdmin, no desde la aplicación.
const CUENTAS_WEB = [
    'rv_admin'           => 'Administrador de la plataforma',
    'rv_app_institucion' => 'Institución pública',
    'rv_app_visitante'   => 'Visitante',
    'rv_app_guia'        => 'Guía turístico',
    'rv_app_comercio'    => 'Comercio',
];

// [Autor: Carlos Belfort] Login por actor (HU-53).
// Cuenta que solo puede ejecutar fn_autenticar_actor (19_login_carlos.sql).
// Las claves son las de ejemplo de los scripts de seguridad: si las cambias con
// ALTER USER en la base, cámbialas también aquí.
const CUENTA_LOGIN = ['rv_login', 'Cambiar.Login#2026'];

// Tipo de actor => etiqueta, cuenta de la base de su rol, clave de esa cuenta,
// y los campos que forman su identificador en el formulario de inicio.
const ACTORES = [
    'visitante'   => ['Visitante', 'rv_app_visitante', 'Cambiar.Visitante#2026',
                      ['Tipo de documento (cédula o pasaporte)', 'Número de cédula o pasaporte']],
    'guia'        => ['Guía turístico', 'rv_app_guia', 'Cambiar.Guia#2026',
                      ['Número de Registro Turístico Nacional (RTN)', 'Código de licencia']],
    'comercio'    => ['Comercio', 'rv_app_comercio', 'Cambiar.Comercio#2026',
                      ['RIF del comercio']],
    'institucion' => ['Institución pública', 'rv_app_institucion', 'Cambiar.Institucion#2026',
                      ['RIF de la institución']],
];

// Filas por página en las tablas (el usuario puede cambiarlo en pantalla).
const FILAS_POR_PAGINA = [10, 25, 50, 100];

// Integrantes del grupo (se usan en el menú y en los reportes para mostrar la autoría).
const INTEGRANTES = [
    'isaac'  => 'Isaac Rodriguez',
    'carlos' => 'Carlos Belfort',
];
