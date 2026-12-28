-- =====================================================================
-- МОДУЛЬ 2. БАЗИ ДАНИХ (SQL) — MySQL 8.0
-- Варіант 4: Система управління студентською діяльністю («Мій коледж»)
-- Київський фаховий коледж цифрових технологій та економіки
-- Виконав: Задоя Антон Дмитрович, група КН-41, спец. 122 «Комп'ютерні науки»
-- =====================================================================

-- ---------------------------------------------------------------------
-- ТЕМА 3. СТВОРЕННЯ СТРУКТУРИ БАЗИ ДАНИХ ТА ТАБЛИЦЬ (DDL)
-- Нормалізована схема у 3-й нормальній формі (3НФ), 11 таблиць
-- ---------------------------------------------------------------------

DROP DATABASE IF EXISTS my_college_db;
CREATE DATABASE my_college_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE my_college_db;

-- 1. Структурні підрозділи (циклові комісії)
CREATE TABLE structural_divisions (
    division_id     INT AUTO_INCREMENT PRIMARY KEY,
    name            VARCHAR(150) NOT NULL UNIQUE,
    short_name      VARCHAR(60)  NOT NULL,
    head_name       VARCHAR(120) NOT NULL,
    building_room   VARCHAR(40)  NOT NULL,
    phone           VARCHAR(25),
    email           VARCHAR(100) UNIQUE,
    description     TEXT
) ENGINE=InnoDB;

