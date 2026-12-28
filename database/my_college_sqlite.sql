-- =====================================================================
-- МОДУЛЬ 2. БАЗИ ДАНИХ — SQLite 3 (виконувана версія для локальної перевірки)
-- Варіант 4: Система управління студентською діяльністю («Мій коледж»)
-- =====================================================================

PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS audit_log;
DROP TABLE IF EXISTS learning_materials;
DROP TABLE IF EXISTS grades;
DROP TABLE IF EXISTS schedule;
DROP TABLE IF EXISTS classrooms;
DROP TABLE IF EXISTS disciplines;
DROP TABLE IF EXISTS students;
DROP TABLE IF EXISTS academic_groups;
DROP TABLE IF EXISTS teachers;
DROP TABLE IF EXISTS specialties;
DROP TABLE IF EXISTS structural_divisions;

CREATE TABLE structural_divisions (
    division_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    name            TEXT NOT NULL UNIQUE,
    short_name      TEXT NOT NULL,
    head_name       TEXT NOT NULL,
    building_room   TEXT NOT NULL,
    phone           TEXT,
    email           TEXT UNIQUE,
    description     TEXT
);

CREATE TABLE specialties (
    specialty_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    code            TEXT NOT NULL UNIQUE,
    name            TEXT NOT NULL,
    division_id     INTEGER NOT NULL,
    degree_level    TEXT NOT NULL DEFAULT 'Фаховий молодший бакалавр',
    FOREIGN KEY (division_id) REFERENCES structural_divisions(division_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE teachers (
    teacher_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    last_name       TEXT NOT NULL,
    first_name      TEXT NOT NULL,
    middle_name     TEXT,
    position        TEXT NOT NULL,
    academic_degree TEXT,
    email           TEXT NOT NULL UNIQUE,
    phone           TEXT,
    division_id     INTEGER NOT NULL,
    hire_date       TEXT NOT NULL,
    FOREIGN KEY (division_id) REFERENCES structural_divisions(division_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE academic_groups (
    group_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    group_code      TEXT NOT NULL UNIQUE,
    specialty_id    INTEGER NOT NULL,
    course_year     INTEGER NOT NULL CHECK (course_year BETWEEN 1 AND 4),
    curator_id      INTEGER,
    admission_year  INTEGER NOT NULL CHECK (admission_year BETWEEN 2018 AND 2030),
    FOREIGN KEY (specialty_id) REFERENCES specialties(specialty_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (curator_id) REFERENCES teachers(teacher_id)
        ON UPDATE CASCADE ON DELETE SET NULL
);

CREATE TABLE students (
    student_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    student_card_no TEXT NOT NULL UNIQUE,
    last_name       TEXT NOT NULL,
    first_name      TEXT NOT NULL,
    middle_name     TEXT,
    birth_date      TEXT NOT NULL,
    email           TEXT NOT NULL UNIQUE,
    phone           TEXT,
    group_id        INTEGER NOT NULL,
    study_form      TEXT NOT NULL DEFAULT 'Денна' CHECK (study_form IN ('Денна', 'Заочна')),
    status          TEXT NOT NULL DEFAULT 'Навчається' CHECK (status IN ('Навчається', 'Академвідпустка', 'Випускник', 'Відрахований')),
    enrollment_date TEXT NOT NULL,
    FOREIGN KEY (group_id) REFERENCES academic_groups(group_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE disciplines (
    discipline_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    code            TEXT NOT NULL UNIQUE,
    name            TEXT NOT NULL,
    credits_ects    REAL NOT NULL CHECK (credits_ects > 0),
    hours_total     INTEGER NOT NULL CHECK (hours_total > 0),
    semester        INTEGER NOT NULL CHECK (semester BETWEEN 1 AND 8),
    control_type    TEXT NOT NULL CHECK (control_type IN ('Екзамен', 'Залік', 'Диференційований залік', 'Курсова робота')),
    division_id     INTEGER NOT NULL,
    FOREIGN KEY (division_id) REFERENCES structural_divisions(division_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE classrooms (
    classroom_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    room_number     TEXT NOT NULL UNIQUE,
    building        TEXT NOT NULL,
    capacity        INTEGER NOT NULL CHECK (capacity > 0),
    room_type       TEXT NOT NULL CHECK (room_type IN ('Лекційна', 'Комп''ютерна лабораторія', 'Семінарська', 'Спеціалізована'))
);

CREATE TABLE schedule (
    schedule_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    group_id        INTEGER NOT NULL,
    discipline_id   INTEGER NOT NULL,
    teacher_id      INTEGER NOT NULL,
    classroom_id    INTEGER NOT NULL,
    day_of_week     INTEGER NOT NULL CHECK (day_of_week BETWEEN 1 AND 6),
    lesson_number   INTEGER NOT NULL CHECK (lesson_number BETWEEN 1 AND 6),
    start_time      TEXT NOT NULL,
    end_time        TEXT NOT NULL,
    lesson_type     TEXT NOT NULL CHECK (lesson_type IN ('Лекція', 'Практична', 'Лабораторна', 'Консультація', 'Семінарська')),
    FOREIGN KEY (group_id) REFERENCES academic_groups(group_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (discipline_id) REFERENCES disciplines(discipline_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (teacher_id) REFERENCES teachers(teacher_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (classroom_id) REFERENCES classrooms(classroom_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE grades (
    grade_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    student_id      INTEGER NOT NULL,
    discipline_id   INTEGER NOT NULL,
    teacher_id      INTEGER NOT NULL,
    score           INTEGER NOT NULL CHECK (score BETWEEN 0 AND 100),
    ects_grade      TEXT NOT NULL CHECK (ects_grade IN ('A', 'B', 'C', 'D', 'E', 'FX', 'F')),
    grade_date      TEXT NOT NULL,
    work_type       TEXT NOT NULL CHECK (work_type IN ('Модульний контроль', 'Лабораторна робота', 'Екзамен', 'Залік', 'Практика')),
    comment         TEXT,
    FOREIGN KEY (student_id) REFERENCES students(student_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (discipline_id) REFERENCES disciplines(discipline_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (teacher_id) REFERENCES teachers(teacher_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE learning_materials (
    material_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    discipline_id   INTEGER NOT NULL,
    teacher_id      INTEGER NOT NULL,
    title           TEXT NOT NULL,
    material_type   TEXT NOT NULL CHECK (material_type IN ('Лекція', 'Методичні рекомендації', 'Лабораторна робота', 'Презентація', 'Тест')),
    file_url        TEXT NOT NULL,
    published_at    TEXT NOT NULL,
    downloads_count INTEGER NOT NULL DEFAULT 0 CHECK (downloads_count >= 0),
    FOREIGN KEY (discipline_id) REFERENCES disciplines(discipline_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (teacher_id) REFERENCES teachers(teacher_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE audit_log (
    log_id          INTEGER PRIMARY KEY AUTOINCREMENT,
    table_name      TEXT NOT NULL,
    record_id       INTEGER NOT NULL,
    action_type     TEXT NOT NULL CHECK (action_type IN ('INSERT', 'UPDATE', 'DELETE')),
    old_value       TEXT,
    new_value       TEXT,
    changed_at      TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
);

-- Тема 4: ALTER TABLE
ALTER TABLE schedule ADD COLUMN academic_year TEXT NOT NULL DEFAULT '2026/2027';

-- Тема 5: INSERT INTO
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
(1, 1, 2, 1, 1, 1, '08:30', '09:50', 'Лабораторна'),
(1, 2, 1, 2, 1, 2, '10:05', '11:25', 'Лекція'),
(1, 3, 1, 3, 2, 1, '08:30', '09:50', 'Практична'),
(1, 5, 3, 1, 2, 2, '10:05', '11:25', 'Лабораторна'),
(1, 10, 8, 5, 3, 3, '11:55', '13:15', 'Практична'),
(1, 2, 1, 2, 4, 2, '10:05', '11:25', 'Лабораторна'),
(2, 4, 3, 1, 1, 3, '11:55', '13:15', 'Лабораторна'),
(2, 1, 2, 2, 3, 1, '08:30', '09:50', 'Лекція'),
(3, 3, 1, 3, 4, 1, '08:30', '09:50', 'Лекція'),
(4, 6, 4, 4, 2, 1, '08:30', '09:50', 'Лекція'),
(5, 7, 5, 4, 3, 2, '10:05', '11:25', 'Практична'),
(6, 8, 6, 6, 5, 1, '08:30', '09:50', 'Семінарська');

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

-- Тема 11: VIEW
DROP VIEW IF EXISTS v_student_gpa;
CREATE VIEW v_student_gpa AS
SELECT s.student_id,
       s.student_card_no,
       s.last_name || ' ' || s.first_name || COALESCE(' ' || s.middle_name, '') AS full_name,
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

DROP VIEW IF EXISTS v_group_schedule;
CREATE VIEW v_group_schedule AS
SELECT g.group_code,
       sc.day_of_week,
       sc.lesson_number,
       sc.start_time,
       sc.end_time,
       d.name AS discipline_name,
       sc.lesson_type,
       t.last_name || ' ' || t.first_name AS teacher_name,
       c.building || ', ауд. ' || c.room_number AS room
FROM schedule AS sc
INNER JOIN academic_groups AS g ON sc.group_id = g.group_id
INNER JOIN disciplines AS d ON sc.discipline_id = d.discipline_id
INNER JOIN teachers AS t ON sc.teacher_id = t.teacher_id
INNER JOIN classrooms AS c ON sc.classroom_id = c.classroom_id;

-- Тема 13: INDEXES
CREATE INDEX idx_students_group ON students(group_id);
CREATE INDEX idx_students_lastname ON students(last_name);
CREATE INDEX idx_grades_student_discipline ON grades(student_id, discipline_id);
CREATE INDEX idx_schedule_group_day ON schedule(group_id, day_of_week, lesson_number);

-- Тема 14: TRIGGERS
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
        'student_id=' || NEW.student_id || '; discipline_id=' || NEW.discipline_id ||
        '; score=' || NEW.score || '; ects=' || NEW.ects_grade
    );
END;

CREATE TRIGGER trg_grades_after_update
AFTER UPDATE ON grades
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value)
    VALUES (
        'grades',
        NEW.grade_id,
        'UPDATE',
        'score=' || OLD.score || '; ects=' || OLD.ects_grade,
        'score=' || NEW.score || '; ects=' || NEW.ects_grade
    );
END;
