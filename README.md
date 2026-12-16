# Library Management System Database (MySQL)

A database course project: a complete library management database designed and
implemented in MySQL 8.0, with a performance analysis of indexing and query
optimisation.

## Features
- **11 normalised tables (3NF):** books, book copies, authors, publishers,
  categories, members, staff, loans, reservations, fines, and a book–author link table
- **Integrity rules in the database:** primary/foreign keys, UNIQUE, CHECK and ENUM
  constraints; one active loan per copy enforced by a unique generated column
- **Business logic:** 2 views, 3 triggers (copy status, automatic late fines) and
  3 stored procedures (`borrow_book`, `return_book`, `pay_fine`)
- **Transactions:** `borrow_book` uses `START TRANSACTION`, `SELECT ... FOR UPDATE`
  and `ROLLBACK` so two desks cannot lend the same copy at once
- **Demo queries:** CRUD, joins, aggregation, subqueries, CTEs, window functions
- **Performance experiments:** about 51,000 loans and 10,000 books generated
  inside MySQL; 6 before/after tests measured with `EXPLAIN ANALYZE`

## Results
| Test | Optimisation | Speed-up |
|------|--------------|----------|
| Overdue loans | Composite index | 20x |
| Loans in one month | Covering index | 51x |
| Member by last name | B-tree index | 74x |
| Title search | FULLTEXT instead of `LIKE '%x%'` | 3.8x |
| Top-10 books | Query rewrite | 1.8x |
| Deep pagination | Keyset instead of OFFSET | 30x |

## How to run
1. Open `library_db.sql` in MySQL Workbench 8.0.
2. Press **Ctrl+Shift+Enter** (Execute All). It builds everything.

> Warning: the script drops and recreates the `library_db` database. <

## Files
- `library_db.sql` — the whole project in one file (schema, data, logic, tests, experiments)
- `Database_Final_Report.docx` — the course report
- `figures/` — schema diagram and performance chart

## Tech
MySQL 8.0 · InnoDB · MySQL Workbench
