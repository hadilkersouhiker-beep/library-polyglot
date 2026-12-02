-- 02_logic.sql
-- 2 functions + 1 trigger

CREATE OR REPLACE FUNCTION fn_is_available(p_copy INT)
RETURNS BOOLEAN LANGUAGE sql STABLE AS $$
  SELECT COALESCE((SELECT status = 'available' FROM copy WHERE copy_id = p_copy), false);
$$;

CREATE OR REPLACE FUNCTION fn_overdue_days(p_loan BIGINT)
RETURNS INT LANGUAGE sql STABLE AS $$
  SELECT COALESCE(
    (SELECT GREATEST(0, COALESCE(returned_on, CURRENT_DATE) - due_on)
     FROM loan WHERE loan_id = p_loan),
    0
  );
$$;

CREATE OR REPLACE FUNCTION trg_loan_audit() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  INSERT INTO audit_log(table_name, operation, row_id, changed_by, details)
  VALUES (
    TG_TABLE_NAME,
    TG_OP,
    COALESCE(NEW.loan_id, OLD.loan_id),
    session_user,
    CASE TG_OP
      WHEN 'INSERT' THEN to_jsonb(NEW)
      WHEN 'UPDATE' THEN jsonb_build_object('old', to_jsonb(OLD), 'new', to_jsonb(NEW))
      WHEN 'DELETE' THEN to_jsonb(OLD)
    END
  );
  RETURN COALESCE(NEW, OLD);
END;
$$;

CREATE TRIGGER loan_audit
AFTER INSERT OR UPDATE OR DELETE ON loan
FOR EACH ROW EXECUTE FUNCTION trg_loan_audit();
