-- Fresh PUE bootstrap recovery only: the OLD core script completed INFA_PC_DOMAIN
-- and failed on CREATE TABLESPACE PC_REPO_TS with ORA-03206.
-- Does not drop/recreate or modify the completed domain owner.
-- Review capacity, run check-oracle-ready.sql, and inspect current objects first.
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET ECHO OFF VERIFY OFF FEEDBACK ON
SET SERVEROUTPUT ON
ALTER SESSION SET CONTAINER=INFAPDB;
SHOW CON_NAME
DECLARE
  n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM dba_users
    WHERE username='INFA_PC_DOMAIN' AND default_tablespace='PC_DOMAIN_TS'
      AND temporary_tablespace='TEMP' AND account_status='OPEN';
  IF n <> 1 THEN raise_application_error(-20011,'STOP: verify existing PC domain owner manually'); END IF;
  SELECT COUNT(*) INTO n FROM dba_tablespaces
    WHERE tablespace_name='PC_DOMAIN_TS' AND status='ONLINE';
  IF n <> 1 THEN raise_application_error(-20012,'STOP: PC_DOMAIN_TS not online'); END IF;
  SELECT COUNT(*) INTO n FROM dba_sys_privs
    WHERE grantee='INFA_PC_DOMAIN'
      AND privilege IN ('CREATE SESSION','CREATE TABLE','CREATE VIEW','CREATE SEQUENCE','CREATE SYNONYM');
  IF n <> 5 THEN raise_application_error(-20013,'STOP: PC domain grants incomplete; review manually'); END IF;
  SELECT COUNT(*) INTO n FROM dba_ts_quotas
    WHERE username='INFA_PC_DOMAIN' AND tablespace_name='PC_DOMAIN_TS' AND max_bytes=20*1024*1024*1024;
  IF n <> 1 THEN raise_application_error(-20014,'STOP: existing PC domain quota differs; review manually'); END IF;
  SELECT COUNT(*) INTO n FROM dba_users
    WHERE username IN ('INFA_PC_REPO','INFA_EDC_DOMAIN','INFA_EDC_MRS');
  IF n <> 0 THEN raise_application_error(-20015,'STOP: remaining owners already exist; reconcile manually'); END IF;
  SELECT COUNT(*) INTO n FROM dba_tablespaces
    WHERE tablespace_name IN ('PC_REPO_TS','EDC_DOMAIN_TS','EDC_MRS_TS');
  IF n <> 0 THEN raise_application_error(-20016,'STOP: remaining tablespaces already exist; reconcile manually'); END IF;
  DBMS_OUTPUT.PUT_LINE('PC domain preserved; remaining objects absent.');
END;
/
ACCEPT repo_pwd CHAR PROMPT 'Password for INFA_PC_REPO (ASCII letters/digits, vault-generated): ' HIDE
CREATE BIGFILE TABLESPACE PC_REPO_TS DATAFILE SIZE 5G AUTOEXTEND ON NEXT 256M MAXSIZE 100G;
CREATE USER INFA_PC_REPO IDENTIFIED BY "&repo_pwd"
 DEFAULT TABLESPACE PC_REPO_TS TEMPORARY TABLESPACE TEMP QUOTA 100G ON PC_REPO_TS;
UNDEFINE repo_pwd
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE SYNONYM TO INFA_PC_REPO;

ACCEPT repo_pwd CHAR PROMPT 'Password for INFA_EDC_DOMAIN (ASCII letters/digits, vault-generated): ' HIDE
CREATE BIGFILE TABLESPACE EDC_DOMAIN_TS DATAFILE SIZE 2G AUTOEXTEND ON NEXT 256M MAXSIZE 20G;
CREATE USER INFA_EDC_DOMAIN IDENTIFIED BY "&repo_pwd"
 DEFAULT TABLESPACE EDC_DOMAIN_TS TEMPORARY TABLESPACE TEMP QUOTA 20G ON EDC_DOMAIN_TS;
UNDEFINE repo_pwd
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE SYNONYM TO INFA_EDC_DOMAIN;

ACCEPT repo_pwd CHAR PROMPT 'Password for INFA_EDC_MRS (ASCII letters/digits, vault-generated): ' HIDE
CREATE BIGFILE TABLESPACE EDC_MRS_TS DATAFILE SIZE 5G AUTOEXTEND ON NEXT 256M MAXSIZE 100G;
CREATE USER INFA_EDC_MRS IDENTIFIED BY "&repo_pwd"
 DEFAULT TABLESPACE EDC_MRS_TS TEMPORARY TABLESPACE TEMP QUOTA 100G ON EDC_MRS_TS;
UNDEFINE repo_pwd
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE SYNONYM TO INFA_EDC_MRS;

EXIT SUCCESS
