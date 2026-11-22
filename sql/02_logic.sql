-- 02_logic.sql | Owner: SQL-1
-- 2 functions + 1 trigger

CREATE OR REPLACE FUNCTION fn_is_available(p_copy INT)
RETURNS BOOLEAN LANGUAGE sql STABLE AS $$
  SELECT COALESCE((SELECT status = 'available' FROM copy WHERE copy_id = p_copy), false);
$$;

CREATE OR REPLACE FUNCTION fn_overdue_days(p_loan BIGINT)
RETURNS INT LANGUAGE sql STABLE AS $$
  SELECT GREATEST(0, COALESCE(returned_on, CURRENT_DATE) - due_on)
  FROM loan WHERE loan_id = p_loan;
$$;

CREATE OR REPLACE FUNCTION trg_loan_audit() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO audit_log(table_name, operation, row_id, details)
  VALUES ('loan', TG_OP, NEW.loan_id, to_jsonb(NEW));
  RETURN NEW;
END;
$$;

CREATE TRIGGER loan_audit
AFTER INSERT OR UPDATE ON loan
FOR EACH ROW EXECUTE FUNCTION trg_loan_audit();
