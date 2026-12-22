# Oracle SQL
Fresh installation only. Run from the repository root using an Oracle 21c SQL*Plus session connected as SYSDBA. Requires CDB ORCL (SID orcl) and the approved INFAPDB PDB and OMF data destination. Run `sqlplus -L / as sysdba @sql/check-oracle-ready.sql` first and stop on any error. Do not run the DDL until DBCA, OMF, RU/PAM, storage and privileges are reviewed; ZIP/OUI software-only install is not a running database. Each owner has a dedicated tablespace. Review exact PAM and privilege documentation first. Use long random ASCII alphanumeric passwords at hidden prompts; SQL*Plus substitution must not contain quotation marks or ampersands. Do not log passwords, publish real config, or grant DBA.

Fresh baseline creates only the shared PC domain, PC repository and EDC MRS owners. EDC joins Domain_PC; legacy INFA_EDC_DOMAIN/EDC_DOMAIN_TS may remain but are not prerequisites; never drop without DBA review. Test baseline does not create the B2B repository owner. Run create-b2b-repo.sql only when B2B assignment and compatibility are approved.

## Tablespace type and partial-run recovery

New repository DDL explicitly creates BIGFILE tablespaces with Oracle Managed Files; an 8 KiB SMALLFILE datafile cannot grow to 100/200 GiB. The original PC_DOMAIN_TS created before an ORA-03206 failure can remain SMALLFILE with its 20 GiB cap. Review actual data mount and workload before using the illustrative quotas/ceilings. For 10.5.6 and 10.5.11 confirm the actual Oracle edition, RU, client and PDB configuration against the product PAM; the lab may report Standard Edition 2 rather than the planned EE.

If the original create-repositories.sql failed specifically at PC_REPO_TS, inspect DBA_USERS, DBA_TABLESPACES, DBA_TS_QUOTAS and DBA_SYS_PRIVS in INFAPDB. Only if the PC domain block completed and both remaining core users/tablespaces are absent, run the readiness check and then:

```bash
sqlplus -L / as sysdba @sql/resume-after-pc-domain.sql
sqlplus -L / as sysdba @sql/validate-repositories.sql
```

The recovery script validates this precise starting state before any DDL; it does not drop existing objects or reset existing passwords. If it stops or fails, do not rerun blindly: review the updated database state and reconcile only missing statements.

## EDC profiling and optional DAA

Run create-profile.sql only for a fresh profiling owner. It includes CREATE PROCEDURE; the documented CREATE ANY INDEX privilege requires exact-release review and explicit DBA approval (commented out). See [EDC troubleshooting](../docs/05-edc.md).

For optional Data Asset Analytics, run `sqlplus -L / as sysdba @sql/create-edc-daa.sql` only after readiness and validation. It reuses an existing empty, online permanent BIGFILE EDC_DAA_TS if INFA_EDC_DAA is absent; stops if owner exists or tablespace is not suitable. Do not paste a multiline ACCEPT prompt: run via @file and enter 16–30 vault-generated ASCII letters/digits interactively when requested. This avoids the observed empty-password ORA-01741. DDL commits independently; if a failure occurs, inspect partial state before reconciliation. No DBA or unlimited tablespace grants. Review quotas and exact documentation.
