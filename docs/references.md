# Official references and source limitations

Retrieve exact release PAMs and customer-entitled media before execution. Public material establishes workflows, not all specific certified combinations. Links to later 10.5.x guides inform similar workflows; exact 10.5.6 media/guide takes precedence.

## Oracle
- [21c Linux installation guide](https://docs.oracle.com/en/database/oracle/oracle-database/21/ladbi/)
- [21c Oracle Linux 8 requirements and kernel](https://docs.oracle.com/en/database/oracle/oracle-database/21/ladbi/supported-oracle-linux-8-distributions-for-x86-64.html)
- [21c official Linux x86-64 downloads (database-home ZIP and SHA-256)](https://www.oracle.com/database/technologies/oracle21c-linux-downloads.html)
- [21c image-based setup wizard and root scripts](https://docs.oracle.com/en/database/oracle/oracle-database/21/ladbi/running-oracle-universal-installer-to-install-oracle-database.html)
- [21c OL8 prerequisite RPM and OS preparation](https://docs.oracle.com/en/database/oracle/oracle-database/21/ladbi/installing-oracle-linux-with-public-yum-repository-support.html)
- [21c swap and server checklist](https://docs.oracle.com/en/database/oracle/oracle-database/21/ladbi/server-configuration-checklist-for-oracle-database-installation.html)
- [21c read-only home path changes](https://docs.oracle.com/en/database/oracle/oracle-database/21/ladbi/file-path-directory-changes-read-only-oracle-home.html)
- [21c Administrator's Guide / DBCA](https://docs.oracle.com/en/database/oracle/oracle-database/21/admin/)
- [21c Linux client guide](https://docs.oracle.com/en/database/oracle/oracle-database/21/lacli/)
- [Oracle Lifetime Support Policy chart](https://www.oracle.com/assets/lsp-tech-chart-069290.pdf) (21c innovation release, Premier Support ends July 2027 per October 2026 chart)
- [My Oracle Support (21c RU, OPatch and README)](https://support.oracle.com/)

## Informatica
- [Public 10.5.x Upgrade Planner (earlier 21c platform, PC repo, MRS and EDC support announcements)](https://success.informatica.com/upgrade-kit-10-5.html)
- [10.5.x EDC Upgrade Planner (PAM context)](https://success.informatica.com/upgrade-kit-10-5/Enterprise-Data-Catalog.html)
- [Product Availability Matrices](https://network.informatica.com/community/informatica-network/product-availability-matrices)
- [10.5.6 release notes](https://docs.informatica.com/content/dam/source/GUID-9/GUID-952D8DEB-763F-49CE-BFCD-F8150F3555AB/1/en/IN_1056_ReleaseNotes1056_en.pdf)
- [PowerCenter installation and upgrade planning](https://success.informatica.com/upgrade-kit-10-5/Power-Center.html)
- [Domain repository console wizard / connection string](https://docs.informatica.com/data-quality-and-governance/informatica-data-quality/10-5-11/installation-for-powercenter-and-data-quality/part-3--run-the-services-installer/install-informatica-services-in-console-mode/create-a-domain/domain-configuration-repository.html)
- [PowerCenter Oracle Repository requirements](https://docs.informatica.com/data-integration/powercenter/10-5-9/installation-for-powercenter-and-data-quality/part-2--before-you-install-the-services/prepare-for-application-services-and-databases/powercenter-repository-service/oracle-database-requirements.html)
- [EDC Upgrade Planner](https://success.informatica.com/upgrade-kit-10-5/Enterprise-Data-Catalog.html)
- [Informatica Cluster Service workflow](https://docs.informatica.com/data-integration/common-content-for-data-integration/10-5-9/application-service-guide/informatica-cluster-service/overview/informatica-cluster-service-workflow.html)
- [Creating Catalog Service](https://docs.informatica.com/data-engineering/common-content-for-data-engineering/10-5-3/application-service-guide/catalog-service/creating-a-catalog-service.html)
- [B2B DX 10.5.3 Installation and Configuration Guide (reference; check actual release)](https://docs.informatica.com/content/dam/source/GUID-E/GUID-E5877F86-3734-404D-B412-2BF45A9A2D5B/19/en/DX_1053_B2BDataExchangeInstallationAndConfigurationGuide_en.pdf)
- [10.5.11 upgrade paths](https://docs.informatica.com/data-catalog/enterprise-data-catalog/10-5-11/what-s-new-and-changed--10-5-11-/part-11--version-10-5-1---10-5-1-1/10-5-1-important-notices/informatica-installer/upgrade-paths.html)
- [EDC catalog backup validation before hotfix](https://docs.informatica.com/data-catalog/enterprise-data-catalog/10-5-11/what-s-new-and-changed--10-5-11-/part-11--version-10-5-1---10-5-1-1/10-5-1-important-notices/informatica-installer/enterprise-data-catalog.html)

**Reviewed:** 2026-12-19. Exact Informatica PAM attachments, B2B release combinations and licensed installer payloads were not available. No claim of production certification is made.

## TLS and Axon sources
- [Informatica 10.5.6 Security Guide](https://docs.informatica.com/content/dam/source/GUID-4/GUID-4B4BADBE-A550-4D38-A746-03239F2C140C/52/en/IN_1056_SecurityGuide_en.pdf)
- [Secure Repository JDBC connection strings (10.5.11; verify 10.5.6 driver)](https://docs.informatica.com/data-quality-and-governance/informatica-data-quality/10-5-11/installation-for-powercenter-and-data-quality/part-2--before-you-install-the-services/record-information-for-installer-prompts/connection-string-to-a-secure-database.html)
- [Oracle 21c TLS configuration](https://docs.oracle.com/en/database/oracle/oracle-database/21/dbseg/configuring-secure-sockets-layer-authentication.html)
- [Oracle wallet orapki utility](https://docs.oracle.com/en/database/oracle/oracle-database/21/dbseg/stong-authentication-administration-tools.html)
- [Axon HTTPS login (7.3.8 reference; confirm selected build)](https://docs.informatica.com/data-quality-and-governance/axon-data-governance/7-3-8/installation-guide/after-you-run-the-installer/log-in-to-axon.html)
- [Axon PostgreSQL backup](https://docs.informatica.com/data-quality-and-governance/axon-data-governance/7-3-8/upgrade-guide/before-you-upgrade/back-up-database.html)
- [Informatica Axon/EDC integration accelerator](https://success.informatica.com/learning-path/solution-accelerators/axon-edc-integration-and-axon-data-marketplace.html)

Axon documents from different point releases are workflow guidance, not evidence of certified interoperability.

## EDC shared-domain recovery and infrastructure

- [10.5.6 Application Service Guide](https://docs.informatica.com/content/dam/source/GUID-8/GUID-8287477A-2512-4F6C-9E49-085AE13EE9BC/47/en/IN_1056_ApplicationServiceGuide_en.pdf).
- [10.5.1 Enterprise Data Preparation installation](https://docs.informatica.com/content/dam/source/GUID-7/GUID-70BA3C12-3E77-46E2-A45E-9DF9EDF061A3/5/en/IN_1051_InstallationForEnterpriseDataPreparation_en.pdf) — adjacent-release example for managed infrastructure, DAA and TLS; confirm exact 10.5.6 implementation.
- [ICS SSL 10.5 and later](https://knowledge.informatica.com/s/article/Enabling-SSL-for-ICS-in-1050-or-later-versions?language=en_US).
- [Historical 10.4.0 release notes](https://docs.informatica.com/content/dam/source/GUID-B/GUID-B7717433-A952-44DA-8833-25878E76FE40/1/en/IN_1040_ReleaseNotes_en.pdf) — registration workaround; obtain exact 10.5.6 support procedure.
- [10.5 Administrator Guide](https://docs.informatica.com/content/dam/source/GUID-F/GUID-F90CEB67-605B-4B16-8714-214B54686DA0/40/en/IN_105_AdministratorGuide_en.pdf) — gateway roles and log directory.
- [10.5 PowerCenter/Data Quality installation](https://docs.informatica.com/content/dam/source/GUID-4/GUID-41956D41-73C2-44E5-84A2-8E315824CFE8/4/en/IN_105_InstallationForPowerCenterAndDataQuality_en.pdf) — profiling Oracle privileges.
- [Oracle SQL*Plus ACCEPT](https://docs.oracle.com/en/database/oracle/oracle-database/21/sqpug/ACCEPT.html) — separate interactive hidden password input.
