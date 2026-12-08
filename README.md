# RutasVenezuela

Proyecto de Sistemas de Bases de Datos (UCAB), Grupo 3: Isaac Rodriguez y Carlos Belfort.

Plataforma de rutas turísticas de Venezuela. Base de datos en MariaDB y aplicación web en PHP (MVC).

## Cómo ejecutarlo

1. Instalar XAMPP 8.2 y encender Apache y MySQL.
2. Abrir una consola en la carpeta `scripts/` y crear la base:
   - Windows: `C:\xampp\mysql\bin\mysql.exe -u root --default-character-set=utf8mb4 < ejecutar_todo.sql`
   - Mac: `/Applications/XAMPP/xamppfiles/bin/mysql -u root --default-character-set=utf8mb4 < ejecutar_todo.sql`
3. Copiar la carpeta `rutas/` dentro de `htdocs`.
4. Entrar a `http://localhost/rutas/`. Cada usuario entra con su identificador y su contraseña; por ejemplo:

| Entrar como | Identificador | Contraseña |
|---|---|---|
| Visitante | Cédula 30186959 (Isabel Martínez) | clave30186959 |
| Guía turístico | Su RTN y su código de licencia (ej.: RTN-10450 y LIC-DIS-201800, Diego García) | La del guía |
| Comercio | RIF J-41567890-1 (Artesanías del Páramo) | J-41567890-1 |
| Institución pública | RIF G-20007733-0 (Alcaldía del Municipio Bolivariano Libertador) | G-20007733-0 |
| Administrador | Cuenta de la base `rv_admin` | Cambiar.Admin#2026 |

Todos los visitantes usan `clave` seguido de su número de documento; comercios e instituciones, su RIF.

También se puede entrar con una cuenta de la base eligiendo "Administrador (cuenta de la base)": `rv_admin`, `rv_app_visitante`, `rv_app_guia`, `rv_app_comercio` o `rv_app_institucion`, con su clave `Cambiar.Admin#2026`, `Cambiar.Visitante#2026`, `Cambiar.Guia#2026`, `Cambiar.Comercio#2026` o `Cambiar.Institucion#2026`.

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
