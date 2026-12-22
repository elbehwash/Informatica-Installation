WHENEVER SQLERROR EXIT SQL.SQLCODE
SET LINESIZE 180 PAGESIZE 100
ALTER SESSION SET CONTAINER=INFAPDB;
SHOW CON_NAME
SELECT parameter,value FROM nls_database_parameters WHERE parameter IN ('NLS_CHARACTERSET','NLS_NCHAR_CHARACTERSET');
SELECT username, account_status, default_tablespace FROM dba_users WHERE username IN ('INFA_PC_DOMAIN','INFA_PC_REPO','INFA_EDC_DOMAIN','INFA_EDC_MRS','INFA_EDC_PROFILE','INFA_EDC_DAA','INFA_B2B_REPO','INFA_B2B_ODS');
SELECT grantee,privilege FROM dba_sys_privs WHERE grantee LIKE 'INFA_%' ORDER BY grantee,privilege;
SELECT tablespace_name,bigfile,status FROM dba_tablespaces WHERE tablespace_name LIKE 'PC_%' OR tablespace_name LIKE 'EDC_%' OR tablespace_name LIKE 'B2B_%';
SELECT tablespace_name, ROUND(bytes/POWER(1024,3),2) current_gib, autoextensible, ROUND(maxbytes/POWER(1024,3),2) max_gib FROM dba_data_files WHERE tablespace_name IN ('PC_DOMAIN_TS','PC_REPO_TS','EDC_DOMAIN_TS','EDC_MRS_TS','EDC_PROFILE_TS','EDC_DAA_TS','B2B_REPO_TS','B2B_ODS_TS') ORDER BY tablespace_name;
-- Legacy INFA_EDC_DOMAIN is informational only; not required in shared Domain_PC.
SELECT grantee,granted_role FROM dba_role_privs WHERE grantee LIKE 'INFA_%' ORDER BY grantee,granted_role;
SELECT username,tablespace_name,ROUND(bytes/POWER(1024,3),2) used_gib,
 CASE WHEN max_bytes=-1 THEN 'UNLIMITED' ELSE TO_CHAR(ROUND(max_bytes/POWER(1024,3),2)) END quota_gib
 FROM dba_ts_quotas WHERE username LIKE 'INFA_%' ORDER BY username,tablespace_name;
SELECT action, status, description FROM dba_registry_sqlpatch ORDER BY action_time;
EXIT SUCCESS
