-- 03_borrow_copy.sql
-- Critical operation. Anomaly prevented: double booking
-- (check-then-act race / lost update). Fix: SELECT ... FOR UPDATE row lock.

CREATE OR REPLACE PROCEDURE borrow_copy(p_member INT, p_copy INT, p_days INT DEFAULT 14)
LANGUAGE plpgsql AS $$
DECLARE
  v_title_id INT;
  v_status   TEXT;
BEGIN
  IF p_days IS NULL OR p_days <= 0 THEN
    RAISE EXCEPTION 'Loan duration must be a positive number of days (got %)', p_days;
  END IF;

  PERFORM 1 FROM member WHERE person_id = p_member;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Member % does not exist', p_member;
  END IF;

  SELECT title_id, status INTO v_title_id, v_status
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

  UPDATE reservation
  SET status = 'fulfilled'
  WHERE member_id = p_member
    AND title_id = v_title_id
    AND status = 'pending';
END;
$$;

CREATE OR REPLACE PROCEDURE return_copy(p_copy INT)
LANGUAGE plpgsql AS $$
DECLARE
  v_status  TEXT;
  v_loan_id BIGINT;
BEGIN
  SELECT status INTO v_status
  FROM copy WHERE copy_id = p_copy
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Copy % does not exist', p_copy;
  END IF;

  SELECT loan_id INTO v_loan_id
  FROM loan
  WHERE copy_id = p_copy AND returned_on IS NULL
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Copy % has no active loan (status: %)', p_copy, v_status;
  END IF;

  UPDATE loan
  SET returned_on = CURRENT_DATE
  WHERE loan_id = v_loan_id;

  UPDATE copy
  SET status = 'available'
  WHERE copy_id = p_copy;
END;
$$;

-- Demo: two psql sessions
--   A: BEGIN; CALL borrow_copy(1, 2, 14);        (do not commit yet)
--   B: BEGIN; CALL borrow_copy(1, 2, 14);       (blocks)
--   A: COMMIT;   -> B fails: not available

-- SELECT * FROM loan WHERE member_id = 1 AND copy_id = 3 ORDER BY loan_id DESC LIMIT 1;
-- SELECT copy_id, status FROM copy WHERE copy_id = 3;
-- SELECT * FROM reservation WHERE member_id = 1;