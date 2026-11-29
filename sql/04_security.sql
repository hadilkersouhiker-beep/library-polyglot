-- 04_security.sql | Owner: SQL-2
-- Roles, GRANT/REVOKE, Row-Level Security

CREATE ROLE app_read   NOLOGIN;
CREATE ROLE app_write  NOLOGIN;
CREATE ROLE admin_role NOLOGIN;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;

GRANT SELECT ON ALL TABLES IN SCHEMA public TO app_read;
GRANT SELECT, INSERT, UPDATE ON loan, copy, member TO app_write;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO app_write;
GRANT ALL ON ALL TABLES IN SCHEMA public TO admin_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO admin_role;
GRANT SELECT, INSERT, UPDATE ON loan, copy, member, reservation TO app_write;

-- RLS: a member sees only their own loans
ALTER TABLE loan ENABLE ROW LEVEL SECURITY;

CREATE POLICY loan_own_rows ON loan
  FOR SELECT TO app_read
  USING (member_id = current_setting('app.member_id', true)::int);

CREATE POLICY loan_write_all ON loan
  FOR ALL TO app_write, admin_role
  USING (true) WITH CHECK (true);

-- Test:
--   SET ROLE app_read; SET app.member_id = '1'; SELECT * FROM loan;
