-- Read-only checkpoints for a new Oracle 21c PUE database.
-- Run from CDB$ROOT as SYSDBA before executing repository DDL.
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON
SELECT instance_name, status, version_full FROM v$instance;
SELECT name, open_mode, cdb, log_mode FROM v$database;
SHOW PDBS
DECLARE
  n NUMBER;
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME') <> 'CDB$ROOT' THEN
    raise_application_error(-20001,'Connect as SYSDBA to CDB$ROOT first');
  END IF;
  SELECT COUNT(*) INTO n FROM v$database
    WHERE name='ORCL' AND cdb='YES' AND open_mode='READ WRITE';
  IF n <> 1 THEN raise_application_error(-20002,'Expected open read-write ORCL CDB'); END IF;
  SELECT COUNT(*) INTO n FROM v$instance
    WHERE version_full LIKE '21.%' AND status='OPEN' AND instance_name='orcl';
  IF n <> 1 THEN raise_application_error(-20003,'Expected an open Oracle 21c instance named orcl'); END IF;
  SELECT COUNT(*) INTO n FROM v$pdbs
    WHERE name='INFAPDB' AND open_mode='READ WRITE';
  IF n <> 1 THEN raise_application_error(-20004,'Expected INFAPDB open read write'); END IF;
END;
/
ALTER SESSION SET CONTAINER=INFAPDB;
SHOW PARAMETER db_create_file_dest
SELECT parameter,value FROM nls_database_parameters
  WHERE parameter IN ('NLS_CHARACTERSET','NLS_NCHAR_CHARACTERSET');
DECLARE
  n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM v$parameter
    WHERE name='db_create_file_dest' AND value IS NOT NULL;
  IF n <> 1 THEN raise_application_error(-20005,'OMF destination must be set and verified'); END IF;
  SELECT COUNT(*) INTO n FROM nls_database_parameters
    WHERE (parameter='NLS_CHARACTERSET' AND value='AL32UTF8')
       OR (parameter='NLS_NCHAR_CHARACTERSET' AND value='AL16UTF16');
  IF n <> 2 THEN raise_application_error(-20006,'Expected AL32UTF8/AL16UTF16'); END IF;
END;
/
PROMPT READY: database structural checks passed; verify actual storage, patch/PAM, backup and TCPS separately.
EXIT SUCCESS
