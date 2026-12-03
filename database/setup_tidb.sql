-- Esquema + datos de prueba para importar en TiDB Cloud (una sola vez).
-- En el SQL Editor de TiDB: selecciona o crea la base "gestion_aulas" y ejecuta todo este archivo.

CREATE TABLE IF NOT EXISTS estudiantes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    usuario VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    qr_payload VARCHAR(255),
    activo BOOLEAN NOT NULL DEFAULT 1
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS administracion (
    id INT AUTO_INCREMENT PRIMARY KEY,
    usuario VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    activo BOOLEAN NOT NULL DEFAULT 1
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS docentes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    usuario VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    activo BOOLEAN NOT NULL DEFAULT 1
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS materias (
    id INT AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(50) NOT NULL UNIQUE,
    nombre VARCHAR(100) NOT NULL,
    descripcion TEXT,
    activo BOOLEAN NOT NULL DEFAULT 1
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS horarios_clases (
    id INT AUTO_INCREMENT PRIMARY KEY,
    administrador_id INT NULL,
    materia_id INT NOT NULL,
    docente_id INT NOT NULL,
    dia VARCHAR(20) NOT NULL,
    horario VARCHAR(50) NOT NULL,
    numero_aula VARCHAR(50) NOT NULL,
    activo BOOLEAN NOT NULL DEFAULT 1,
    CONSTRAINT fk_horario_admin FOREIGN KEY (administrador_id) REFERENCES administracion(id) ON DELETE SET NULL,
    CONSTRAINT fk_horario_materia FOREIGN KEY (materia_id) REFERENCES materias(id) ON DELETE CASCADE,
    CONSTRAINT fk_horario_docente FOREIGN KEY (docente_id) REFERENCES docentes(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS estudiante_materias (
    estudiante_id INT NOT NULL,
    materia_id INT NOT NULL,
    creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (estudiante_id, materia_id),
    CONSTRAINT fk_em_estudiante FOREIGN KEY (estudiante_id) REFERENCES estudiantes(id) ON DELETE CASCADE,
    CONSTRAINT fk_em_materia FOREIGN KEY (materia_id) REFERENCES materias(id) ON DELETE CASCADE
) ENGINE=InnoDB;

INSERT INTO administracion (usuario, password) VALUES ('admin', 'admin123');

INSERT INTO estudiantes (usuario, password, qr_payload) VALUES
 ('estudiante1', '123', 'ESTUDIANTE_2026_001'),
 ('estudiante2', '123', 'ESTUDIANTE_2026_002');

INSERT INTO docentes (usuario, password) VALUES
 ('docente1', '123'),
 ('docente2', '123');

INSERT INTO materias (codigo, nombre, descripcion) VALUES
 ('MAT101', 'Matemática I', 'Álgebra y cálculo básico'),
 ('INF201', 'Programación', 'Fundamentos de programación'),
 ('FIS110', 'Física General', 'Mecánica y termodinámica'),
 ('ING105', 'Inglés Técnico', 'Inglés aplicado a la ingeniería');

INSERT INTO horarios_clases (administrador_id, materia_id, docente_id, dia, horario, numero_aula) VALUES
 (1, 1, 1, 'Lunes',     '08:00 - 10:00', 'Nivel 2 - Aula 3'),
 (1, 2, 2, 'Martes',    '10:00 - 12:00', 'Nivel 2 - Centro de Cómputo 2'),
 (1, 3, 1, 'Miércoles', '08:00 - 10:00', 'Nivel 3 - Aula 5'),
 (1, 4, 2, 'Jueves',    '14:00 - 16:00', 'Nivel 1 - Aula A-2'),
 (1, 1, 1, 'Viernes',   '08:00 - 10:00', 'Nivel 2 - Aula 3');

INSERT INTO estudiante_materias (estudiante_id, materia_id) VALUES
 (1, 1), (1, 2), (1, 4),
 (2, 1), (2, 3);
