-- =====================================================================
-- Taller de Base de Datos - Proyecto Integrador
-- Sistema de control de préstamos de equipo tecnológico
-- Avance 1: Diseño y estructura de la base de datos (DDL)
-- Motor: MariaDB 10.4 o superior (se requiere >= 10.2.3 por las
--        columnas generadas indexables y las restricciones CHECK)
-- =====================================================================
-- NOTA: en el servidor de laboratorio la base de datos ya viene creada
-- por el docente. Ahí elimina (o comenta) las dos líneas siguientes
-- (CREATE DATABASE y USE) y selecciona tu base al importar.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS control_prestamos
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE control_prestamos;

SET NAMES utf8mb4;

-- Para poder re-ejecutar el script en un entorno de desarrollo.
-- Orden inverso a las dependencias (primero las tablas hijas).
DROP TABLE IF EXISTS prestamos;
DROP TABLE IF EXISTS equipos;
DROP TABLE IF EXISTS solicitantes;
DROP TABLE IF EXISTS usuarios;
DROP TABLE IF EXISTS categorias;
DROP TABLE IF EXISTS departamentos;
DROP TABLE IF EXISTS estados_equipo;
DROP TABLE IF EXISTS condiciones_equipo;
DROP TABLE IF EXISTS roles_app;

-- =====================================================================
-- 1. TABLAS CATÁLOGO
-- =====================================================================

