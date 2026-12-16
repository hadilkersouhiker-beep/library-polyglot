# Project Notes

## Overview
A library network system with several branches. It manages books, physical copies, members, loans and reservations.

- PostgreSQL: the structured library operations.
- MongoDB: the book catalog (descriptions, tags, topics, related books).
- Both are linked by the ISBN.

## PostgreSQL schema
There are 12 tables:

- branch, category, title, author, title_author, copy
- person, member, librarian
- loan, reservation, audit_log

A title is the book itself, and a copy is one physical item of that title in a branch.

Object-relational features:
- Composite type address_t (street, city, zip).
- Array column editions_formats in title.
- Inheritance: member and librarian inherit from person.

## Rules and constraints
- ISBN and member email are unique.
- A copy is available, borrowed or lost.
- A reservation is pending, fulfilled, cancelled or expired.
- Due date and return date cannot be before the borrow date.
- A copy can have only one active loan.
- A member can have only one pending reservation per title.

## Functions, procedures and trigger
- fn_is_available: checks if a copy is available.
- fn_overdue_days: returns the number of late days of a loan.
- borrow_copy: lends a copy and marks the member's pending reservation as fulfilled.
- return_copy: closes the loan and makes the copy available again.
- loan_audit: saves every insert, update and delete on loan in audit_log.

## Transaction safety
Two sessions could borrow the same copy at the same time. borrow_copy locks the copy with SELECT ... FOR UPDATE, so the second session waits and then fails because the copy is no longer available.

## Views
- v_active_loans: current loans with their late days.
- mv_loans_per_branch: materialized view with the total loans per branch. It must be refreshed to show new data.

## Security
- app_read: reads data. With Row-Level Security, a member sees only their own profile, loans and reservations.
- app_write: handles loans, returns, reservations and members.
- admin_role: full access to tables.

## MongoDB
The book_catalog collection has 10,000 documents with description, tags, topics and relatedBooks. It has a unique index on isbn and a schema validator.

The queries cover:
- Search by topic, ISBN, subtopic and tags.
- Number of books per topic (aggregation).
- Related books with $lookup.

## Indexes

| Query | Index | Before | After |
|---|---|---:|---:|
| Q1: latest loans of a member | B-tree (member_id, borrowed_on DESC) | 102.266 ms | 0.422 ms |
| Q2a: fulfilled reservations | B-tree (title_id, status) | 1.946 ms | 0.353 ms |
| Q2b: pending reservations | B-tree (title_id, status) | 0.240 ms | 0.029 ms |
| Q3: titles by format | GIN (editions_formats) | 3.726 ms | 0.852 ms |

Indexes make these searches faster, but they use disk space and slow down writes.

## Citus bonus

| Query | Single node | Citus |
|---|---:|---:|
| Loans of one member | 1.181 ms | 5.383 ms |
| Top 10 members | 131.538 ms | 143.240 ms |
| Loans per month | 175.592 ms | 337.500 ms |

Citus was slower with this data size on one machine.

Note: all test loans have the same borrowed_on date, so the monthly result is not reliable until the script is fixed and run again.
