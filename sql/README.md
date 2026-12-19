# Oracle SQL
Fresh installation only. Run from the repository root using an Oracle 19c SQL*Plus session connected as SYSDBA. Requires the approved INFAPDB PDB and OMF data destination. Each owner has a dedicated tablespace. Review exact PAM and privilege documentation first. Use long random ASCII alphanumeric passwords at hidden prompts; SQL*Plus substitution must not contain quotation marks or ampersands. Do not log passwords, publish real config, or grant DBA.

Test baseline does not create the B2B repository owner. Run create-b2b-repo.sql only when B2B assignment and compatibility are approved.
