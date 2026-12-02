-- 06_seed_perf.sql
-- Reference rows + volume via generate_series (~500k loans)

INSERT INTO branch(name, city)
SELECT 'Branch '||g, 'Constantine' FROM generate_series(1,10) g;

INSERT INTO category(name)
VALUES
  -- Informatique (1..10)
  ('Databases'),
  ('Programming'),
  ('Artificial Intelligence'),
  ('Computer Networks'),
  ('Software Engineering'),
  ('Cybersecurity'),
  ('Web Development'),
  ('Operating Systems'),
  ('Data Science'),
  ('Algorithms'),
  -- Bibliothèque générale (11..20)
  ('Literature'),
  ('History'),
  ('Science'),
  ('Philosophy'),
  ('Education'),
  ('Poetry'),
  ('Geography'),
  ('Psychology'),
  ('Children''s Books'),
  ('Arts');

WITH cat_def(ord, name, tags) AS (
  VALUES
    ( 1, 'Databases',               ARRAY['Databases', 'SQL', 'MongoDB', 'Data Modeling']),
    ( 2, 'Programming',             ARRAY['Programming', 'Python', 'Java', 'C++']),
    ( 3, 'Artificial Intelligence', ARRAY['Artificial Intelligence', 'Machine Learning', 'Neural Networks']),
    ( 4, 'Computer Networks',       ARRAY['Computer Networks', 'Network Protocols', 'Internet']),
    ( 5, 'Software Engineering',    ARRAY['Software Engineering', 'Design Patterns', 'Software Testing']),
    ( 6, 'Cybersecurity',           ARRAY['Cybersecurity', 'Data Protection', 'Network Security']),
    ( 7, 'Web Development',         ARRAY['Web Development', 'HTML', 'CSS', 'JavaScript']),
    ( 8, 'Operating Systems',       ARRAY['Operating Systems', 'Linux', 'Process Management']),
    ( 9, 'Data Science',            ARRAY['Data Science', 'Data Analysis', 'Statistics']),
    (10, 'Algorithms',              ARRAY['Algorithms', 'Sorting', 'Searching']),
    (11, 'Literature',              ARRAY['Literature', 'Novels', 'Short Stories']),
    (12, 'History',                 ARRAY['History', 'World History', 'Ancient History']),
    (13, 'Science',                 ARRAY['Science', 'Physics', 'Chemistry', 'Biology']),
    (14, 'Philosophy',              ARRAY['Philosophy', 'Ethics', 'Logic']),
    (15, 'Education',               ARRAY['Education', 'Learning', 'Teaching']),
    (16, 'Poetry',                  ARRAY['Poetry', 'Classical Poetry', 'Modern Poetry']),
    (17, 'Geography',               ARRAY['Geography', 'Countries', 'Environment']),
    (18, 'Psychology',              ARRAY['Psychology', 'Human Behavior', 'Cognition']),
    (19, 'Children''s Books',       ARRAY['Children''s Books', 'Stories', 'Fairy Tales']),
    (20, 'Arts',                    ARRAY['Arts', 'Painting', 'Music'])
),
cats AS (
  SELECT cd.ord, c.category_id, cd.tags
  FROM cat_def cd
  JOIN category c ON c.name = cd.name
)
INSERT INTO title(isbn, name, category_id, publication_year, language, tags)
SELECT 'ISBN-'||g,
       'Book '||g,
       cats.category_id,
       1980 + (g % 45),
       (ARRAY['fr','ar','en'])[1 + (g % 3)],
       cats.tags
FROM generate_series(1,10000) g
JOIN cats
  ON cats.ord = CASE
                  WHEN g <= 5000 THEN 1 + ((g - 1) % 10)
                  ELSE 11 + ((g - 5001) % 10)
                END;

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

WITH t AS (SELECT array_agg(title_id ORDER BY title_id) a FROM title),
     b AS (SELECT array_agg(branch_id ORDER BY branch_id) a FROM branch)
INSERT INTO copy(title_id, branch_id)
SELECT t.a[1 + ((g * 2) % cardinality(t.a))],
       b.a[1 + (g % cardinality(b.a))]
FROM t, b, generate_series(1,5000) g;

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
