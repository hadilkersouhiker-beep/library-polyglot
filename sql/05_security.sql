-- 05_security.sql
-- Roles, GRANT/REVOKE, Row-Level Security

CREATE ROLE app_read   NOLOGIN;
CREATE ROLE app_write  NOLOGIN;
CREATE ROLE admin_role NOLOGIN;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL ROUTINES IN SCHEMA public FROM PUBLIC;

-- Read role: catalog + views + RLS-protected member/loan/reservation tables (no audit_log / librarian / person)
GRANT SELECT ON branch, category, title, author, title_author, copy,
                member, loan, reservation, v_active_loans, mv_loans_per_branch
  TO app_read;

-- Write role: catalog read + operational tables (audit_log populated via SECURITY DEFINER trigger)
GRANT SELECT ON branch, category, title, author, title_author,
                v_active_loans, mv_loans_per_branch
  TO app_write;
GRANT SELECT, INSERT, UPDATE ON loan, copy, member, reservation TO app_write;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO app_write;

-- Admin role: full access
GRANT ALL ON ALL TABLES IN SCHEMA public TO admin_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO admin_role;

-- Routine execution privileges
GRANT EXECUTE ON FUNCTION fn_is_available(INT), fn_overdue_days(BIGINT)
  TO app_read, app_write, admin_role;
GRANT EXECUTE ON PROCEDURE borrow_copy(INT, INT, INT), return_copy(INT)
  TO app_write, admin_role;

-- RLS: a member sees only their own loans, reservations, and member record
ALTER TABLE loan ENABLE ROW LEVEL SECURITY;

CREATE POLICY loan_own_rows ON loan
  FOR SELECT TO app_read
  USING (member_id = NULLIF(current_setting('app.member_id', true), '')::int);

CREATE POLICY loan_write_all ON loan
  FOR ALL TO app_write, admin_role
  USING (true) WITH CHECK (true);

ALTER TABLE reservation ENABLE ROW LEVEL SECURITY;

CREATE POLICY reservation_own_rows ON reservation
  FOR SELECT TO app_read
  USING (member_id = NULLIF(current_setting('app.member_id', true), '')::int);

CREATE POLICY reservation_write_all ON reservation
  FOR ALL TO app_write, admin_role
  USING (true) WITH CHECK (true);

ALTER TABLE member ENABLE ROW LEVEL SECURITY;

CREATE POLICY member_own_rows ON member
  FOR SELECT TO app_read
  USING (person_id = NULLIF(current_setting('app.member_id', true), '')::int);

CREATE POLICY member_write_all ON member
  FOR ALL TO app_write, admin_role
  USING (true) WITH CHECK (true);

-- Test:
--   SET ROLE app_read; SET app.member_id = '1'; SELECT * FROM loan;
-- 1. Switch to the read role and set member ID 1
-- SET ROLE app_read;
-- SET app.member_id = '1';

-- Shows only loans and profile data for member 1
-- SELECT * FROM loan;
-- SELECT * FROM v_active_loans;
-- SELECT * FROM member;

-- 2. Test denied actions (should fail due to insufficient privileges)
-- SELECT * FROM audit_log;
-- CALL borrow_copy(1, 3, 14);

-- 3. Return to the original role after testing
-- RESET ROLE;