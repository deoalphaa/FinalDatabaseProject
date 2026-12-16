-- Library Management System - library_db.sql

-- How to run:
--   File > Open SQL Script > library_db.sql, then Execute All(Ctrl+Shift+Enter). 
--   It finishes in a few seconds and creates the complete database library_db with data, 
--   views, triggers, procedures and the performance indexes.

-- ===================================================================== --
--   WARNING: this script DROPS the database library_db if it exists.    --
-- ===================================================================== --



-- PART 1: SCHEMA --

DROP DATABASE IF EXISTS library_db;
CREATE DATABASE library_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;
USE library_db;

-- tables
CREATE TABLE categories (
  category_id   INT          NOT NULL AUTO_INCREMENT,
  name          VARCHAR(50)  NOT NULL,
  PRIMARY KEY (category_id),
  UNIQUE KEY uq_categories_name (name)
) ENGINE = InnoDB;

CREATE TABLE publishers (
  publisher_id  INT          NOT NULL AUTO_INCREMENT,
  name          VARCHAR(100) NOT NULL,
  city          VARCHAR(50),
  PRIMARY KEY (publisher_id),
  UNIQUE KEY uq_publishers_name (name)
) ENGINE = InnoDB;

CREATE TABLE authors (
  author_id     INT          NOT NULL AUTO_INCREMENT,
  name          VARCHAR(100) NOT NULL,
  country       VARCHAR(50),
  PRIMARY KEY (author_id)
) ENGINE = InnoDB;

CREATE TABLE members (
  member_id     INT          NOT NULL AUTO_INCREMENT,
  first_name    VARCHAR(50)  NOT NULL,
  last_name     VARCHAR(50)  NOT NULL,
  email         VARCHAR(100) NOT NULL,
  phone         VARCHAR(20),
  join_date     DATE         NOT NULL DEFAULT (CURRENT_DATE),
  status        ENUM('active', 'suspended', 'expired') NOT NULL DEFAULT 'active',
  PRIMARY KEY (member_id),
  UNIQUE KEY uq_members_email (email)
) ENGINE = InnoDB;

CREATE TABLE staff (
  staff_id      INT          NOT NULL AUTO_INCREMENT,
  first_name    VARCHAR(50)  NOT NULL,
  last_name     VARCHAR(50)  NOT NULL,
  email         VARCHAR(100) NOT NULL,
  role          ENUM('librarian', 'assistant', 'admin') NOT NULL DEFAULT 'assistant',
  PRIMARY KEY (staff_id),
  UNIQUE KEY uq_staff_email (email)
) ENGINE = InnoDB;

-- A "book" is a title (one ISBN). Physical items live in book_copies.
CREATE TABLE books (
  book_id       INT          NOT NULL AUTO_INCREMENT,
  isbn          CHAR(13)     NOT NULL,
  title         VARCHAR(200) NOT NULL,
  publish_year  SMALLINT,
  publisher_id  INT          NOT NULL,
  category_id   INT          NOT NULL,
  PRIMARY KEY (book_id),
  UNIQUE KEY uq_books_isbn (isbn),
  CONSTRAINT fk_books_publisher FOREIGN KEY (publisher_id) REFERENCES publishers (publisher_id),
  CONSTRAINT fk_books_category  FOREIGN KEY (category_id)  REFERENCES categories (category_id),
  CONSTRAINT chk_books_year CHECK (publish_year BETWEEN 1450 AND 2100)
) ENGINE = InnoDB;

