-- Optional Catalog Data Asset Analytics. Run via @file, not a pasted ACCEPT block.
-- Only for an absent owner and absent or empty, online BIGFILE EDC_DAA_TS.
-- Check licensing/PAM, OMF, disk budget, exact grants and backup first.
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET ECHO OFF VERIFY OFF FEEDBACK ON SERVEROUTPUT ON
ALTER SESSION SET CONTAINER=INFAPDB;
SHOW CON_NAME
DECLARE
  n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM dba_users WHERE username='INFA_EDC_DAA';
  IF n <> 0 THEN raise_application_error(-20021,'STOP: DAA owner exists; inspect rather than recreate'); END IF;
  SELECT COUNT(*) INTO n FROM dba_tablespaces WHERE tablespace_name='EDC_DAA_TS';
  IF n = 1 THEN
    SELECT COUNT(*) INTO n FROM dba_tablespaces WHERE tablespace_name='EDC_DAA_TS'
      AND bigfile='YES' AND status='ONLINE' AND contents='PERMANENT';
    IF n <> 1 THEN raise_application_error(-20022,'STOP: inspect existing DAA tablespace type/status'); END IF;
    SELECT COUNT(*) INTO n FROM dba_segments WHERE tablespace_name='EDC_DAA_TS';
    IF n <> 0 THEN raise_application_error(-20023,'STOP: existing DAA tablespace contains segments'); END IF;
    SELECT COUNT(*) INTO n FROM dba_users WHERE default_tablespace='EDC_DAA_TS';
    IF n <> 0 THEN raise_application_error(-20024,'STOP: tablespace is assigned to another user'); END IF;
    SELECT COUNT(*) INTO n FROM dba_ts_quotas WHERE tablespace_name='EDC_DAA_TS';
    IF n <> 0 THEN raise_application_error(-20025,'STOP: existing quota on DAA tablespace; inspect first'); END IF;
    DBMS_OUTPUT.PUT_LINE('Existing empty DAA tablespace will be reused. Verify actual file ceiling.');
  END IF;
END;
/
ACCEPT daa_pwd CHAR PROMPT 'Password for INFA_EDC_DAA (unique 16-30 ASCII letters/digits): ' HIDE
-- Substitution is intended only for ASCII letters/digits; do not enter punctuation.
DECLARE
  n NUMBER;
BEGIN
  IF NOT REGEXP_LIKE('&daa_pwd','^[A-Za-z0-9]{16,30}$') OR '&daa_pwd' IS NULL THEN
    raise_application_error(-20026,'STOP: password empty or invalid format');
  END IF;
  SELECT COUNT(*) INTO n FROM dba_tablespaces WHERE tablespace_name='EDC_DAA_TS';
  IF n = 0 THEN
    EXECUTE IMMEDIATE 'CREATE BIGFILE TABLESPACE EDC_DAA_TS DATAFILE SIZE 2G AUTOEXTEND ON NEXT 256M MAXSIZE 20G';
  END IF;
END;
/
CREATE USER INFA_EDC_DAA IDENTIFIED BY "&daa_pwd"
 DEFAULT TABLESPACE EDC_DAA_TS TEMPORARY TABLESPACE TEMP QUOTA 20G ON EDC_DAA_TS;
UNDEFINE daa_pwd
-- Documented DAA Oracle grants (verify exact release/edition).
GRANT CONNECT, RESOURCE TO INFA_EDC_DAA;
GRANT CREATE VIEW, CREATE MATERIALIZED VIEW TO INFA_EDC_DAA;
EXIT SUCCESS