-- 2. Спеціальності (винесено окремо для дотримання 3НФ)
CREATE TABLE specialties (
    specialty_id    INT AUTO_INCREMENT PRIMARY KEY,
    code            VARCHAR(10)  NOT NULL UNIQUE,
    name            VARCHAR(160) NOT NULL,
    division_id     INT          NOT NULL,
    degree_level    VARCHAR(80)  NOT NULL DEFAULT 'Фаховий молодший бакалавр',
    CONSTRAINT fk_specialties_division
        FOREIGN KEY (division_id) REFERENCES structural_divisions(division_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 3. Викладачі
CREATE TABLE teachers (
    teacher_id      INT AUTO_INCREMENT PRIMARY KEY,
    last_name       VARCHAR(60)  NOT NULL,
    first_name      VARCHAR(60)  NOT NULL,
    middle_name     VARCHAR(60),
    position        VARCHAR(100) NOT NULL,
    academic_degree VARCHAR(100),
    email           VARCHAR(100) NOT NULL UNIQUE,
    phone           VARCHAR(25),
    division_id     INT          NOT NULL,
    hire_date       DATE         NOT NULL,
    CONSTRAINT fk_teachers_division
        FOREIGN KEY (division_id) REFERENCES structural_divisions(division_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 4. Академічні групи
CREATE TABLE academic_groups (
    group_id        INT AUTO_INCREMENT PRIMARY KEY,
    group_code      VARCHAR(20) NOT NULL UNIQUE,
    specialty_id    INT         NOT NULL,
    course_year     INT         NOT NULL CHECK (course_year BETWEEN 1 AND 4),
    curator_id      INT,
    admission_year  INT         NOT NULL CHECK (admission_year BETWEEN 2018 AND 2030),
    CONSTRAINT fk_groups_specialty
        FOREIGN KEY (specialty_id) REFERENCES specialties(specialty_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_groups_curator
        FOREIGN KEY (curator_id) REFERENCES teachers(teacher_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- 5. Студенти
CREATE TABLE students (
    student_id      INT AUTO_INCREMENT PRIMARY KEY,
    student_card_no VARCHAR(20)  NOT NULL UNIQUE,
    last_name       VARCHAR(60)  NOT NULL,
    first_name      VARCHAR(60)  NOT NULL,
    middle_name     VARCHAR(60),
    birth_date      DATE         NOT NULL,
    email           VARCHAR(100) NOT NULL UNIQUE,
    phone           VARCHAR(25),
    group_id        INT          NOT NULL,
    study_form      VARCHAR(20)  NOT NULL DEFAULT 'Денна'
                    CHECK (study_form IN ('Денна', 'Заочна')),
    status          VARCHAR(25)  NOT NULL DEFAULT 'Навчається'
                    CHECK (status IN ('Навчається', 'Академвідпустка', 'Випускник', 'Відрахований')),
    enrollment_date DATE         NOT NULL,
    CONSTRAINT fk_students_group
        FOREIGN KEY (group_id) REFERENCES academic_groups(group_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 6. Навчальні дисципліни
CREATE TABLE disciplines (
    discipline_id   INT AUTO_INCREMENT PRIMARY KEY,
    code            VARCHAR(20)  NOT NULL UNIQUE,
    name            VARCHAR(150) NOT NULL,
    credits_ects    DECIMAL(3,1) NOT NULL CHECK (credits_ects > 0),
    hours_total     INT          NOT NULL CHECK (hours_total > 0),
    semester        INT          NOT NULL CHECK (semester BETWEEN 1 AND 8),
    control_type    VARCHAR(35)  NOT NULL
                    CHECK (control_type IN ('Екзамен', 'Залік', 'Диференційований залік', 'Курсова робота')),
    division_id     INT          NOT NULL,
    CONSTRAINT fk_disciplines_division
        FOREIGN KEY (division_id) REFERENCES structural_divisions(division_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 7. Навчальні аудиторії (винесено окремо для дотримання 3НФ)
CREATE TABLE classrooms (
    classroom_id    INT AUTO_INCREMENT PRIMARY KEY,
    room_number     VARCHAR(20) NOT NULL UNIQUE,
    building        VARCHAR(60) NOT NULL,
    capacity        INT         NOT NULL CHECK (capacity > 0),
    room_type       VARCHAR(45) NOT NULL
                    CHECK (room_type IN ('Лекційна', 'Комп''ютерна лабораторія', 'Семінарська', 'Спеціалізована'))
) ENGINE=InnoDB;

-- 8. Розклад занять
CREATE TABLE schedule (
    schedule_id     INT AUTO_INCREMENT PRIMARY KEY,
    group_id        INT         NOT NULL,
    discipline_id   INT         NOT NULL,
    teacher_id      INT         NOT NULL,
    classroom_id    INT         NOT NULL,
    day_of_week     INT         NOT NULL CHECK (day_of_week BETWEEN 1 AND 6),
    lesson_number   INT         NOT NULL CHECK (lesson_number BETWEEN 1 AND 6),
    start_time      TIME        NOT NULL,
    end_time        TIME        NOT NULL,
    lesson_type     VARCHAR(25) NOT NULL
                    CHECK (lesson_type IN ('Лекція', 'Практична', 'Лабораторна', 'Консультація', 'Семінарська')),
    CONSTRAINT fk_schedule_group
        FOREIGN KEY (group_id) REFERENCES academic_groups(group_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_schedule_discipline
        FOREIGN KEY (discipline_id) REFERENCES disciplines(discipline_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_schedule_teacher
        FOREIGN KEY (teacher_id) REFERENCES teachers(teacher_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_schedule_classroom
        FOREIGN KEY (classroom_id) REFERENCES classrooms(classroom_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 9. Оцінки (академічні досягнення)
CREATE TABLE grades (
    grade_id        INT AUTO_INCREMENT PRIMARY KEY,
    student_id      INT          NOT NULL,
    discipline_id   INT          NOT NULL,
    teacher_id      INT          NOT NULL,
    score           INT          NOT NULL CHECK (score BETWEEN 0 AND 100),
    ects_grade      CHAR(2)      NOT NULL
                    CHECK (ects_grade IN ('A', 'B', 'C', 'D', 'E', 'FX', 'F')),
    grade_date      DATE         NOT NULL,
    work_type       VARCHAR(35)  NOT NULL
                    CHECK (work_type IN ('Модульний контроль', 'Лабораторна робота', 'Екзамен', 'Залік', 'Практика')),
    comment         VARCHAR(255),
    CONSTRAINT fk_grades_student
        FOREIGN KEY (student_id) REFERENCES students(student_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_grades_discipline
        FOREIGN KEY (discipline_id) REFERENCES disciplines(discipline_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_grades_teacher
        FOREIGN KEY (teacher_id) REFERENCES teachers(teacher_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 10. Навчальні матеріали
CREATE TABLE learning_materials (
    material_id     INT AUTO_INCREMENT PRIMARY KEY,
    discipline_id   INT          NOT NULL,
    teacher_id      INT          NOT NULL,
    title           VARCHAR(180) NOT NULL,
    material_type   VARCHAR(40)  NOT NULL
                    CHECK (material_type IN ('Лекція', 'Методичні рекомендації', 'Лабораторна робота', 'Презентація', 'Тест')),
    file_url        VARCHAR(255) NOT NULL,
    published_at    DATE         NOT NULL,
    downloads_count INT          NOT NULL DEFAULT 0 CHECK (downloads_count >= 0),
    CONSTRAINT fk_materials_discipline
        FOREIGN KEY (discipline_id) REFERENCES disciplines(discipline_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_materials_teacher
        FOREIGN KEY (teacher_id) REFERENCES teachers(teacher_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 11. Журнал аудиту (для роботи тригерів, Тема 14)
CREATE TABLE audit_log (
    log_id          INT AUTO_INCREMENT PRIMARY KEY,
    table_name      VARCHAR(60)  NOT NULL,
    record_id       INT          NOT NULL,
    action_type     VARCHAR(15)  NOT NULL CHECK (action_type IN ('INSERT', 'UPDATE', 'DELETE')),
    old_value       TEXT,
    new_value       TEXT,
    changed_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- ТЕМА 4. НОРМАЛІЗАЦІЯ СТРУКТУРИ (приклади DDL ALTER TABLE)
-- ---------------------------------------------------------------------
-- Додавання навчального року до розкладу без порушення 3НФ
ALTER TABLE schedule
    ADD COLUMN academic_year VARCHAR(15) NOT NULL DEFAULT '2026/2027';

-- ---------------------------------------------------------------------
-- ТЕМА 5. НАПОВНЕННЯ БАЗИ ДАНИХ ТЕСТОВИМИ ДАНИМИ (DML INSERT INTO)
-- ---------------------------------------------------------------------

INSERT INTO structural_divisions (name, short_name, head_name, building_room, phone, email, description) VALUES
('Циклова комісія комп''ютерних наук', 'ЦК КН', 'Мельник Олена Вікторівна', 'Корп. 1, ауд. 304', '+38 (044) 236-48-01', 'ck.kn@kfcte.edu.ua', 'Підготовка фахівців із комп''ютерних наук та інженерії програмного забезпечення.'),
('Циклова комісія економіки і підприємництва', 'ЦК ЕП', 'Бондаренко Ірина Василівна', 'Корп. 1, ауд. 210', '+38 (044) 236-48-02', 'ck.ep@kfcte.edu.ua', 'Фінансова аналітика, банківська справа, облік і оподаткування.'),
('Циклова комісія правових і соціальних дисциплін', 'ЦК ПСД', 'Коваленко Олексій Петрович', 'Корп. 2, ауд. 105', '+38 (044) 236-48-03', 'ck.psd@kfcte.edu.ua', 'Правознавство, юридична клініка та соціальна підтримка.'),
('Циклова комісія туристичного обслуговування і природничих дисциплін', 'ЦК ТОПД', 'Кравчук Наталія Ігорівна', 'Корп. 2, ауд. 214', '+38 (044) 236-48-04', 'ck.topd@kfcte.edu.ua', 'Туристичний бізнес, природничо-математичний блок та екологія.'),
('Циклова комісія суспільно-гуманітарних дисциплін', 'ЦК СГД', 'Ткаченко Людмила Сергіївна', 'Корп. 1, ауд. 118', '+38 (044) 236-48-05', 'ck.sgd@kfcte.edu.ua', 'Мовна підготовка, історія, філософія та комунікації.');

INSERT INTO specialties (code, name, division_id, degree_level) VALUES
('122', 'Комп''ютерні науки', 1, 'Фаховий молодший бакалавр'),
('121', 'Інженерія програмного забезпечення', 1, 'Фаховий молодший бакалавр'),
('072', 'Фінанси, банківська справа, страхування та фондовий ринок', 2, 'Фаховий молодший бакалавр'),
('071', 'Облік і оподаткування', 2, 'Фаховий молодший бакалавр'),
('081', 'Право', 3, 'Фаховий молодший бакалавр'),
('242', 'Туризм і рекреація', 4, 'Фаховий молодший бакалавр');

INSERT INTO teachers (last_name, first_name, middle_name, position, academic_degree, email, phone, division_id, hire_date) VALUES
('Мельник', 'Олена', 'Вікторівна', 'Голова ЦК комп''ютерних наук', 'Викладач вищої категорії', 'o.melnyk@kfcte.edu.ua', '+38 (067) 101-12-01', 1, '2016-09-01'),
('Литвиненко', 'Сергій', 'Андрійович', 'Викладач вебтехнологій та БД', 'Старший викладач', 's.lytvynenko@kfcte.edu.ua', '+38 (067) 101-12-02', 1, '2019-09-01'),
('Петренко', 'Дмитро', 'Володимирович', 'Викладач програмування', 'Канд. техн. наук', 'd.petrenko@kfcte.edu.ua', '+38 (067) 101-12-03', 1, '2018-02-15'),
('Бондаренко', 'Ірина', 'Василівна', 'Голова ЦК економіки', 'Викладач вищої категорії', 'i.bondarenko@kfcte.edu.ua', '+38 (067) 101-12-04', 2, '2014-09-01'),
('Савченко', 'Марина', 'Олегівна', 'Викладач бухгалтерського обліку', 'Старший викладач', 'm.savchenko@kfcte.edu.ua', '+38 (067) 101-12-05', 2, '2020-09-01'),
('Коваленко', 'Олексій', 'Петрович', 'Голова ЦК правових дисциплін', 'Канд. юрид. наук', 'o.kovalenko@kfcte.edu.ua', '+38 (067) 101-12-06', 3, '2015-09-01'),
('Кравчук', 'Наталія', 'Ігорівна', 'Голова ЦК туризму', 'Викладач першої категорії', 'n.kravchuk@kfcte.edu.ua', '+38 (067) 101-12-07', 4, '2017-09-01'),
('Ткаченко', 'Людмила', 'Сергіївна', 'Викладач англійської мови', 'Викладач вищої категорії', 'l.tkachenko@kfcte.edu.ua', '+38 (067) 101-12-08', 5, '2013-09-01');

INSERT INTO academic_groups (group_code, specialty_id, course_year, curator_id, admission_year) VALUES
('КН-41', 1, 4, 1, 2023),
('КН-31', 1, 3, 2, 2024),
('ІПЗ-41', 2, 4, 3, 2023),
('ФБС-31', 3, 3, 4, 2024),
('ОБ-21', 4, 2, 5, 2025),
('ПР-41', 5, 4, 6, 2023);

INSERT INTO students (student_card_no, last_name, first_name, middle_name, birth_date, email, phone, group_id, study_form, status, enrollment_date) VALUES
('КН23-0041', 'Задоя', 'Антон', 'Дмитрович', '2007-05-14', 'a.zadoya@student.kfcte.edu.ua', '+38 (095) 201-04-01', 1, 'Денна', 'Навчається', '2023-09-01'),
('КН23-0042', 'Ахременко', 'Михайло', 'Володимирович', '2007-08-22', 'm.akhremenko@student.kfcte.edu.ua', '+38 (095) 201-04-02', 1, 'Денна', 'Навчається', '2023-09-01'),
('КН23-0043', 'Галус', 'Руслан', 'Русланович', '2007-02-11', 'r.halus@student.kfcte.edu.ua', '+38 (095) 201-04-03', 1, 'Денна', 'Навчається', '2023-09-01'),
('КН23-0044', 'Голутва', 'Тимур', 'Максимович', '2007-11-03', 't.holutva@student.kfcte.edu.ua', '+38 (095) 201-04-04', 1, 'Денна', 'Навчається', '2023-09-01'),
('КН24-0031', 'Ліворук', 'Данило', 'Олексійович', '2008-03-19', 'd.livoruk@student.kfcte.edu.ua', '+38 (095) 201-04-05', 2, 'Денна', 'Навчається', '2024-09-01'),
('КН24-0032', 'Коршенюк', 'Ксенія', 'Павлівна', '2008-07-07', 'k.korsheniuk@student.kfcte.edu.ua', '+38 (095) 201-04-06', 2, 'Денна', 'Навчається', '2024-09-01'),
('ІПЗ23-0011', 'Макаренко', 'Максим', 'Вікторович', '2007-09-29', 'm.makarenko@student.kfcte.edu.ua', '+38 (095) 201-04-07', 3, 'Денна', 'Навчається', '2023-09-01'),
('ІПЗ23-0012', 'Петренко', 'Максим', 'Олегович', '2007-01-15', 'm.petrenko@student.kfcte.edu.ua', '+38 (095) 201-04-08', 3, 'Денна', 'Навчається', '2023-09-01'),
('ФБС24-0021', 'Соловей', 'Єкатерина', 'Андріївна', '2008-06-12', 'ye.solovei@student.kfcte.edu.ua', '+38 (095) 201-04-09', 4, 'Денна', 'Навчається', '2024-09-01'),
('ФБС24-0022', 'Козакевич', 'Віктор', 'Юрійович', '2008-10-05', 'v.kozakievych@student.kfcte.edu.ua', '+38 (095) 201-04-10', 4, 'Заочна', 'Навчається', '2024-09-01'),
('ОБ25-0015', 'Польовий', 'Артем', 'Ігорович', '2009-04-21', 'a.poliovyi@student.kfcte.edu.ua', '+38 (095) 201-04-11', 5, 'Денна', 'Навчається', '2025-09-01'),
('ПР23-0008', 'Кравченко', 'Олександр', 'Валентинович', '2007-12-01', 'o.kravchenko@student.kfcte.edu.ua', '+38 (095) 201-04-12', 6, 'Денна', 'Навчається', '2023-09-01');

INSERT INTO disciplines (code, name, credits_ects, hours_total, semester, control_type, division_id) VALUES
('IT-401', 'Веб-технології та веб-дизайн', 5.0, 150, 7, 'Екзамен', 1),
('IT-402', 'Бази даних та SQL', 5.0, 150, 7, 'Екзамен', 1),
('IT-403', 'Проєктування автоматизованих систем', 4.5, 135, 7, 'Диференційований залік', 1),
('IT-301', 'Об''єктно-орієнтоване програмування', 5.0, 150, 5, 'Курсова робота', 1),
('IT-404', 'Операційні системи та мережі', 4.0, 120, 7, 'Залік', 1),
('EC-301', 'Фінансова аналітика та банківська справа', 4.5, 135, 5, 'Екзамен', 2),
('EC-201', 'Бухгалтерський облік і аудит', 4.0, 120, 3, 'Екзамен', 2),
('LW-401', 'Господарське та трудове право', 4.5, 135, 7, 'Екзамен', 3),
('LW-402', 'Юридична клініка (практикум)', 3.0, 90, 7, 'Залік', 3),
('HM-301', 'Англійська мова за професійним спрямуванням', 3.5, 105, 5, 'Диференційований залік', 5);

INSERT INTO classrooms (room_number, building, capacity, room_type) VALUES
('301', 'Корпус 1', 28, 'Комп''ютерна лабораторія'),
('302', 'Корпус 1', 24, 'Комп''ютерна лабораторія'),
('304', 'Корпус 1', 18, 'Комп''ютерна лабораторія'),
('210', 'Корпус 1', 35, 'Лекційна'),
('118', 'Корпус 1', 26, 'Семінарська'),
('105', 'Корпус 2', 32, 'Спеціалізована'),
('214', 'Корпус 2', 30, 'Лекційна'),
('201', 'Корпус 1', 60, 'Лекційна');

INSERT INTO schedule (group_id, discipline_id, teacher_id, classroom_id, day_of_week, lesson_number, start_time, end_time, lesson_type) VALUES
(1, 1, 2, 1, 1, 1, '08:30:00', '09:50:00', 'Лабораторна'),
(1, 2, 1, 2, 1, 2, '10:05:00', '11:25:00', 'Лекція'),
(1, 3, 1, 3, 2, 1, '08:30:00', '09:50:00', 'Практична'),
(1, 5, 3, 1, 2, 2, '10:05:00', '11:25:00', 'Лабораторна'),
(1, 10, 8, 5, 3, 3, '11:55:00', '13:15:00', 'Практична'),
(1, 2, 1, 2, 4, 2, '10:05:00', '11:25:00', 'Лабораторна'),
(2, 4, 3, 1, 1, 3, '11:55:00', '13:15:00', 'Лабораторна'),
(2, 1, 2, 2, 3, 1, '08:30:00', '09:50:00', 'Лекція'),
(3, 3, 1, 3, 4, 1, '08:30:00', '09:50:00', 'Лекція'),
(4, 6, 4, 4, 2, 1, '08:30:00', '09:50:00', 'Лекція'),
(5, 7, 5, 4, 3, 2, '10:05:00', '11:25:00', 'Практична'),
(6, 8, 6, 6, 5, 1, '08:30:00', '09:50:00', 'Семінарська');

INSERT INTO grades (student_id, discipline_id, teacher_id, score, ects_grade, grade_date, work_type, comment) VALUES
(1, 1, 2, 96, 'A', '2026-12-10', 'Екзамен', 'Відмінний адаптивний веб-проєкт'),
(1, 2, 1, 94, 'A', '2026-12-12', 'Екзамен', 'Нормалізована БД у 3НФ та тригери'),
(1, 3, 1, 92, 'A', '2026-12-14', 'Практика', 'Повний пакет UML та ТЗ'),
(1, 10, 8, 88, 'B', '2026-12-09', 'Модульний контроль', 'Впевнена технічна лексика'),
(2, 1, 2, 85, 'B', '2026-12-10', 'Екзамен', 'Добре структурована верстка'),
(2, 2, 1, 79, 'C', '2026-12-12', 'Екзамен', 'Потрібно допрацювати підзапити'),
(2, 3, 1, 83, 'B', '2026-12-14', 'Практика', 'Коректна BPMN-діаграма'),
(3, 1, 2, 91, 'A', '2026-12-10', 'Екзамен', 'Якісна JS-валідація форм'),
(3, 2, 1, 87, 'B', '2026-12-12', 'Екзамен', 'Хороші запити з JOIN'),
(4, 1, 2, 74, 'C', '2026-12-10', 'Екзамен', 'Базова адаптивність'),
(4, 2, 1, 68, 'D', '2026-12-12', 'Екзамен', 'Зараховано після захисту'),
(5, 4, 3, 90, 'A', '2026-12-08', 'Лабораторна робота', 'Чиста ООП-архітектура'),
(6, 4, 3, 86, 'B', '2026-12-08', 'Лабораторна робота', 'Повна реалізація класів'),
(7, 3, 1, 89, 'B', '2026-12-11', 'Модульний контроль', 'Добре описані вимоги'),
(8, 3, 1, 77, 'C', '2026-12-11', 'Модульний контроль', 'Незначні помилки у Use Case'),
(9, 6, 4, 93, 'A', '2026-12-13', 'Екзамен', 'Глибокий фінансовий аналіз'),
(11, 7, 5, 81, 'B', '2026-12-13', 'Екзамен', 'Правильно складений баланс'),
(12, 8, 6, 95, 'A', '2026-12-15', 'Екзамен', 'Зразковий кейс-аналіз');

INSERT INTO learning_materials (discipline_id, teacher_id, title, material_type, file_url, published_at, downloads_count) VALUES
(1, 2, 'Семантична розмітка HTML5 та адаптивні сітки CSS Grid', 'Лекція', '/materials/html5-css-grid.pdf', '2026-09-12', 142),
(1, 2, 'Робота з DOM, подіями та валідацією форм у JavaScript', 'Лабораторна робота', '/materials/js-dom-forms.pdf', '2026-10-05', 118),
(2, 1, 'Нормалізація реляційних баз даних: 1НФ, 2НФ, 3НФ', 'Презентація', '/materials/db-normalization-3nf.pdf', '2026-09-20', 165),
(2, 1, 'Методичні вказівки до SQL-запитів JOIN, GROUP BY, VIEW', 'Методичні рекомендації', '/materials/sql-joins-views.pdf', '2026-10-18', 204),
(3, 1, 'Моделювання бізнес-процесів у нотаціях BPMN 2.0 та DFD', 'Лекція', '/materials/bpmn-dfd-guide.pdf', '2026-09-15', 131),
(3, 1, 'Шаблон Технічного завдання на розробку АС', 'Методичні рекомендації', '/materials/tz-template.docx', '2026-11-02', 178),
(4, 3, 'Принципи SOLID та патерни проєктування', 'Презентація', '/materials/oop-solid.pdf', '2026-10-11', 96),
(6, 4, 'Практикум із фінансового аналізу підприємств', 'Лабораторна робота', '/materials/finance-practice.pdf', '2026-10-25', 84),
(8, 6, 'Збірник ситуаційних задач із трудового права', 'Тест', '/materials/law-cases.pdf', '2026-11-10', 73),
(10, 8, 'IT English: Vocabulary for Software Developers', 'Методичні рекомендації', '/materials/it-english.pdf', '2026-09-28', 152);

-- ---------------------------------------------------------------------
-- ТЕМА 6. ПРОСТІ ВИБІРКОВІ ЗАПИТИ (SELECT, WHERE, ORDER BY, AND/OR/NOT)
-- ---------------------------------------------------------------------

-- 6.1 Активні студенти денної форми навчання, впорядковані за прізвищем
SELECT student_card_no, last_name, first_name, study_form, status
FROM students
WHERE study_form = 'Денна' AND status = 'Навчається'
ORDER BY last_name ASC;

-- 6.2 Дисципліни ЦК КН із кредитами >= 4.5 або типом контролю 'Екзамен'
SELECT code, name, credits_ects, hours_total, control_type
FROM disciplines
WHERE division_id = 1 AND (credits_ects >= 4.5 OR control_type = 'Екзамен')
ORDER BY credits_ects DESC, name ASC;

-- 6.3 Усі аудиторії, які НЕ є лекційними
SELECT room_number, building, capacity, room_type
FROM classrooms
WHERE NOT (room_type = 'Лекційна')
ORDER BY capacity DESC;

-- ---------------------------------------------------------------------
-- ТЕМА 7. СКЛАДНІ ВИБІРКИ (LIKE, BETWEEN, IN, вкладені умови)
-- ---------------------------------------------------------------------

-- 7.1 Пошук навчальних матеріалів за шаблоном (LIKE)
SELECT title, material_type, downloads_count
FROM learning_materials
WHERE title LIKE '%SQL%' OR title LIKE '%HTML5%' OR title LIKE '%BPMN%'
ORDER BY downloads_count DESC;

-- 7.2 Оцінки у діапазоні від 85 до 100 балів (BETWEEN)
SELECT student_id, discipline_id, score, ects_grade, grade_date
FROM grades
WHERE score BETWEEN 85 AND 100
ORDER BY score DESC;

-- 7.3 Студенти спеціальностей IT-напряму (IN)
SELECT student_card_no, last_name, first_name, group_id
FROM students
WHERE group_id IN (1, 2, 3)
ORDER BY group_id, last_name;

-- 7.4 Вкладені логічні умови: високобальні екзамени та практики грудня 2026
SELECT grade_id, student_id, score, work_type, grade_date
FROM grades
WHERE (work_type IN ('Екзамен', 'Практика') AND score >= 90)
   OR (work_type = 'Модульний контроль' AND score BETWEEN 85 AND 95);

-- ---------------------------------------------------------------------
-- ТЕМА 8. ОБ'ЄДНАННЯ ТАБЛИЦЬ (INNER JOIN, LEFT JOIN, RIGHT JOIN)
-- ---------------------------------------------------------------------

-- 8.1 INNER JOIN: студенти та їхні академічні групи + спеціальності
SELECT s.student_card_no,
       CONCAT(s.last_name, ' ', s.first_name) AS student_name,
       g.group_code,
       sp.code AS specialty_code,
       sp.name AS specialty_name
FROM students AS s
INNER JOIN academic_groups AS g ON s.group_id = g.group_id
INNER JOIN specialties AS sp ON g.specialty_id = sp.specialty_id
ORDER BY g.group_code, s.last_name;

-- 8.2 LEFT JOIN: усі студенти та кількість їхніх оцінок (включно з тими, у кого 0)
SELECT s.student_card_no,
       CONCAT(s.last_name, ' ', s.first_name) AS student_name,
       COUNT(gr.grade_id) AS grades_count,
       ROUND(AVG(gr.score), 2) AS avg_score
FROM students AS s
LEFT JOIN grades AS gr ON s.student_id = gr.student_id
GROUP BY s.student_id, s.student_card_no, s.last_name, s.first_name
ORDER BY grades_count DESC, s.last_name;

-- 8.3 RIGHT JOIN: усі аудиторії та заплановані в них заняття
SELECT c.room_number,
       c.building,
       c.room_type,
       COALESCE(sc.lesson_type, 'Вільна аудиторія') AS scheduled_type,
       sc.day_of_week
FROM schedule AS sc
RIGHT JOIN classrooms AS c ON sc.classroom_id = c.classroom_id
ORDER BY c.room_number;

-- 8.4 Багатотабличний JOIN (4+ таблиць): повний розклад групи КН-41
SELECT CASE sc.day_of_week
           WHEN 1 THEN 'Понеділок' WHEN 2 THEN 'Вівторок' WHEN 3 THEN 'Середа'
           WHEN 4 THEN 'Четвер' WHEN 5 THEN 'П''ятниця' ELSE 'Субота'
       END AS day_name,
       sc.lesson_number,
       TIME_FORMAT(sc.start_time, '%H:%i') AS start_t,
       d.name AS discipline,
       sc.lesson_type,
       CONCAT(t.last_name, ' ', LEFT(t.first_name, 1), '.') AS teacher,
       CONCAT(c.building, ', ауд. ', c.room_number) AS room
FROM schedule AS sc
INNER JOIN academic_groups AS g ON sc.group_id = g.group_id
INNER JOIN disciplines AS d ON sc.discipline_id = d.discipline_id
INNER JOIN teachers AS t ON sc.teacher_id = t.teacher_id
INNER JOIN classrooms AS c ON sc.classroom_id = c.classroom_id
WHERE g.group_code = 'КН-41'
ORDER BY sc.day_of_week, sc.lesson_number;

-- ---------------------------------------------------------------------
-- ТЕМА 9. ГРУПУВАННЯ ТА АГРЕГАТНІ ФУНКЦІЇ (GROUP BY, HAVING)
-- ---------------------------------------------------------------------

-- 9.1 Аналітика успішності по дисциплінах
SELECT d.code,
       d.name AS discipline_name,
       COUNT(gr.grade_id) AS total_grades,
       MIN(gr.score) AS min_score,
       MAX(gr.score) AS max_score,
       ROUND(AVG(gr.score), 2) AS avg_score
FROM disciplines AS d
INNER JOIN grades AS gr ON d.discipline_id = gr.discipline_id
GROUP BY d.discipline_id, d.code, d.name
HAVING COUNT(gr.grade_id) >= 2
ORDER BY avg_score DESC;

-- 9.2 Навантаження циклових комісій (кількість дисциплін і сумарні години)
SELECT sd.short_name,
       COUNT(d.discipline_id) AS disciplines_count,
       SUM(d.hours_total) AS total_hours,
       SUM(d.credits_ects) AS total_ects
FROM structural_divisions AS sd
LEFT JOIN disciplines AS d ON sd.division_id = d.division_id
GROUP BY sd.division_id, sd.short_name
HAVING SUM(d.hours_total) IS NOT NULL
ORDER BY total_hours DESC;

-- 9.3 Популярність типів навчальних матеріалів
SELECT material_type,
       COUNT(*) AS materials_count,
       SUM(downloads_count) AS total_downloads,
       ROUND(AVG(downloads_count), 1) AS avg_downloads
FROM learning_materials
GROUP BY material_type
ORDER BY total_downloads DESC;

-- ---------------------------------------------------------------------
-- ТЕМА 10. МОДИФІКАЦІЯ ТА ВИДАЛЕННЯ ДАНИХ (UPDATE, DELETE, ALTER)
-- ---------------------------------------------------------------------

-- Оновлення кількості завантажень матеріалу
UPDATE learning_materials
SET downloads_count = downloads_count + 15
WHERE material_id = 4;

-- Коригування коментаря до оцінки
UPDATE grades
SET comment = 'Зараховано після успішного захисту SQL-скрипту'
WHERE grade_id = 11;

-- Видалення тестового запису (безпечно через конкретну умову WHERE)
INSERT INTO learning_materials (discipline_id, teacher_id, title, material_type, file_url, published_at, downloads_count)
VALUES (1, 2, 'Тимчасова чернетка лекції', 'Лекція', '/materials/draft.pdf', '2026-12-20', 0);

DELETE FROM learning_materials
WHERE title = 'Тимчасова чернетка лекції';

-- Перевірка результату
SELECT material_id, title, downloads_count
FROM learning_materials
ORDER BY downloads_count DESC
LIMIT 5;

-- ---------------------------------------------------------------------
-- ТЕМА 11. СТВОРЕННЯ ПРЕДСТАВЛЕНЬ (CREATE VIEW)
-- ---------------------------------------------------------------------

CREATE OR REPLACE VIEW v_student_gpa AS
SELECT s.student_id,
       s.student_card_no,
       CONCAT(s.last_name, ' ', s.first_name, COALESCE(CONCAT(' ', s.middle_name), '')) AS full_name,
       g.group_code,
       sp.code AS specialty_code,
       COUNT(gr.grade_id) AS grades_count,
       ROUND(AVG(gr.score), 2) AS avg_score,
       CASE
           WHEN AVG(gr.score) >= 90 THEN 'Відмінник'
           WHEN AVG(gr.score) >= 75 THEN 'Хорошист'
           ELSE 'Задовільно'
       END AS performance_tier
FROM students AS s
INNER JOIN academic_groups AS g ON s.group_id = g.group_id
INNER JOIN specialties AS sp ON g.specialty_id = sp.specialty_id
LEFT JOIN grades AS gr ON s.student_id = gr.student_id
GROUP BY s.student_id, s.student_card_no, s.last_name, s.first_name, s.middle_name, g.group_code, sp.code;

CREATE OR REPLACE VIEW v_group_schedule AS
SELECT g.group_code,
       sc.day_of_week,
       sc.lesson_number,
       sc.start_time,
       sc.end_time,
       d.name AS discipline_name,
       sc.lesson_type,
       CONCAT(t.last_name, ' ', t.first_name) AS teacher_name,
       CONCAT(c.building, ', ауд. ', c.room_number) AS room
FROM schedule AS sc
INNER JOIN academic_groups AS g ON sc.group_id = g.group_id
INNER JOIN disciplines AS d ON sc.discipline_id = d.discipline_id
INNER JOIN teachers AS t ON sc.teacher_id = t.teacher_id
INNER JOIN classrooms AS c ON sc.classroom_id = c.classroom_id;

-- Вибірка з представлень
SELECT * FROM v_student_gpa ORDER BY avg_score DESC;
SELECT * FROM v_group_schedule WHERE group_code = 'КН-41' ORDER BY day_of_week, lesson_number;

-- ---------------------------------------------------------------------
-- ТЕМА 12. ПІДЗАПИТИ (SUBQUERIES: WHERE, SELECT, FROM)
-- ---------------------------------------------------------------------

-- 12.1 Підзапит у WHERE: студенти, які мають оцінку вище середньої по коледжу
SELECT DISTINCT s.student_card_no,
       CONCAT(s.last_name, ' ', s.first_name) AS student_name,
       gr.score,
       d.name AS discipline
FROM students AS s
INNER JOIN grades AS gr ON s.student_id = gr.student_id
INNER JOIN disciplines AS d ON gr.discipline_id = d.discipline_id
WHERE gr.score > (SELECT AVG(score) FROM grades)
ORDER BY gr.score DESC;

-- 12.2 Підзапит у SELECT: порівняння середнього балу студента із середнім по БД
SELECT s.student_card_no,
       s.last_name,
       (SELECT ROUND(AVG(g1.score), 2) FROM grades g1 WHERE g1.student_id = s.student_id) AS student_avg,
       (SELECT ROUND(AVG(g2.score), 2) FROM grades g2) AS college_avg
FROM students AS s
WHERE EXISTS (SELECT 1 FROM grades g3 WHERE g3.student_id = s.student_id)
ORDER BY student_avg DESC;

-- 12.3 Підзапит у FROM (похідна таблиця): групи з найвищим середнім балом
SELECT sub.group_code, sub.grades_total, sub.group_avg
FROM (
    SELECT g.group_code,
           COUNT(gr.grade_id) AS grades_total,
           ROUND(AVG(gr.score), 2) AS group_avg
    FROM academic_groups AS g
    INNER JOIN students AS s ON g.group_id = s.group_id
    INNER JOIN grades AS gr ON s.student_id = gr.student_id
    GROUP BY g.group_id, g.group_code
) AS sub
WHERE sub.group_avg >= 82
ORDER BY sub.group_avg DESC;

-- ---------------------------------------------------------------------
-- ТЕМА 13. ІНДЕКСИ ТА ЦІЛІСНІСТЬ ДАНИХ (CREATE INDEX, CONSTRAINTS)
-- ---------------------------------------------------------------------

CREATE INDEX idx_students_group ON students(group_id);
CREATE INDEX idx_students_lastname ON students(last_name);
CREATE INDEX idx_grades_student_discipline ON grades(student_id, discipline_id);
CREATE INDEX idx_schedule_group_day ON schedule(group_id, day_of_week, lesson_number);

-- Негативні тести обмежень цілісності (викликають помилку СУБД):
-- 1) Порушення CHECK (score BETWEEN 0 AND 100):
--    INSERT INTO grades (student_id, discipline_id, teacher_id, score, ects_grade, grade_date, work_type)
--    VALUES (1, 1, 2, 150, 'A', '2026-12-20', 'Екзамен');
-- 2) Порушення UNIQUE (student_card_no):
--    INSERT INTO students (student_card_no, last_name, first_name, birth_date, email, group_id, enrollment_date)
--    VALUES ('КН23-0041', 'Тест', 'Студент', '2007-01-01', 'dup@student.kfcte.edu.ua', 1, '2023-09-01');

-- ---------------------------------------------------------------------
-- ТЕМА 14. ТРИГЕРИ (AFTER INSERT, AFTER UPDATE)
-- ---------------------------------------------------------------------

DELIMITER $$

CREATE TRIGGER trg_grades_after_insert
AFTER INSERT ON grades
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value)
    VALUES (
        'grades',
        NEW.grade_id,
        'INSERT',
        NULL,
        CONCAT('student_id=', NEW.student_id, '; discipline_id=', NEW.discipline_id,
               '; score=', NEW.score, '; ects=', NEW.ects_grade)
    );
END$$

CREATE TRIGGER trg_grades_after_update
AFTER UPDATE ON grades
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value)
    VALUES (
        'grades',
        NEW.grade_id,
        'UPDATE',
        CONCAT('score=', OLD.score, '; ects=', OLD.ects_grade),
        CONCAT('score=', NEW.score, '; ects=', NEW.ects_grade)
    );
END$$

DELIMITER ;

-- Тестування тригерів:
INSERT INTO grades (student_id, discipline_id, teacher_id, score, ects_grade, grade_date, work_type, comment)
VALUES (1, 5, 3, 91, 'A', '2026-12-18', 'Залік', 'Успішне налаштування мережі');

UPDATE grades
SET score = 95, ects_grade = 'A', comment = 'Підвищено після захисту додаткового завдання'
WHERE student_id = 1 AND discipline_id = 5;

-- Перевірка журналу аудиту
SELECT * FROM audit_log ORDER BY log_id DESC;
