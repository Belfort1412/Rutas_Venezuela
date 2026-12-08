# RutasVenezuela

Proyecto de Sistemas de Bases de Datos (UCAB), Grupo 3: Isaac Rodriguez y Carlos Belfort.

Plataforma de rutas turísticas de Venezuela. Base de datos en MariaDB y aplicación web en PHP (MVC).

## Cómo ejecutarlo

1. Instalar XAMPP 8.2 y encender Apache y MySQL.
2. Abrir una consola en la carpeta `scripts/` y crear la base:
   - Windows: `C:\xampp\mysql\bin\mysql.exe -u root --default-character-set=utf8mb4 < ejecutar_todo.sql`
   - Mac: `/Applications/XAMPP/xamppfiles/bin/mysql -u root --default-character-set=utf8mb4 < ejecutar_todo.sql`
3. Copiar la carpeta `rutas/` dentro de `htdocs`.
4. Entrar a `http://localhost/rutas/`. Cada usuario entra con su identificador y su contraseña.

### Usuarios de prueba

| Entrar como | Identificador | Contraseña | Regla para los demás |
|---|---|---|---|
| Visitante | Cédula `30186959` (Isabel Martínez) | `clave30186959` | `clave` + número de documento |
| Visitante extranjero | Pasaporte `ES4039374` (Laura Smith) | `claveES4039374` | igual |
| Guía turístico | RTN `RTN-10450` y licencia `LIC-DIS-201800` (Diego García) | `guia0` | `guia` + los 2 últimos números de la licencia, sin el cero de adelante |
| Comercio | RIF `J-41567890-1` (Artesanías del Páramo) | `J-41567890-1` | el mismo RIF |
| Institución pública | RIF `G-20007733-0` (Alcaldía del Municipio Bolivariano Libertador) | `G-20007733-0` | el mismo RIF |
| Administrador | Cuenta de la base `rv_admin` | `Cambiar.Admin#2026` | cuenta de la base, no es un actor |

Más usuarios: tablas `visitante`, `guia`, `comercio` e `institucion` en phpMyAdmin.

### Cómo funciona el inicio de sesión (HU-53, Carlos Belfort)

Las contraseñas de visitantes, guías, comercios e instituciones se guardan cifradas con SHA2-256 en la columna `contrasena`, y ningún rol de la aplicación puede leer esa columna. Para entrar, la web se conecta con la cuenta `rv_login`, que solo puede ejecutar la función `fn_autenticar_actor` (`scripts/carlos/19_login_carlos.sql`). La función compara la contraseña escrita con la guardada y devuelve el nombre del actor, o NULL si no coincide. Si es correcta, la sesión sigue con la cuenta del rol de ese tipo de actor (`rv_app_visitante`, `rv_app_guia`, `rv_app_comercio` o `rv_app_institucion`), así que los permisos los sigue dando MariaDB. En la web, el login está en `rutas/controlador/Login.php` y las cuentas de cada rol en `rutas/config/config.php`.

Para correr las pruebas, desde `scripts/` y con el mismo `mysql` del paso 2: `mysql -u root --force rutasvenezuela < pruebas/18_pruebas.sql`

## Estructura

```
AUTORIA.md                   qué hizo cada integrante
scripts/
  00_comun_database.sql      crea la base
  ejecutar_todo.sql          corre todos los scripts en orden
  LEEME_trazabilidad.md      restricciones y su autor
  isaac/                     01, 03, 05, 08, 09, 11, 13, 15, 17
  carlos/                    02, 04, 06, 07, 10, 12, 14, 16, 19
  pruebas/18_pruebas.sql     casos de prueba
rutas/
  config/                    configuración
  modelo/                    acceso a la base, reportes y consultas
  controlador/               controladores
  vista/                     pantallas
  css/, js/, img/            estilos y scripts
```

Los scripts se ejecutan en orden por su número.

## Reparto

El detalle de qué tablas, triggers, procedimientos, reportes y pantallas hizo cada integrante está en [AUTORIA.md](AUTORIA.md).