-- Many-to-many: a book can have several authors, an author several books.
CREATE TABLE book_authors (
  book_id       INT NOT NULL,
  author_id     INT NOT NULL,
  PRIMARY KEY (book_id, author_id),
  CONSTRAINT fk_ba_book   FOREIGN KEY (book_id)   REFERENCES books (book_id)     ON DELETE CASCADE,
  CONSTRAINT fk_ba_author FOREIGN KEY (author_id) REFERENCES authors (author_id) ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE TABLE book_copies (
  copy_id        INT         NOT NULL AUTO_INCREMENT,
  book_id        INT         NOT NULL,
  shelf_location VARCHAR(20),
  status         ENUM('available', 'loaned', 'lost', 'repair') NOT NULL DEFAULT 'available',
  acquired_date  DATE,
  PRIMARY KEY (copy_id),
  CONSTRAINT fk_copies_book FOREIGN KEY (book_id) REFERENCES books (book_id)
) ENGINE = InnoDB;

CREATE TABLE loans (
  loan_id       INT  NOT NULL AUTO_INCREMENT,
  copy_id       INT  NOT NULL,
  member_id     INT  NOT NULL,
  staff_id      INT  NOT NULL,
  loan_date     DATE NOT NULL,
  due_date      DATE NOT NULL,
  return_date   DATE NULL,            -- NULL = not returned yet
  -- copy_id while the loan is active, NULL once returned. The UNIQUE key
  -- guarantees one active loan per copy, even for concurrent direct inserts.
  active_copy_id INT AS (IF(return_date IS NULL, copy_id, NULL)) STORED,
  PRIMARY KEY (loan_id),
  UNIQUE KEY uq_loans_active_copy (active_copy_id),
  CONSTRAINT fk_loans_copy   FOREIGN KEY (copy_id)   REFERENCES book_copies (copy_id),
  CONSTRAINT fk_loans_member FOREIGN KEY (member_id) REFERENCES members (member_id),
  CONSTRAINT fk_loans_staff  FOREIGN KEY (staff_id)  REFERENCES staff (staff_id),
  CONSTRAINT chk_loans_due    CHECK (due_date >= loan_date),
  CONSTRAINT chk_loans_return CHECK (return_date IS NULL OR return_date >= loan_date)
) ENGINE = InnoDB;

CREATE TABLE reservations (
  reservation_id   INT  NOT NULL AUTO_INCREMENT,
  book_id          INT  NOT NULL,
  member_id        INT  NOT NULL,
  reservation_date DATE NOT NULL,
  status           ENUM('waiting', 'fulfilled', 'cancelled') NOT NULL DEFAULT 'waiting',
  PRIMARY KEY (reservation_id),
  CONSTRAINT fk_res_book   FOREIGN KEY (book_id)   REFERENCES books (book_id),
  CONSTRAINT fk_res_member FOREIGN KEY (member_id) REFERENCES members (member_id)
) ENGINE = InnoDB;

-- One fine per late loan (0.50 per day late, see part 3).
CREATE TABLE fines (
  fine_id       INT          NOT NULL AUTO_INCREMENT,
  loan_id       INT          NOT NULL,
  amount        DECIMAL(8,2) NOT NULL,
  paid          BOOLEAN      NOT NULL DEFAULT FALSE,
  paid_date     DATE         NULL,
  PRIMARY KEY (fine_id),
  UNIQUE KEY uq_fines_loan (loan_id),
  CONSTRAINT fk_fines_loan FOREIGN KEY (loan_id) REFERENCES loans (loan_id),
  CONSTRAINT chk_fines_amount CHECK (amount >= 0)
) ENGINE = InnoDB;



-- PART 2: SAMPLE DATA
-- ISBNs are placeholders (not the books' real ISBNs).
-- Fine rule used: 0.50 per day late.

INSERT INTO categories (category_id, name) VALUES
  (1, 'Fiction'), (2, 'Science Fiction'), (3, 'Fantasy'), (4, 'History'),
  (5, 'Science'), (6, 'Technology'), (7, 'Philosophy'), (8, 'Children');

INSERT INTO publishers (publisher_id, name, city) VALUES
  (1, 'Penguin Books', 'London'),
  (2, 'HarperCollins', 'New York'),
  (3, 'Vintage', 'New York'),
  (4, 'Bloomsbury', 'London'),
  (5, 'Bantam Books', 'New York'),
  (6, 'Random House', 'New York'),
  (7, 'McGraw-Hill', 'New York'),
  (8, 'Pearson', 'London'),
  (9, 'Hasta Mitra', 'Jakarta');

INSERT INTO authors (author_id, name, country) VALUES
  (1, 'George Orwell', 'United Kingdom'),
  (2, 'Jane Austen', 'United Kingdom'),
  (3, 'Harper Lee', 'United States'),
  (4, 'J.R.R. Tolkien', 'United Kingdom'),
  (5, 'Frank Herbert', 'United States'),
  (6, 'Isaac Asimov', 'United States'),
  (7, 'Yuval Noah Harari', 'Israel'),
  (8, 'Stephen Hawking', 'United Kingdom'),
  (9, 'Carl Sagan', 'United States'),
  (10, 'Abraham Silberschatz', 'United States'),
  (11, 'Henry F. Korth', 'United States'),
  (12, 'S. Sudarshan', 'India'),
  (13, 'Andrew S. Tanenbaum', 'Netherlands'),
  (14, 'J.K. Rowling', 'United Kingdom'),
  (15, 'Pramoedya Ananta Toer', 'Indonesia'),
  (16, 'Marcus Aurelius', 'Roman Empire');

INSERT INTO books (book_id, isbn, title, publish_year, publisher_id, category_id) VALUES
  (1,  '9780000000001', '1984', 1949, 1, 1),
  (2,  '9780000000002', 'Animal Farm', 1945, 1, 1),
  (3,  '9780000000003', 'Pride and Prejudice', 1813, 1, 1),
  (4,  '9780000000004', 'To Kill a Mockingbird', 1960, 2, 1),
  (5,  '9780000000005', 'The Hobbit', 1937, 2, 3),
  (6,  '9780000000006', 'The Lord of the Rings', 1954, 2, 3),
  (7,  '9780000000007', 'Dune', 1965, 1, 2),
  (8,  '9780000000008', 'Foundation', 1951, 2, 2),
  (9,  '9780000000009', 'I, Robot', 1950, 2, 2),
  (10, '9780000000010', 'Sapiens: A Brief History of Humankind', 2011, 3, 4),
  (11, '9780000000011', 'A Brief History of Time', 1988, 5, 5),
  (12, '9780000000012', 'Cosmos', 1980, 6, 5),
  (13, '9780000000013', 'Database System Concepts', 2019, 7, 6),
  (14, '9780000000014', 'Computer Networks', 2010, 8, 6),
  (15, '9780000000015', 'Modern Operating Systems', 2014, 8, 6),
  (16, '9780000000016', 'Harry Potter and the Philosopher''s Stone', 1997, 4, 8),
  (17, '9780000000017', 'Harry Potter and the Chamber of Secrets', 1998, 4, 8),
  (18, '9780000000018', 'Bumi Manusia', 1980, 9, 1),
  (19, '9780000000019', 'Meditations', 2006, 1, 7);

INSERT INTO book_authors (book_id, author_id) VALUES
  (1, 1), (2, 1), (3, 2), (4, 3), (5, 4), (6, 4), (7, 5), (8, 6), (9, 6),
  (10, 7), (11, 8), (12, 9),
  (13, 10), (13, 11), (13, 12),          -- one book, three authors
  (14, 13), (15, 13), (16, 14), (17, 14), (18, 15), (19, 16);

INSERT INTO members (member_id, first_name, last_name, email, phone, join_date, status) VALUES
  (1,  'Andi',    'Pratama',   'andi.pratama@mail.com',   '081200000001', '2024-01-15', 'active'),
  (2,  'Siti',    'Rahma',     'siti.rahma@mail.com',     '081200000002', '2024-02-03', 'active'),
  (3,  'Budi',    'Santoso',   'budi.santoso@mail.com',   '081200000003', '2024-02-20', 'active'),
  (4,  'Dewi',    'Lestari',   'dewi.lestari@mail.com',   '081200000004', '2024-03-11', 'active'),
  (5,  'Rizky',   'Hidayat',   'rizky.hidayat@mail.com',  '081200000005', '2024-04-02', 'active'),
  (6,  'Putri',   'Maharani',  'putri.maharani@mail.com', '081200000006', '2024-05-19', 'active'),
  (7,  'Agus',    'Setiawan',  'agus.setiawan@mail.com',  '081200000007', '2024-06-07', 'active'),
  (8,  'Nadia',   'Kusuma',    'nadia.kusuma@mail.com',   '081200000008', '2024-07-22', 'active'),
  (9,  'Fajar',   'Nugroho',   'fajar.nugroho@mail.com',  '081200000009', '2024-08-30', 'active'),
  (10, 'Maya',    'Anggraini', 'maya.anggraini@mail.com', '081200000010', '2024-09-14', 'active'),
  (11, 'Kevin',   'Wijaya',    'kevin.wijaya@mail.com',   '081200000011', '2024-10-01', 'active'),
  (12, 'Laura',   'Chen',      'laura.chen@mail.com',     '081200000012', '2024-11-12', 'active'),
  (13, 'Dimas',   'Saputra',   'dimas.saputra@mail.com',  '081200000013', '2025-01-08', 'active'),
  (14, 'Intan',   'Permata',   'intan.permata@mail.com',  '081200000014', '2025-02-17', 'active'),
  (15, 'Yoga',    'Firmansyah','yoga.firmansyah@mail.com','081200000015', '2025-03-25', 'active'),
  (16, 'Sarah',   'Johnson',   'sarah.johnson@mail.com',  '081200000016', '2025-05-05', 'active'),
  (17, 'Hendra',  'Gunawan',   'hendra.gunawan@mail.com', '081200000017', '2025-06-30', 'active'),
  (18, 'Ayu',     'Wulandari', 'ayu.wulandari@mail.com',  '081200000018', '2025-08-09', 'active'),
  (19, 'Rina',    'Marlina',   'rina.marlina@mail.com',   '081200000019', '2025-10-21', 'suspended'),
  (20, 'Tommy',   'Halim',     'tommy.halim@mail.com',    '081200000020', '2023-01-10', 'expired');

INSERT INTO staff (staff_id, first_name, last_name, email, role) VALUES
  (1, 'Ratna',  'Sari',     'ratna.sari@library.local',     'librarian'),
  (2, 'Bayu',   'Kurniawan','bayu.kurniawan@library.local', 'assistant'),
  (3, 'Lina',   'Hartono',  'lina.hartono@library.local',   'assistant'),
  (4, 'Wahyu',  'Prasetyo', 'wahyu.prasetyo@library.local', 'librarian'),
  (5, 'Admin',  'System',   'admin@library.local',          'admin');

-- copy_id -> book_id mapping
INSERT INTO book_copies (copy_id, book_id, shelf_location, status, acquired_date) VALUES
  (1, 1, 'F-01', 'available', '2023-02-01'), (2, 1, 'F-01', 'available', '2023-02-01'), (3, 1, 'F-01', 'available', '2024-06-10'),
  (4, 2, 'F-02', 'available', '2023-02-01'), (5, 2, 'F-02', 'available', '2023-02-01'),
  (6, 3, 'F-03', 'available', '2023-03-15'), (7, 3, 'F-03', 'available', '2023-03-15'),
  (8, 4, 'F-04', 'available', '2023-03-15'), (9, 4, 'F-04', 'available', '2024-01-20'),
  (10, 5, 'FA-01', 'available', '2023-04-01'), (11, 5, 'FA-01', 'available', '2023-04-01'),
  (12, 6, 'FA-02', 'available', '2023-04-01'), (13, 6, 'FA-02', 'available', '2024-09-05'),
  (14, 7, 'SF-01', 'available', '2023-05-12'), (15, 7, 'SF-01', 'available', '2023-05-12'), (16, 7, 'SF-01', 'available', '2025-01-08'),
  (17, 8, 'SF-02', 'available', '2023-05-12'),
  (18, 9, 'SF-03', 'available', '2023-05-12'),
  (19, 10, 'H-01', 'available', '2023-06-20'), (20, 10, 'H-01', 'available', '2023-06-20'), (21, 10, 'H-01', 'available', '2025-02-14'),
  (22, 11, 'S-01', 'available', '2023-07-03'), (23, 11, 'S-01', 'available', '2023-07-03'),
  (24, 12, 'S-02', 'lost',      '2023-07-03'),
  (25, 13, 'T-01', 'available', '2023-08-18'), (26, 13, 'T-01', 'available', '2023-08-18'), (27, 13, 'T-01', 'available', '2025-08-01'),
  (28, 14, 'T-02', 'available', '2023-08-18'), (29, 14, 'T-02', 'available', '2024-03-03'),
  (30, 15, 'T-03', 'repair',    '2023-08-18'),
  (31, 16, 'C-01', 'available', '2023-09-09'), (32, 16, 'C-01', 'available', '2023-09-09'), (33, 16, 'C-01', 'available', '2024-12-01'),
  (34, 17, 'C-02', 'available', '2023-09-09'), (35, 17, 'C-02', 'available', '2023-09-09'),
  (36, 18, 'F-05', 'available', '2023-10-28'), (37, 18, 'F-05', 'available', '2023-10-28'),
  (38, 19, 'P-01', 'available', '2024-02-02');

-- Returned loans (history). Loans 2, 4, 8, 12, 16, 20 were returned late.
INSERT INTO loans (loan_id, copy_id, member_id, staff_id, loan_date, due_date, return_date) VALUES
  (1,  2,  1,  1, '2026-01-05', '2026-01-19', '2026-01-15'),
  (2,  6,  2,  2, '2026-01-10', '2026-01-24', '2026-01-30'),
  (3,  14, 3,  1, '2026-02-01', '2026-02-15', '2026-02-14'),
  (4,  25, 4,  3, '2026-02-03', '2026-02-17', '2026-02-25'),
  (5,  31, 5,  2, '2026-02-10', '2026-02-24', '2026-02-20'),
  (6,  10, 6,  1, '2026-03-01', '2026-03-15', '2026-03-10'),
  (7,  19, 7,  4, '2026-03-05', '2026-03-19', '2026-03-18'),
  (8,  26, 8,  3, '2026-03-12', '2026-03-26', '2026-04-10'),
  (9,  15, 9,  1, '2026-04-02', '2026-04-16', '2026-04-12'),
  (10, 32, 10, 2, '2026-04-08', '2026-04-22', '2026-04-21'),
  (11, 3,  11, 5, '2026-05-01', '2026-05-15', '2026-05-14'),
  (12, 28, 1,  3, '2026-05-06', '2026-05-20', '2026-05-27'),
  (13, 12, 13, 1, '2026-06-02', '2026-06-16', '2026-06-15'),
  (14, 36, 14, 4, '2026-06-10', '2026-06-24', '2026-06-20'),
  (15, 8,  15, 2, '2026-07-01', '2026-07-15', '2026-07-13'),
  (16, 22, 3,  1, '2026-07-15', '2026-07-29', '2026-08-03'),
  (17, 34, 16, 5, '2026-08-04', '2026-08-18', '2026-08-17'),
  (18, 1,  17, 2, '2026-09-01', '2026-09-15', '2026-09-10'),
  (19, 27, 18, 3, '2026-09-20', '2026-10-04', '2026-10-02'),
  (20, 16, 19, 1, '2026-10-05', '2026-10-19', '2026-10-25');

-- Active loans (not returned). 22, 23, 25 are overdue as of December 2026.
INSERT INTO loans (loan_id, copy_id, member_id, staff_id, loan_date, due_date, return_date) VALUES
  (21, 1,  1,  1, '2026-11-25', '2026-12-09', NULL),
  (22, 14, 3,  2, '2026-11-01', '2026-11-15', NULL),
  (23, 25, 5,  1, '2026-11-20', '2026-12-04', NULL),
  (24, 31, 8,  4, '2026-12-01', '2026-12-15', NULL),
  (25, 19, 2,  3, '2026-10-20', '2026-11-03', NULL),
  (26, 10, 12, 2, '2026-12-03', '2026-12-17', NULL),
  (27, 36, 15, 1, '2026-11-28', '2026-12-12', NULL);

UPDATE book_copies SET status = 'loaned' WHERE copy_id IN (1, 14, 25, 31, 19, 10, 36);

INSERT INTO fines (loan_id, amount, paid, paid_date) VALUES
  (2,  3.00, TRUE,  '2026-01-30'),
  (4,  4.00, TRUE,  '2026-02-25'),
  (8,  7.50, FALSE, NULL),          -- member 8 has an unpaid fine
  (12, 3.50, TRUE,  '2026-05-27'),
  (16, 2.50, FALSE, NULL),          -- member 3 has an unpaid fine
  (20, 3.00, TRUE,  '2026-10-25');

INSERT INTO reservations (book_id, member_id, reservation_date, status) VALUES
  (12, 4,  '2026-11-30', 'waiting'),
  (7,  6,  '2026-11-10', 'fulfilled'),
  (16, 9,  '2026-12-02', 'waiting'),
  (13, 10, '2026-11-22', 'cancelled'),
  (10, 11, '2026-12-05', 'waiting');



-- PART 3: VIEWS, TRIGGERS AND STORED PROCEDURES
-- Business rules:
--   * loan period 14 days, fine 0.50 per day late
--   * max 5 active loans per member
--   * members with unpaid fines or non-active status cannot borrow

-- Views
CREATE OR REPLACE VIEW v_book_availability AS
SELECT b.book_id,
       b.title,
       GROUP_CONCAT(DISTINCT a.name ORDER BY a.name SEPARATOR ', ') AS authors,
       c.name AS category,
       COUNT(DISTINCT bc.copy_id) AS total_copies,
       COUNT(DISTINCT CASE WHEN bc.status = 'available' THEN bc.copy_id END) AS available_copies
FROM books b
JOIN categories c        ON c.category_id = b.category_id
LEFT JOIN book_authors ba ON ba.book_id   = b.book_id
LEFT JOIN authors a       ON a.author_id  = ba.author_id
LEFT JOIN book_copies bc  ON bc.book_id   = b.book_id
GROUP BY b.book_id, b.title, c.name;

CREATE OR REPLACE VIEW v_overdue_loans AS
SELECT l.loan_id,
       m.member_id,
       CONCAT(m.first_name, ' ', m.last_name) AS member_name,
       m.email,
       b.title,
       l.copy_id,
       l.loan_date,
       l.due_date,
       DATEDIFF(CURDATE(), l.due_date)        AS days_overdue,
       DATEDIFF(CURDATE(), l.due_date) * 0.50 AS estimated_fine
FROM loans l
JOIN members m      ON m.member_id = l.member_id
JOIN book_copies bc ON bc.copy_id  = l.copy_id
JOIN books b        ON b.book_id   = bc.book_id
WHERE l.return_date IS NULL
  AND l.due_date < CURDATE();

-- Triggers
DROP TRIGGER IF EXISTS trg_loans_before_insert;
DROP TRIGGER IF EXISTS trg_loans_after_insert;
DROP TRIGGER IF EXISTS trg_loans_after_update;

DELIMITER $$

-- Block a new active loan on a copy that is not on the shelf.
CREATE TRIGGER trg_loans_before_insert
BEFORE INSERT ON loans
FOR EACH ROW
BEGIN
  IF NEW.return_date IS NULL AND
     (SELECT status FROM book_copies WHERE copy_id = NEW.copy_id) <> 'available' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Copy is not available for loan';
  END IF;
END$$

-- New active loan: mark the copy as loaned.
CREATE TRIGGER trg_loans_after_insert
AFTER INSERT ON loans
FOR EACH ROW
BEGIN
  IF NEW.return_date IS NULL THEN
    UPDATE book_copies SET status = 'loaned' WHERE copy_id = NEW.copy_id;
  END IF;
END$$

-- Book returned: put the copy back on the shelf and fine late returns.
CREATE TRIGGER trg_loans_after_update
AFTER UPDATE ON loans
FOR EACH ROW
BEGIN
  IF OLD.return_date IS NULL AND NEW.return_date IS NOT NULL THEN
    UPDATE book_copies SET status = 'available'
    WHERE copy_id = NEW.copy_id AND status = 'loaned';

    IF NEW.return_date > NEW.due_date THEN
      INSERT INTO fines (loan_id, amount)
      VALUES (NEW.loan_id, DATEDIFF(NEW.return_date, NEW.due_date) * 0.50);
    END IF;
  END IF;
END$$


-- Stored procedures
DROP PROCEDURE IF EXISTS borrow_book$$
CREATE PROCEDURE borrow_book(
  IN  p_member_id INT,
  IN  p_copy_id   INT,
  IN  p_staff_id  INT,
  OUT p_loan_id   INT
)
BEGIN
  DECLARE v_member_status VARCHAR(20);
  DECLARE v_copy_status   VARCHAR(20);
  DECLARE v_unpaid        DECIMAL(10,2);
  DECLARE v_active        INT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  -- FOR UPDATE locks the rows so two desks cannot lend the same copy at once.
  SELECT status INTO v_member_status FROM members WHERE member_id = p_member_id FOR UPDATE;
  IF v_member_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member not found';
  ELSEIF v_member_status <> 'active' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member is not active';
  END IF;

  SELECT COALESCE(SUM(f.amount), 0) INTO v_unpaid
  FROM fines f JOIN loans l ON l.loan_id = f.loan_id
  WHERE l.member_id = p_member_id AND f.paid = FALSE;
  IF v_unpaid > 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member has unpaid fines';
  END IF;

  SELECT COUNT(*) INTO v_active
  FROM loans WHERE member_id = p_member_id AND return_date IS NULL;
  IF v_active >= 5 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member already has 5 active loans';
  END IF;

  -- Lock the copy; trg_loans_before_insert rejects it if it is not available.
  SELECT status INTO v_copy_status FROM book_copies WHERE copy_id = p_copy_id FOR UPDATE;
  IF v_copy_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Copy not found';
  END IF;

  INSERT INTO loans (copy_id, member_id, staff_id, loan_date, due_date)
  VALUES (p_copy_id, p_member_id, p_staff_id, CURDATE(), CURDATE() + INTERVAL 14 DAY);
  SET p_loan_id = LAST_INSERT_ID();

  COMMIT;
END$$

DROP PROCEDURE IF EXISTS return_book$$
CREATE PROCEDURE return_book(IN p_loan_id INT)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
  -- trg_loans_after_update frees the copy and creates the fine if late.
  UPDATE loans SET return_date = CURDATE()
  WHERE loan_id = p_loan_id AND return_date IS NULL;
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loan not found or already returned';
  END IF;
  COMMIT;
END$$

DROP PROCEDURE IF EXISTS pay_fine$$
CREATE PROCEDURE pay_fine(IN p_fine_id INT)
BEGIN
  UPDATE fines SET paid = TRUE, paid_date = CURDATE()
  WHERE fine_id = p_fine_id AND paid = FALSE;
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Fine not found or already paid';
  END IF;
END$$

DELIMITER ;



-- PART 4: DEMO QUERIES
-- Results match the report (run on the sample data, before part 6).
-- In Workbench each SELECT opens its own result tab.

-- 1. CRUD
-- Create
INSERT INTO members (first_name, last_name, email, phone)
VALUES ('Test', 'Member', 'test.member@mail.com', '081299999999');
SET @new_member = LAST_INSERT_ID();

-- Read
SELECT * FROM members WHERE member_id = @new_member;

-- Update
UPDATE members SET phone = '081288888888' WHERE member_id = @new_member;
SELECT member_id, first_name, phone FROM members WHERE member_id = @new_member;

-- Delete
DELETE FROM members WHERE member_id = @new_member;


-- 2. JOINs
-- INNER JOIN: every book with its publisher and category
SELECT b.title, p.name AS publisher, c.name AS category, b.publish_year
FROM books b
JOIN publishers p ON p.publisher_id = b.publisher_id
JOIN categories c ON c.category_id = b.category_id
ORDER BY b.title;

-- Many-to-many JOIN: books with all their authors
SELECT b.title, GROUP_CONCAT(a.name ORDER BY a.name SEPARATOR ', ') AS authors
FROM books b
JOIN book_authors ba ON ba.book_id = b.book_id
JOIN authors a       ON a.author_id = ba.author_id
GROUP BY b.book_id, b.title;

-- LEFT JOIN: members who have never borrowed a book
SELECT m.member_id, m.first_name, m.last_name
FROM members m
LEFT JOIN loans l ON l.member_id = m.member_id
WHERE l.loan_id IS NULL;

-- 4-table JOIN: current loans with member, title and staff
SELECT l.loan_id, CONCAT(m.first_name, ' ', m.last_name) AS member,
       b.title, l.loan_date, l.due_date, s.first_name AS served_by
FROM loans l
JOIN members m      ON m.member_id = l.member_id
JOIN book_copies bc ON bc.copy_id  = l.copy_id
JOIN books b        ON b.book_id   = bc.book_id
JOIN staff s        ON s.staff_id  = l.staff_id
WHERE l.return_date IS NULL
ORDER BY l.due_date;


-- 3. Aggregation
-- Most borrowed books
SELECT b.title, COUNT(*) AS times_borrowed
FROM loans l
JOIN book_copies bc ON bc.copy_id = l.copy_id
JOIN books b        ON b.book_id  = bc.book_id
GROUP BY b.book_id, b.title
ORDER BY times_borrowed DESC, b.title
LIMIT 5;

-- Loans per category
SELECT c.name AS category, COUNT(l.loan_id) AS loans
FROM categories c
LEFT JOIN books b        ON b.category_id = c.category_id
LEFT JOIN book_copies bc ON bc.book_id    = b.book_id
LEFT JOIN loans l        ON l.copy_id     = bc.copy_id
GROUP BY c.category_id, c.name
ORDER BY loans DESC;

-- Fines per member (paid vs unpaid)
SELECT m.member_id, CONCAT(m.first_name, ' ', m.last_name) AS member,
       SUM(f.amount) AS total_fines,
       SUM(CASE WHEN f.paid = FALSE THEN f.amount ELSE 0 END) AS unpaid
FROM fines f
JOIN loans l   ON l.loan_id   = f.loan_id
JOIN members m ON m.member_id = l.member_id
GROUP BY m.member_id, member
HAVING total_fines > 0
ORDER BY unpaid DESC, total_fines DESC;


-- 4. Subqueries, CTE, window function (MySQL 8 features)
-- Members who borrowed more than the average member
SELECT m.member_id, m.first_name, m.last_name, COUNT(*) AS loans
FROM members m
JOIN loans l ON l.member_id = m.member_id
GROUP BY m.member_id, m.first_name, m.last_name
HAVING COUNT(*) > (SELECT AVG(cnt) FROM (SELECT COUNT(*) AS cnt FROM loans GROUP BY member_id) x);

-- Books never borrowed (NOT EXISTS)
SELECT b.book_id, b.title
FROM books b
WHERE NOT EXISTS (
  SELECT 1 FROM book_copies bc JOIN loans l ON l.copy_id = bc.copy_id
  WHERE bc.book_id = b.book_id
);

-- CTE: loans per month in 2026
WITH monthly AS (
  SELECT DATE_FORMAT(loan_date, '%Y-%m') AS month, COUNT(*) AS loans
  FROM loans
  WHERE loan_date >= '2026-01-01'
  GROUP BY month
)
SELECT month, loans, SUM(loans) OVER (ORDER BY month) AS running_total
FROM monthly
ORDER BY month;

-- Window function: rank books inside each category by popularity
SELECT category, title, times_borrowed,
       RANK() OVER (PARTITION BY category ORDER BY times_borrowed DESC) AS rank_in_category
FROM (
  SELECT c.name AS category, b.title, COUNT(l.loan_id) AS times_borrowed
  FROM books b
  JOIN categories c        ON c.category_id = b.category_id
  LEFT JOIN book_copies bc ON bc.book_id    = b.book_id
  LEFT JOIN loans l        ON l.copy_id     = bc.copy_id
  GROUP BY c.name, b.book_id, b.title
) t
ORDER BY category, rank_in_category;


-- 5. Views
SELECT * FROM v_book_availability ORDER BY title;
SELECT * FROM v_overdue_loans ORDER BY days_overdue DESC;


-- 6. Stored procedures + triggers (these CHANGE the data)
-- Borrow: member 1 takes copy 2 ("1984"). Trigger marks the copy 'loaned'.
CALL borrow_book(1, 2, 1, @loan_id);
SELECT @loan_id AS new_loan_id;
SELECT copy_id, status FROM book_copies WHERE copy_id = 2;

-- Return it on time: trigger marks the copy 'available', no fine.
CALL return_book(@loan_id);
SELECT copy_id, status FROM book_copies WHERE copy_id = 2;

-- Return an overdue loan (loan 22, "Dune"): trigger creates a fine.
CALL return_book(22);
SELECT * FROM fines WHERE loan_id = 22;

-- Transaction demo: changes are undone by ROLLBACK.
START TRANSACTION;
UPDATE book_copies SET status = 'lost' WHERE copy_id = 3;
SELECT copy_id, status FROM book_copies WHERE copy_id = 3;   -- 'lost'
ROLLBACK;
SELECT copy_id, status FROM book_copies WHERE copy_id = 3;   -- back to 'available'



-- PART 5: BUSINESS-RULE TESTS
-- Each statement below is expected to FAIL with the error shown, so they are commented out to let the whole script finish.

-- CALL borrow_book(8, 4, 1, @x);   -- Error: Member has unpaid fines
-- CALL borrow_book(2, 1, 1, @x);   -- Error: Copy is not available for loan
-- CALL borrow_book(19, 4, 1, @x);   -- Error: Member is not active
-- INSERT INTO loans (copy_id, member_id, staff_id, loan_date, due_date) VALUES (24, 1, 1, CURDATE(), CURDATE() + INTERVAL 14 DAY);   -- Error: copy 24 is lost (trigger)
-- UPDATE loans SET return_date = NULL WHERE loan_id = 18;   -- Error 1062: copy 1 already on loan (uq_loans_active_copy)
-- INSERT INTO loans (copy_id, member_id, staff_id, loan_date, due_date) VALUES (5, 1, 1, '2026-12-10', '2026-12-01');   -- Error: CHECK chk_loans_due is violated



-- PART 6: BULK TEST DATA
-- Adds a large synthetic dataset on top of the sample data so that performance differences become measurable.
-- Sizes can be changed below.
SET @n_members = 5000;
SET @n_authors = 1000;
SET @n_books   = 10000;
SET @n_copies  = 20000;
SET @n_loans   = 50000;    -- max 100,000 (size of the seq table)

-- Helper table with numbers 1..100,000
DROP TABLE IF EXISTS seq;
CREATE TABLE seq (n INT PRIMARY KEY);
SET SESSION cte_max_recursion_depth = 100001;
INSERT INTO seq (n)
WITH RECURSIVE s (n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM s WHERE n < 100000)
SELECT n FROM s;

-- Explicit ids keep each id range gap-free, so "1 + FLOOR(RAND() * max)"
-- always hits an existing row.
SET @m0 = (SELECT COALESCE(MAX(member_id), 0) FROM members);
SET @a0 = (SELECT COALESCE(MAX(author_id), 0) FROM authors);
SET @b0 = (SELECT COALESCE(MAX(book_id), 0)   FROM books);
SET @c0 = (SELECT COALESCE(MAX(copy_id), 0)   FROM book_copies);
SET @l0 = (SELECT COALESCE(MAX(loan_id), 0)   FROM loans);
SET @max_pub   = (SELECT MAX(publisher_id) FROM publishers);
SET @max_cat   = (SELECT MAX(category_id)  FROM categories);
SET @max_staff = (SELECT MAX(staff_id)     FROM staff);

-- ---------------------------------------------------------------------
-- Members
-- ---------------------------------------------------------------------
INSERT INTO members (member_id, first_name, last_name, email, phone, join_date, status)
SELECT @m0 + n,
       ELT(1 + n % 10, 'Andi', 'Budi', 'Citra', 'Dewi', 'Eka', 'Fajar', 'Gita', 'Hadi', 'Indah', 'Joko'),
       CONCAT(ELT(1 + n % 10, 'Santoso', 'Wijaya', 'Pratama', 'Lestari', 'Hidayat',
                              'Kusuma', 'Nugroho', 'Saputra', 'Halim', 'Gunawan'),
              ' ', LPAD(n % 1000, 3, '0')),           -- ~5 members share each last name
       CONCAT('member', @m0 + n, '@example.com'),
       CONCAT('08', LPAD(n, 10, '0')),
       DATE('2020-01-01') + INTERVAL (n % 2500) DAY,
       IF(n % 50 = 0, 'expired', 'active')
FROM seq WHERE n <= @n_members;

-- ---------------------------------------------------------------------
-- Authors, books, book_authors
-- ---------------------------------------------------------------------
INSERT INTO authors (author_id, name, country)
SELECT @a0 + n,
       CONCAT('Author ', @a0 + n),
       ELT(1 + n % 8, 'Indonesia', 'United States', 'United Kingdom', 'Japan',
                      'Germany', 'France', 'India', 'Brazil')
FROM seq WHERE n <= @n_authors;

INSERT INTO books (book_id, isbn, title, publish_year, publisher_id, category_id)
SELECT @b0 + n,
       CONCAT('979', LPAD(@b0 + n, 10, '0')),
       CONCAT(ELT(1 + n % 12, 'The History of', 'An Introduction to', 'The Science of', 'Advanced',
                              'The Art of', 'Principles of', 'A Guide to', 'Modern',
                              'The Story of', 'Fundamentals of', 'Secrets of', 'The World of'),
              ' ',
              ELT(1 + FLOOR(n / 12) % 15, 'Databases', 'Networks', 'Philosophy', 'Astronomy',
                                          'Economics', 'Biology', 'Mathematics', 'Music', 'Painting',
                                          'Chemistry', 'Robotics', 'Poetry', 'Medicine',
                                          'Architecture', 'Physics'),
              ' Vol. ', n),
       1950 + n % 76,
       1 + n % @max_pub,
       1 + n % @max_cat
FROM seq WHERE n <= @n_books;

SET @max_author = (SELECT MAX(author_id) FROM authors);
INSERT INTO book_authors (book_id, author_id)
SELECT @b0 + n, 1 + (n * 7) % @max_author
FROM seq WHERE n <= @n_books;

-- ---------------------------------------------------------------------
-- Copies (about 2 per book)
-- ---------------------------------------------------------------------
SET @max_book = (SELECT MAX(book_id) FROM books);
INSERT INTO book_copies (copy_id, book_id, shelf_location, status, acquired_date)
SELECT @c0 + n,
       1 + n % @max_book,
       CONCAT(CHAR(65 + n % 26), '-', LPAD(n % 100, 2, '0')),
       'available',
       DATE('2015-01-01') + INTERVAL (n % 4000) DAY
FROM seq WHERE n <= @n_copies;

-- ---------------------------------------------------------------------
-- Loans: returned history since 2021, random member/copy/staff.
-- shortcut: the same copy can appear in overlapping historical loans; fine
-- for performance testing, not for realistic circulation analytics.
-- ---------------------------------------------------------------------
SET @max_member = (SELECT MAX(member_id) FROM members);
SET @max_copy   = (SELECT MAX(copy_id)   FROM book_copies);
SET @days       = DATEDIFF(CURDATE(), '2021-01-01') - 1;

-- NO_MERGE makes MySQL compute each RAND() once per row. Each RAND(n) has
-- its own fixed seed, so every run generates exactly the same data.
INSERT INTO loans (copy_id, member_id, staff_id, loan_date, due_date, return_date)
SELECT /*+ NO_MERGE(t) */
       copy_id, member_id, staff_id,
       ld,
       ld + INTERVAL 14 DAY,
       LEAST(ld + INTERVAL dur DAY, CURDATE())
FROM (
  SELECT 1 + FLOOR(RAND(101) * @max_copy)   AS copy_id,
         1 + FLOOR(RAND(102) * @max_member) AS member_id,
         1 + FLOOR(RAND(103) * @max_staff)  AS staff_id,
         DATE('2021-01-01') + INTERVAL FLOOR(RAND(104) * @days) DAY AS ld,
         FLOOR(RAND(105) * 25) AS dur        -- 0..24 days; >14 means late
  FROM seq WHERE n <= @n_loans
) t;

-- Active loans: every 20th new copy is currently on loan (~half overdue).
INSERT INTO loans (copy_id, member_id, staff_id, loan_date, due_date, return_date)
SELECT /*+ NO_MERGE(t) */
       copy_id, member_id, staff_id, ld, ld + INTERVAL 14 DAY, NULL
FROM (
  -- copy ids come from seq: the loans trigger updates book_copies, so this
  -- statement must not read book_copies (MySQL error 1442).
  SELECT @c0 + n * 20 AS copy_id,
         1 + FLOOR(RAND(201) * @max_member) AS member_id,
         1 + FLOOR(RAND(202) * @max_staff)  AS staff_id,
         CURDATE() - INTERVAL FLOOR(RAND(203) * 30) DAY AS ld
  FROM seq
  WHERE n <= FLOOR(@n_copies / 20)
) t;

UPDATE book_copies SET status = 'loaned'
WHERE copy_id > @c0 AND (copy_id - @c0) % 20 = 0;

-- Fines for the late bulk returns (about 10% left unpaid).
INSERT INTO fines (loan_id, amount, paid, paid_date)
SELECT loan_id,
       DATEDIFF(return_date, due_date) * 0.50,
       loan_id % 10 <> 0,
       IF(loan_id % 10 <> 0, return_date, NULL)
FROM loans
WHERE loan_id > @l0 AND return_date > due_date;

DROP TABLE seq;

-- Refresh optimizer statistics after the big load.
ANALYZE TABLE members, authors, books, book_authors, book_copies, loans, fines;

-- Row counts
SELECT 'members' AS tbl, COUNT(*) AS row_count FROM members
UNION ALL SELECT 'authors',      COUNT(*) FROM authors
UNION ALL SELECT 'books',        COUNT(*) FROM books
UNION ALL SELECT 'book_authors', COUNT(*) FROM book_authors
UNION ALL SELECT 'book_copies',  COUNT(*) FROM book_copies
UNION ALL SELECT 'loans',        COUNT(*) FROM loans
UNION ALL SELECT 'fines',        COUNT(*) FROM fines;



-- PART 7: PERFORMANCE EXPERIMENTS
-- Each test: EXPLAIN ANALYZE before, create the index (or rewrite the query), EXPLAIN ANALYZE after.
-- EXPLAIN ANALYZE returns one cell: in Workbench right-click it > Open Value in Viewer.
-- The first line shows "actual time=<first row>..<last row>" in milliseconds.
-- Run a query three times and take the median (the first run can be slower).

-- Table sizes before indexing (for the storage-cost discussion)
SELECT table_name, table_rows,
       ROUND(data_length  / 1024 / 1024, 1) AS data_mb,
       ROUND(index_length / 1024 / 1024, 1) AS index_mb
FROM information_schema.tables
WHERE table_schema = DATABASE()
ORDER BY data_length DESC;

-- ---------------------------------------------------------------------
-- Test 1: Overdue loans report  (composite index)
-- ---------------------------------------------------------------------
-- BEFORE: expect "Table scan on loans"
EXPLAIN ANALYZE
SELECT loan_id, member_id, copy_id, due_date
FROM loans
WHERE return_date IS NULL AND due_date < CURDATE();

CREATE INDEX idx_loans_return_due ON loans (return_date, due_date);

-- AFTER: expect "Index range scan on loans using idx_loans_return_due"
EXPLAIN ANALYZE
SELECT loan_id, member_id, copy_id, due_date
FROM loans
WHERE return_date IS NULL AND due_date < CURDATE();

-- ---------------------------------------------------------------------
-- Test 2: Loans in one month  (single-column index, range query)
-- ---------------------------------------------------------------------
EXPLAIN ANALYZE
SELECT COUNT(*) FROM loans
WHERE loan_date BETWEEN '2025-01-01' AND '2025-01-31';

CREATE INDEX idx_loans_loan_date ON loans (loan_date);

EXPLAIN ANALYZE
SELECT COUNT(*) FROM loans
WHERE loan_date BETWEEN '2025-01-01' AND '2025-01-31';

-- ---------------------------------------------------------------------
-- Test 3: Find a member by last name  (equality lookup)
-- ---------------------------------------------------------------------
SET @ln = (SELECT last_name FROM members WHERE member_id = 3000);

EXPLAIN ANALYZE
SELECT member_id, first_name, last_name, email
FROM members WHERE last_name = @ln;

CREATE INDEX idx_members_last_name ON members (last_name);

EXPLAIN ANALYZE
SELECT member_id, first_name, last_name, email
FROM members WHERE last_name = @ln;

-- ---------------------------------------------------------------------
-- Test 4: Title search  (LIKE '%word%' vs FULLTEXT)
-- A leading % wildcard can never use a B-tree index.
-- ---------------------------------------------------------------------
EXPLAIN ANALYZE
SELECT book_id, title FROM books WHERE title LIKE '%robotics%';

ALTER TABLE books ADD FULLTEXT INDEX ft_books_title (title);

EXPLAIN ANALYZE
SELECT book_id, title FROM books
WHERE MATCH(title) AGAINST ('robotics' IN NATURAL LANGUAGE MODE);

-- Same LIKE again: still a full scan even though FULLTEXT now exists.
EXPLAIN ANALYZE
SELECT book_id, title FROM books WHERE title LIKE '%robotics%';

-- ---------------------------------------------------------------------
-- Test 5: Query rewrite - top 10 most borrowed books
-- ---------------------------------------------------------------------
-- A: join everything, then group (groups on title text too)
EXPLAIN ANALYZE
SELECT b.book_id, b.title, COUNT(*) AS times_borrowed
FROM loans l
JOIN book_copies c ON c.copy_id = l.copy_id
JOIN books b       ON b.book_id = c.book_id
GROUP BY b.book_id, b.title
ORDER BY times_borrowed DESC
LIMIT 10;

-- B: aggregate on integer keys first, join books only for the 10 winners
EXPLAIN ANALYZE
SELECT b.book_id, b.title, t.times_borrowed
FROM (
  SELECT c.book_id, COUNT(*) AS times_borrowed
  FROM loans l
  JOIN book_copies c ON c.copy_id = l.copy_id
  GROUP BY c.book_id
  ORDER BY times_borrowed DESC
  LIMIT 10
) t
JOIN books b ON b.book_id = t.book_id
ORDER BY t.times_borrowed DESC;

-- ---------------------------------------------------------------------
-- Test 6: Pagination - OFFSET vs keyset ("seek") pagination
-- ---------------------------------------------------------------------
-- OFFSET: MySQL reads and throws away 40,000 rows first
EXPLAIN ANALYZE
SELECT loan_id, member_id, loan_date
FROM loans ORDER BY loan_id LIMIT 20 OFFSET 40000;

-- Keyset: jump straight to the position using the primary key
SET @last_id = (SELECT loan_id FROM loans ORDER BY loan_id LIMIT 1 OFFSET 39999);

EXPLAIN ANALYZE
SELECT loan_id, member_id, loan_date
FROM loans WHERE loan_id > @last_id ORDER BY loan_id LIMIT 20;

-- ---------------------------------------------------------------------
-- Trade-off: indexes cost disk space (and slow down writes).
-- Compare index_mb with the numbers from step 0.
-- ---------------------------------------------------------------------

ANALYZE TABLE loans, members, books;
SELECT table_name, table_rows,
       ROUND(data_length  / 1024 / 1024, 1) AS data_mb,
       ROUND(index_length / 1024 / 1024, 1) AS index_mb
FROM information_schema.tables
WHERE table_schema = DATABASE()
ORDER BY data_length DESC;