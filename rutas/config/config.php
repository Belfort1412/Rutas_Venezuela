<?php
/*
 * Configuración general de la aplicación RutasVenezuela.
 *
 * La aplicación NO usa root. Quien inicia sesión escribe una cuenta de la base
 * (creada en 16_seguridad_carlos.sql y 17_seguridad_isaac.sql) y su clave.
 * Cada consulta se ejecuta con esa cuenta, así que los roles y privilegios de
 * MariaDB deciden qué puede ver y hacer cada usuario dentro de la web.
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

// Filas por página en las tablas (el usuario puede cambiarlo en pantalla).
const FILAS_POR_PAGINA = [10, 25, 50, 100];

// Integrantes del grupo (se usan en el menú y en los reportes para mostrar la autoría).
const INTEGRANTES = [
    'isaac'  => 'Isaac Rodriguez',
    'carlos' => 'Carlos Belfort',
];
