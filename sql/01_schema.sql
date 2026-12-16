-- 01_schema.sql
-- Schema: composite type, array, inheritance, 3NF tables, constraints

CREATE TYPE address_t AS (street TEXT, city TEXT, zip TEXT);--This creates a new data type that holds three values together. Think of a box with three compartments. Later, a column can have this type, just like a column can be INT or TEXT.

CREATE TABLE branch (
  branch_id SERIAL PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  city TEXT NOT NULL
);

CREATE TABLE category (
  category_id SERIAL PRIMARY KEY,
  name TEXT NOT NULL UNIQUE
);

CREATE TABLE title (
  title_id SERIAL PRIMARY KEY,
  isbn TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  category_id INT NOT NULL REFERENCES category,
  publication_year INT CHECK (publication_year BETWEEN 1400 AND 2100),
  language TEXT NOT NULL DEFAULT 'fr' CHECK (language IN ('fr','ar','en')),
  editions_formats TEXT[] NOT NULL DEFAULT '{}' -- array column
);
CREATE TABLE author (
  author_id SERIAL PRIMARY KEY,
  full_name TEXT NOT NULL
);

CREATE TABLE title_author (
  title_id  INT NOT NULL REFERENCES title,
  author_id INT NOT NULL REFERENCES author,
  PRIMARY KEY (title_id, author_id)
);

CREATE TABLE copy (
  copy_id SERIAL PRIMARY KEY,
  title_id INT NOT NULL REFERENCES title,
  branch_id INT NOT NULL REFERENCES branch,
  status TEXT NOT NULL DEFAULT 'available'
    CHECK (status IN ('available','borrowed','lost'))
);

-- Inheritance: person -> member / librarian
-- NB: PK/UNIQUE/FK are NOT inherited, so we redeclare them in each child.
CREATE SEQUENCE person_id_seq;

CREATE TABLE person (
  person_id INT NOT NULL DEFAULT nextval('person_id_seq'),
  full_name TEXT NOT NULL,
  email TEXT NOT NULL,
  address address_t
);
ALTER SEQUENCE person_id_seq OWNED BY person.person_id;

CREATE TABLE member (
  joined_on DATE NOT NULL DEFAULT CURRENT_DATE,
  PRIMARY KEY (person_id),
  UNIQUE (email)
) INHERITS (person);

CREATE TABLE librarian (
  branch_id INT NOT NULL REFERENCES branch,
  hired_on DATE NOT NULL DEFAULT CURRENT_DATE,
  PRIMARY KEY (person_id),
  UNIQUE (email)
) INHERITS (person);

-- Main event table
CREATE TABLE loan (
  loan_id BIGSERIAL PRIMARY KEY,
  member_id INT NOT NULL REFERENCES member(person_id),
  copy_id INT NOT NULL REFERENCES copy,
  borrowed_on DATE NOT NULL DEFAULT CURRENT_DATE,
  due_on DATE NOT NULL,
  returned_on DATE,
  CHECK (due_on >= borrowed_on),
  CHECK (returned_on IS NULL OR returned_on >= borrowed_on)
);
CREATE TABLE reservation (
  reservation_id BIGSERIAL PRIMARY KEY,
  member_id INT NOT NULL REFERENCES member(person_id),
  title_id  INT NOT NULL REFERENCES title,
  reserved_on DATE NOT NULL DEFAULT CURRENT_DATE,
  expires_on  DATE NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending','fulfilled','cancelled','expired')),
  CHECK (expires_on >= reserved_on)
);
-- Safety net: a copy can have only one active loan
CREATE UNIQUE INDEX uq_one_active_loan_per_copy
  ON loan(copy_id) WHERE returned_on IS NULL;

-- Safety net: a member can have at most one pending reservation per title
CREATE UNIQUE INDEX uq_one_pending_reservation_per_member_title
  ON reservation(member_id, title_id) WHERE status = 'pending';

CREATE TABLE audit_log (
  audit_id BIGSERIAL PRIMARY KEY,
  table_name TEXT NOT NULL,
  operation TEXT NOT NULL,
  row_id BIGINT,
  changed_by TEXT NOT NULL DEFAULT current_user,
  changed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  details JSONB
);
