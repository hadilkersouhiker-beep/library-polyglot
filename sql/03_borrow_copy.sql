-- 03_borrow_copy.sql | Owner: SQL-2
-- Critical operation. Anomaly prevented: double booking
-- (check-then-act race / lost update). Fix: SELECT ... FOR UPDATE row lock.

CREATE OR REPLACE PROCEDURE borrow_copy(p_member INT, p_copy INT, p_days INT DEFAULT 14)
LANGUAGE plpgsql AS $$
DECLARE
  v_status TEXT;
BEGIN
  SELECT status INTO v_status
  FROM copy WHERE copy_id = p_copy
  FOR UPDATE;                                 -- lock: other sessions wait

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Copy % does not exist', p_copy;
  END IF;

  IF v_status <> 'available' THEN
    RAISE EXCEPTION 'Copy % is not available (status: %)', p_copy, v_status;
  END IF;

  INSERT INTO loan(member_id, copy_id, borrowed_on, due_on)
  VALUES (p_member, p_copy, CURRENT_DATE, CURRENT_DATE + p_days);

  UPDATE copy SET status = 'borrowed' WHERE copy_id = p_copy;
END;
$$;

-- Demo: two psql sessions
--   A: BEGIN; CALL borrow_copy(1,1);        (do not commit yet)
--   B: BEGIN; CALL borrow_copy(2,1);        (blocks)
--   A: COMMIT;   -> B fails: not available