-- Roles de la APLICACIÓN (quién administra y quién solo consulta).
-- Son distintos de los roles de base de datos, que se crean en el
-- script administrativo separado (entrega final).
CREATE TABLE roles_app (
    id_rol        INT UNSIGNED NOT NULL AUTO_INCREMENT,
    nombre        VARCHAR(30)  NOT NULL,
    descripcion   VARCHAR(150) NULL,
    CONSTRAINT pk_roles_app PRIMARY KEY (id_rol),
    CONSTRAINT uq_roles_app_nombre UNIQUE (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Situación del equipo dentro del servicio:
-- Disponible / Prestado / Mantenimiento (fuera de servicio) / Baja.
CREATE TABLE estados_equipo (
    id_estado     INT UNSIGNED NOT NULL AUTO_INCREMENT,
    nombre        VARCHAR(30)  NOT NULL,
    descripcion   VARCHAR(150) NULL,
    CONSTRAINT pk_estados_equipo PRIMARY KEY (id_estado),
    CONSTRAINT uq_estados_equipo_nombre UNIQUE (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Condición física del equipo (se usa en el equipo y al devolverlo).
-- requiere_mantenimiento = 1 indica que, al registrarse con esa condición,
-- el equipo debe retirarse temporalmente del servicio.
CREATE TABLE condiciones_equipo (
    id_condicion            INT UNSIGNED NOT NULL AUTO_INCREMENT,
    nombre                  VARCHAR(30)  NOT NULL,
    requiere_mantenimiento  TINYINT(1)   NOT NULL DEFAULT 0,
    CONSTRAINT pk_condiciones_equipo PRIMARY KEY (id_condicion),
    CONSTRAINT uq_condiciones_equipo_nombre UNIQUE (nombre),
    CONSTRAINT ck_condiciones_requiere CHECK (requiere_mantenimiento IN (0, 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE categorias (
    id_categoria  INT UNSIGNED NOT NULL AUTO_INCREMENT,
    nombre        VARCHAR(60)  NOT NULL,
    descripcion   VARCHAR(150) NULL,
    CONSTRAINT pk_categorias PRIMARY KEY (id_categoria),
    CONSTRAINT uq_categorias_nombre UNIQUE (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE departamentos (
    id_departamento  INT UNSIGNED NOT NULL AUTO_INCREMENT,
    nombre           VARCHAR(100) NOT NULL,
    CONSTRAINT pk_departamentos PRIMARY KEY (id_departamento),
    CONSTRAINT uq_departamentos_nombre UNIQUE (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================================
-- 2. TABLAS PRINCIPALES
-- =====================================================================

-- Usuarios que operan el sistema (encargados / consulta).
-- Nunca se guarda la contraseña en claro: solo su hash (password_hash()
-- de PHP genera cadenas de hasta 255 caracteres).
CREATE TABLE usuarios (
    id_usuario       INT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_rol           INT UNSIGNED NOT NULL,
    nombre_completo  VARCHAR(120) NOT NULL,
    nombre_usuario   VARCHAR(40)  NOT NULL,
    password_hash    VARCHAR(255) NOT NULL,
    activo           TINYINT(1)   NOT NULL DEFAULT 1,
    fecha_creacion   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_usuarios PRIMARY KEY (id_usuario),
    CONSTRAINT uq_usuarios_nombre_usuario UNIQUE (nombre_usuario),
    CONSTRAINT ck_usuarios_activo CHECK (activo IN (0, 1)),
    CONSTRAINT fk_usuarios_rol FOREIGN KEY (id_rol)
        REFERENCES roles_app (id_rol)
        ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Personas que solicitan equipo.
CREATE TABLE solicitantes (
    id_solicitante        INT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_departamento       INT UNSIGNED NOT NULL,
    nombre_completo       VARCHAR(120) NOT NULL,
    numero_institucional  VARCHAR(20)  NOT NULL,
    correo                VARCHAR(120) NULL,
    activo                TINYINT(1)   NOT NULL DEFAULT 1,
    CONSTRAINT pk_solicitantes PRIMARY KEY (id_solicitante),
    CONSTRAINT uq_solicitantes_numero UNIQUE (numero_institucional),
    CONSTRAINT ck_solicitantes_activo CHECK (activo IN (0, 1)),
    CONSTRAINT fk_solicitantes_departamento FOREIGN KEY (id_departamento)
        REFERENCES departamentos (id_departamento)
        ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Cada fila es UN equipo físico individual (cinco laptops iguales =
-- cinco filas con distinto codigo_inventario).
-- No se borran equipos: al darlos de baja se cambia su estado a 'Baja',
-- de modo que su historial de préstamos se conserva siempre.
CREATE TABLE equipos (
    id_equipo          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    codigo_inventario  VARCHAR(30)  NOT NULL,
    descripcion        VARCHAR(150) NOT NULL,
    id_categoria       INT UNSIGNED NOT NULL,
    marca              VARCHAR(60)  NOT NULL,
    modelo             VARCHAR(60)  NOT NULL,
    numero_serie       VARCHAR(60)  NULL,
    id_condicion       INT UNSIGNED NOT NULL,
    id_estado          INT UNSIGNED NOT NULL,
    fecha_alta         DATE         NOT NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT pk_equipos PRIMARY KEY (id_equipo),
    CONSTRAINT uq_equipos_codigo UNIQUE (codigo_inventario),
    CONSTRAINT fk_equipos_categoria FOREIGN KEY (id_categoria)
        REFERENCES categorias (id_categoria)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_equipos_condicion FOREIGN KEY (id_condicion)
        REFERENCES condiciones_equipo (id_condicion)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_equipos_estado FOREIGN KEY (id_estado)
        REFERENCES estados_equipo (id_estado)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    INDEX idx_equipos_estado (id_estado),
    INDEX idx_equipos_categoria (id_categoria)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Un préstamo y su devolución viven en la misma fila (relación 1 a 1).
--   * Préstamo ACTIVO  -> fecha_devolucion IS NULL
--   * Préstamo CERRADO -> fecha_devolucion, usuario que recibió y condición
--                         de devolución están todos informados.
--
-- Regla de negocio "un equipo prestado no puede prestarse de nuevo":
-- la columna generada id_equipo_activo vale id_equipo mientras el préstamo
-- está activo y NULL cuando ya fue devuelto. Al tener un índice UNIQUE,
-- la propia base de datos impide dos préstamos activos del mismo equipo,
-- incluso si dos encargados registran en el mismo segundo (Situación 1).
-- (UNIQUE admite múltiples NULL, por lo que el historial no se ve afectado.)
CREATE TABLE prestamos (
    id_prestamo                 INT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_equipo                   INT UNSIGNED NOT NULL,
    id_solicitante              INT UNSIGNED NOT NULL,
    id_usuario_entrega          INT UNSIGNED NOT NULL,
    fecha_prestamo              DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_prevista_devolucion   DATETIME     NOT NULL,
    observaciones_entrega       VARCHAR(255) NULL,
    fecha_devolucion            DATETIME     NULL,
    id_usuario_recepcion        INT UNSIGNED NULL,
    id_condicion_devolucion     INT UNSIGNED NULL,
    observaciones_devolucion    VARCHAR(255) NULL,
    id_equipo_activo            INT UNSIGNED
        GENERATED ALWAYS AS (IF(fecha_devolucion IS NULL, id_equipo, NULL)) PERSISTENT,
    CONSTRAINT pk_prestamos PRIMARY KEY (id_prestamo),
    CONSTRAINT uq_prestamos_equipo_activo UNIQUE (id_equipo_activo),
    CONSTRAINT fk_prestamos_equipo FOREIGN KEY (id_equipo)
        REFERENCES equipos (id_equipo)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_prestamos_solicitante FOREIGN KEY (id_solicitante)
        REFERENCES solicitantes (id_solicitante)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_prestamos_usuario_entrega FOREIGN KEY (id_usuario_entrega)
        REFERENCES usuarios (id_usuario)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_prestamos_usuario_recepcion FOREIGN KEY (id_usuario_recepcion)
        REFERENCES usuarios (id_usuario)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_prestamos_condicion_devolucion FOREIGN KEY (id_condicion_devolucion)
        REFERENCES condiciones_equipo (id_condicion)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    -- La devolución prevista debe ser posterior al préstamo.
    CONSTRAINT ck_prestamos_fecha_prevista
        CHECK (fecha_prevista_devolucion > fecha_prestamo),
    -- La devolución real no puede ser anterior al préstamo.
    CONSTRAINT ck_prestamos_fecha_devolucion
        CHECK (fecha_devolucion IS NULL OR fecha_devolucion >= fecha_prestamo),
    -- Los tres datos de la devolución se registran juntos o ninguno.
    CONSTRAINT ck_prestamos_devolucion_completa CHECK (
        (fecha_devolucion IS NULL
            AND id_usuario_recepcion IS NULL
            AND id_condicion_devolucion IS NULL)
        OR
        (fecha_devolucion IS NOT NULL
            AND id_usuario_recepcion IS NOT NULL
            AND id_condicion_devolucion IS NOT NULL)
    ),
    INDEX idx_prestamos_solicitante (id_solicitante),
    INDEX idx_prestamos_equipo_fecha (id_equipo, fecha_prestamo),
    -- Apoya la consulta de préstamos vencidos / activos.
    INDEX idx_prestamos_vencimiento (fecha_devolucion, fecha_prevista_devolucion)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================================
-- 3. DATOS DE CATÁLOGO INDISPENSABLES
-- Son valores fijos que el sistema necesita para operar; no son datos
-- de prueba (esos se agregarán en la entrega final).
-- =====================================================================

INSERT INTO roles_app (nombre, descripcion) VALUES
    ('administrador', 'Puede registrar y modificar equipos, solicitantes, préstamos y devoluciones'),
    ('consulta',      'Solo puede consultar la información');

INSERT INTO estados_equipo (nombre, descripcion) VALUES
    ('Disponible',    'Listo para ser prestado'),
    ('Prestado',      'Entregado a un solicitante y pendiente de devolución'),
    ('Mantenimiento', 'Fuera de servicio temporalmente; no puede prestarse'),
    ('Baja',          'Retirado del inventario activo; se conserva su historial');

INSERT INTO condiciones_equipo (nombre, requiere_mantenimiento) VALUES
    ('Bueno',   0),
    ('Regular', 0),
    ('Dañado',  1);
