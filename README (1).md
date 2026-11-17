# Sistema de control de préstamos de equipo tecnológico

Proyecto integrador final — Taller de Base de Datos (periodo 2026)
Desarrollo individual · Linux + Apache + PHP 8 + MariaDB

**Alumno:** _Nombre Apellido_ · **Grupo:** _XX_ · **Usuario GitHub:** _usuario_

## 1. Propósito de la aplicación

Aplicación web para el Departamento de Soporte y Servicios Tecnológicos que
sustituye los registros manuales y archivos de Excel. Permite:

- Registrar cada equipo físico de forma individual (código de inventario único).
- Registrar a los solicitantes y su departamento.
- Registrar préstamos y devoluciones sin perder el historial.
- Saber con certeza qué equipos están disponibles, prestados, en mantenimiento o dados de baja.
- Distinguir entre usuarios que administran y usuarios que solo consultan.

## 2. Estado del proyecto

| Avance | Fecha límite | Tema | Estado |
|---|---|---|---|
| Registro | 13 nov | Repositorio y acceso del docente | Entregado |
| **1** | **16 nov** | **Estructura de base de datos (DDL)** | **Esta entrega** |
| 2 | 20 nov | Frontend (HTML/CSS/JS) | Pendiente |
| 3 | 27 nov | Backend PHP + operaciones SQL | Pendiente |
| Final | 4 dic | Aplicación completa, `base_datos.sql`, manual PDF | Pendiente |

## 3. Estructura del repositorio

```
TallerBD-2026-Apellido-Nombre/
├── README.md
└── sql/
    └── 01_estructura_ddl.sql   # Estructura de la BD (avance 1)
```

Las carpetas de la aplicación (`public/`, `src/`, `docs/`) se agregarán en los siguientes avances.
No se suben contraseñas ni credenciales reales al repositorio.

## 4. Modelo de datos

Base de datos: `control_prestamos` (MariaDB, InnoDB, utf8mb4).

```mermaid
erDiagram
    roles_app ||--o{ usuarios : "tiene"
    departamentos ||--o{ solicitantes : "agrupa"
    categorias ||--o{ equipos : "clasifica"
    condiciones_equipo ||--o{ equipos : "condición actual"
    estados_equipo ||--o{ equipos : "situación actual"
    equipos ||--o{ prestamos : "se presta en"
    solicitantes ||--o{ prestamos : "solicita"
    usuarios ||--o{ prestamos : "registra entrega"
    usuarios ||--o{ prestamos : "registra recepción"
    condiciones_equipo ||--o{ prestamos : "condición al devolver"
```

### Tablas

| Tabla | Descripción | Clave primaria |
|---|---|---|
| `roles_app` | Roles de la aplicación (administrador, consulta) | `id_rol` |
| `usuarios` | Personal que opera el sistema; guarda hash de contraseña, nunca texto plano | `id_usuario` |
| `departamentos` | Áreas a las que pertenecen los solicitantes | `id_departamento` |
| `solicitantes` | Personas que piden equipo; número institucional único | `id_solicitante` |
| `categorias` | Tipo de equipo (laptop, proyector, kit de electrónica…) | `id_categoria` |
| `condiciones_equipo` | Condición física: Bueno, Regular, Dañado | `id_condicion` |
| `estados_equipo` | Situación: Disponible, Prestado, Mantenimiento, Baja | `id_estado` |
| `equipos` | Cada equipo físico individual con su código de inventario único | `id_equipo` |
| `prestamos` | Préstamo y su devolución (historial completo) | `id_prestamo` |

### Relaciones (claves foráneas)

| Tabla hija | Columna | Tabla padre |
|---|---|---|
| `usuarios` | `id_rol` | `roles_app` |
| `solicitantes` | `id_departamento` | `departamentos` |
| `equipos` | `id_categoria` | `categorias` |
| `equipos` | `id_condicion` | `condiciones_equipo` |
| `equipos` | `id_estado` | `estados_equipo` |
| `prestamos` | `id_equipo` | `equipos` |
| `prestamos` | `id_solicitante` | `solicitantes` |
| `prestamos` | `id_usuario_entrega` | `usuarios` |
| `prestamos` | `id_usuario_recepcion` | `usuarios` |
| `prestamos` | `id_condicion_devolucion` | `condiciones_equipo` |

Todas las claves foráneas usan `ON DELETE RESTRICT` y `ON UPDATE RESTRICT`.

## 5. Decisiones de diseño

1. **Historial inmutable.** Ninguna relación borra en cascada. Un equipo no se elimina:
   se da de baja cambiando su estado a `Baja`, y sus préstamos se conservan.
2. **Préstamo y devolución en una sola tabla.** Es una relación 1 a 1: un préstamo
   está activo mientras `fecha_devolucion` es `NULL`. Un `CHECK` obliga a que
   fecha, usuario que recibe y condición de devolución se registren juntos.
3. **Un equipo prestado no puede prestarse otra vez, garantizado por la BD.**
   La columna generada `id_equipo_activo` vale `id_equipo` solo mientras el préstamo
   está activo (si no, `NULL`) y tiene índice `UNIQUE`. Así, dos encargados
   registrando el mismo equipo al mismo tiempo no pueden confirmar ambos préstamos.
4. **Catálogos en tablas, no en `ENUM`.** Estados, condiciones y roles son tablas
   relacionadas, lo que permite integridad referencial y consultas con nombres legibles.
5. **Validaciones de fechas** con `CHECK`: la devolución prevista es posterior al
   préstamo y la devolución real no es anterior a él.
6. **Equipo en mantenimiento.** El estado `Mantenimiento` y el campo
   `requiere_mantenimiento` de `condiciones_equipo` se aprovecharán en avances
   posteriores (trigger, procedimiento y transacciones) para impedir prestar
   equipos fuera de servicio.

## 6. Requisitos y ejecución del script

- MariaDB 10.4 o superior (mínimo 10.2.3).

Desde la raíz del repositorio:

```bash
mariadb -u TU_USUARIO -p < sql/01_estructura_ddl.sql
```

(En instalaciones antiguas el cliente se llama `mysql`.)
El script crea la base `control_prestamos`, sus tablas, relaciones y los
valores de catálogo indispensables. Puede ejecutarse varias veces en desarrollo
porque elimina las tablas previas antes de crearlas.

> En el servidor de laboratorio, donde la base de datos ya existe, se quitan las
> líneas `CREATE DATABASE` y `USE` del inicio del script.
