-- 06_seed_perf.sql
-- Reference rows + volume via generate_series (~500k loans)

INSERT INTO branch(name, city)
SELECT 'Branch '||g, 'Constantine' FROM generate_series(1,10) g;

INSERT INTO category(name)
SELECT 'Category '||g FROM generate_series(1,20) g;

INSERT INTO title(isbn, name, category_id, publication_year, language, tags)
SELECT 'ISBN-'||g, 'Book '||g, 1 + (g % 20),
       1980 + (g % 45),
       (ARRAY['fr','ar','en'])[1 + g % 3],
       ARRAY[(ARRAY['novel','science','history','kids','poetry','tech'])[1 + g % 6],
             (ARRAY['classic','new','award','popular'])[1 + g % 4]]
FROM generate_series(1,2000) g;
INSERT INTO author(full_name)
SELECT 'Author '||g FROM generate_series(1,500) g;

INSERT INTO title_author(title_id, author_id)
SELECT t.title_id, a.author_id
FROM title t
JOIN author a ON a.author_id = 1 + (t.title_id % 500);


INSERT INTO title_author(title_id, author_id)
SELECT t.title_id, a.author_id
FROM title t
JOIN author a ON a.author_id = 1 + ((t.title_id * 7) % 500)
WHERE t.title_id % 4 = 0
ON CONFLICT DO NOTHING;
INSERT INTO copy(title_id, branch_id)
SELECT 1 + (g % 2000), 1 + (g % 10) FROM generate_series(1,5000) g;

INSERT INTO member(full_name, email, address)
SELECT 'Member '||g, 'member'||g||'@x.dz',
       ROW('Rue '||g, 'Constantine', '25000')::address_t
FROM generate_series(1,1000) g;

-- Disable audit trigger during bulk load (otherwise 500k extra rows)
ALTER TABLE loan DISABLE TRIGGER loan_audit;

WITH m AS (SELECT array_agg(person_id) a FROM member),
     c AS (SELECT array_agg(copy_id)  a FROM copy)
INSERT INTO loan(member_id, copy_id, borrowed_on, due_on, returned_on)
SELECT m.a[1 + floor(random()*cardinality(m.a))::int],
       c.a[1 + floor(random()*cardinality(c.a))::int],
       d, d + 14, d + (random()*20)::int          -- all returned: respects the unique active-loan index
FROM m, c, generate_series(1,500000),
     LATERAL (SELECT DATE '2024-01-01' + (random()*600)::int AS d) x;
     WITH m AS (SELECT array_agg(person_id) a FROM member),
     t AS (SELECT array_agg(title_id)  a FROM title)
INSERT INTO reservation(member_id, title_id, reserved_on, expires_on, status)
SELECT m.a[1 + floor(random()*cardinality(m.a))::int],
       t.a[1 + floor(random()*cardinality(t.a))::int],
       d, d + 7,
       (ARRAY['pending','fulfilled','cancelled','expired'])[1 + floor(random()*4)::int]
FROM m, t, generate_series(1,20000),
     LATERAL (SELECT DATE '2024-01-01' + (random()*600)::int AS d) x
ON CONFLICT DO NOTHING;

ALTER TABLE loan ENABLE TRIGGER loan_audit;
REFRESH MATERIALIZED VIEW mv_loans_per_branch;
ANALYZE;
