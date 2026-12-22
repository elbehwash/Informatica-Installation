# 11 — Mandatory TLS / PKI implementation

Use TLS from the first installation in this environment. A TLS-enabled UI alone is not sufficient: Oracle repository transport, internal domain communication, client connections, EDC and Axon API, B2B/WSH and partner endpoints require their own secure configuration. Use TLS 1.2 or later as supported by the exact builds, validated identity/chain, and an approved private enterprise CA. Do not use vendor default domain private keys.

## 1. Certificate and port plan

| Certificate / trust material | DNS identity / endpoints | Format / notes |
|---|---|---|
| Shared Domain_PC | inf-pc-edc-01.pue.local (gateway), inf-pc-edc-02.pue.local (worker), inf-pc-edc-03.pue.local (EDC gateway) | Same documented custom domain identity across joined nodes; SAN for actual domain hosts; separate Admin/WSH identity if required |
| EDC ICS / Catalog | inf-pc-edc-03.pue.local | Dedicated approved cluster/node/client and Catalog HTTPS certificate/trust material as required |
| Oracle listener / DB | inf-orc-ax.pue.local | Oracle wallet; TCPS 2484 proposed, TCPS exclusively for remote applications |
| Axon web UI | inf-orc-ax.pue.local | CRT/PEM plus matching web server key; HTTPS 9443 proposed |
| B2B web (if approved) and WSH integration | inf-pc-edc-01.pue.local, actual WSH host | B2B release-specific certificate store and endpoint; HTTPS port to be verified |
| Client trust | CA root/intermediate for each peer, domain PEM/JKS | Distribute trust only, never private signing keys |
| Axon PostgreSQL and EDC infrastructure | Installer-defined certified endpoints | Secure internal service transport and database TLS per exact product release |

Include additional approved VIPs or proxy names in SAN only when requested by DNS/load-balancer owner; separate host certificates for endpoints that have separate keys. Use the PUE internal CA that can issue certificates for pue.local; never use production customer private keys. Ensure CA policy permits the required EKUs; certs used as both server/client must be appropriate. No wildcard/shared key across unrelated products. Issue new certificates for the new FQDNs; prior CDP certificates are not valid for these identities. Use the assigned IPv4 addresses for firewall routing, not TLS URLs; certificate SANs must include the FQDNs. Only include an IP SAN if IP-based TLS access is explicitly approved and needed.

## 2. Request certificates before installations

On each appropriate host or approved protected PKI workstation, use the product owner and private working directory (example path; not in repository). Never store passwords in command args, scripts, Git or screenshots. Example PowerCenter domain CSR using the approved OL8 OpenSSL build (normally 1.1.1; verify `openssl version`); repeat for EDC, Oracle, Axon, B2B with corresponding names and allowed EKUs. The signed leaf must include exact SAN values. The CA signs the CSR, not the private key.

```bash
umask 077
WORKDIR="$HOME/infa-pki-pc"
mkdir -p "$WORKDIR"
chmod 700 "$WORKDIR"
cd "$WORKDIR"
openssl genpkey -algorithm RSA -aes-256-cbc -pkeyopt rsa_keygen_bits:3072 -out domain.key
openssl req -new -key domain.key -out domain.csr \
  -subj "/CN=inf-pc-edc-01.pue.local" \
  -addext "subjectAltName=DNS:inf-pc-edc-01.pue.local"
openssl req -in domain.csr -noout -text
```

Submit only CSR to CA; securely receive leaf.crt, intermediate.crt and root.crt through trusted channel. Verify CA fingerprints with PKI team. Before packaging:

```bash
openssl verify -CAfile root.crt -untrusted intermediate.crt leaf.crt
openssl x509 -in leaf.crt -noout -subject -issuer -dates -ext subjectAltName
openssl x509 -in leaf.crt -noout -checkhost inf-pc-edc-01.pue.local
# Compare leaf and private key public-key hashes (must match).
openssl pkey -in domain.key -pubout | openssl sha256
openssl x509 -in leaf.crt -pubkey -noout | openssl sha256
```

Use the same documented domain keystore/identity on all nodes belonging to that domain; transport securely via approved secrets management. Include SAN for each actual domain node hostname. Keep encryption key file distinct from TLS private keys. Use separate identity certificate for each unrelated domain/service.

## 3. Informatica JKS/PEM stores

Run using supported Java keytool (prefer bundled version once available). For PC and EDC domain material, the exact filenames matter. Use the same private key passphrase and JKS keystore/key password required by the 10.5.6 security guide. A CA bundle without private key is distributed to clients. If CA chain has multiple intermediates, import each individually.

```bash
cat intermediate.crt root.crt > ca-chain.pem
openssl pkcs12 -export -inkey domain.key -in leaf.crt -certfile ca-chain.pem \
  -name infa-domain -out domain.p12
keytool -importkeystore -srckeystore domain.p12 -srcstoretype PKCS12 \
  -destkeystore infa_keystore.jks -deststoretype JKS
# PEM identity must include private key and leaf/chain per 10.5.6 Security Guide.
cat domain.key leaf.crt intermediate.crt root.crt > infa_keystore.pem
keytool -importcert -alias root-ca -file root.crt -keystore infa_truststore.jks -storetype JKS
keytool -importcert -alias intermediate-ca -file intermediate.crt -keystore infa_truststore.jks -storetype JKS
keytool -importcert -alias domain-leaf -file leaf.crt -keystore infa_truststore.jks -storetype JKS
cat leaf.crt intermediate.crt root.crt > infa_truststore.pem
chmod 600 infa_keystore.jks infa_keystore.pem infa_truststore.jks domain.p12
keytool -list -v -keystore infa_keystore.jks
keytool -list -v -keystore infa_truststore.jks
```

Verify exact PEM key encoding, JKS private-key entry password and alias with the vendor 10.5.6 instructions and installer check; do not change file names. OpenSSL/Java versions may require CA-approved interoperable PKCS#12 encryption. Do not weaken ciphers or use `-legacy` arbitrarily. Create a dedicated separate Admin HTTPS keystore with one private-key entry and matching DNS identity; use same vendor file where explicitly supported. Stage under mode-0700 service-owned directory outside application home, e.g. /data/informatica/security/pc (EDC node uses the approved shared-domain material; separate ICS/Catalog service directories). On joined domain nodes the required filenames/directories and passwords must match; transfer only securely. Root CA/intermediate certs are not secret but store outside Git.

## 4. Oracle Database TCPS

Execute on inf-orc-ax.pue.local as oracle, after Oracle installation, database creation and certificate request. Initial loopback listener on 127.0.0.1:1521 is for local provisioning/registration only; do not bind TCP to the network. Use actual 21c `orabasehome` output and source the profile to set TNS_ADMIN; back up files inside that directory, not old home/network/admin. Never expose 1521 for app traffic. Example static, single-instance configuration uses an Oracle 21c wallet; use the [21c TLS guide](https://docs.oracle.com/en/database/oracle/oracle-database/21/dbseg/configuring-secure-sockets-layer-authentication.html) and verify the exact RU's TLS parameters and wallet layout. The examples use SSL_* / WALLET_LOCATION as documented for 21c. Do not mix in later-version TLS_* parameters unless documented for the actual RU.

Create a PKCS#12 identity from the DB's own signed certificate/key/CA chain, then import to a **new** empty wallet directory. Check `orapki wallet help` / `orapki wallet import_pkcs12` for this RU. Enter wallet/PKCS12 passwords only at prompts. The Oracle auto-login wallet must be readable only by the database owner.

```bash
umask 077
export WALLET_DIR=/u01/app/oracle/security/db-tls
mkdir -p "$WALLET_DIR"
chmod 700 "$WALLET_DIR"
orapki wallet create -wallet "$WALLET_DIR"
# Use Oracle-supported PKCS#12 file issued/prepared for the DB identity.
orapki wallet import_pkcs12 -wallet "$WALLET_DIR" -pkcs12file /secure/pki/db-identity.p12
orapki wallet display -wallet "$WALLET_DIR"
orapki wallet create -wallet "$WALLET_DIR" -auto_login
ls -l "$WALLET_DIR"
```

If import is unavailable or the wallet lacks a valid user certificate and trusted CA chain, create CSR/key inside the Oracle wallet using the supported Oracle 21c PKI method and import root/intermediate then signed certificate; stop until certificate SAN and identity are verified. Use same wallet for listener and database identity where documented, or approved per-PDB WALLET_ROOT layout. Do not conflate TLS wallet and TDE wallet. Back up originals of listener.ora/sqlnet.ora. Review the sample templates in config, merge only verified changes. Use TCPS address and server-side wallet config in both listener and sqlnet settings; server-auth one-way TLS with password-based schema authentication, unless mTLS is explicitly required. Set SSL_CLIENT_AUTHENTICATION=FALSE for one-way TLS with password-based authentication (use a later spelling only if explicitly documented for this exact RU). Do not disable server identity checking on clients.

```bash
# In maintenance window, after approved merged configuration:
lsnrctl reload LISTENER
lsnrctl status LISTENER
lsnrctl services LISTENER
ss -lnt | grep 2484
```

If wallet or address changes require restart, stop/start in approved window. Keep the sample local-only TCP endpoint for registration if needed. From CDB root use `ALTER SYSTEM SET LOCAL_LISTENER='(ADDRESS=(PROTOCOL=TCP)(HOST=127.0.0.1)(PORT=1521))' SCOPE=BOTH;` only if it matches the actual listener; `ALTER SYSTEM REGISTER;` then check service registration and actual socket binding. Do not allow remote TCP. Validate INFAPDB registered; use local SYSDBA, check open PDB, then ALTER SYSTEM REGISTER. Test externally with approved CA:

```bash
bash scripts/check-tls.sh inf-orc-ax.pue.local 2484 /secure/trust/ca-chain.pem
# OCI client with trust-only wallet and network config:
export TNS_ADMIN=/etc/oracle/network/admin
sqlplus INFA_PC_DOMAIN@INFAPDB
```

Set client trust-only wallet containing approved root/intermediate CA (or documented OS trust); native alias in config/tnsnames.ora.example uses PROTOCOL=TCPS, actual PDB service name and DN match. Replace example SSL_SERVER_CERT_DN with full CA-issued DN. No password in TNS. Verify SQL session protocol, not just port:

```sql
SELECT sys_context('USERENV','NETWORK_PROTOCOL') protocol,
       sys_context('USERENV','CON_NAME') pdb FROM dual;
```

Expect tcps and INFAPDB. Test each owner. Confirm plaintext 1521 blocked remotely, and invalid CA/hostname rejected. For the standalone PUE DB, restrict TCPS 2484 to 192.168.100.30/32 and 192.168.100.31/32, plus any separately approved client/admin source. Configure the actual active zone and verify 1521 is not exposed, following [Oracle installation](02-oracle-21c.md). Do not enable broad public listener access.

## 5. Informatica installer secure repositories

In PC and EDC installers (original gateway and nodes joining Domain_PC), select **secure communication**, **custom certificates**, HTTPS Administrator with separate identity as required, and **secure domain repository**. Enter DB truststore path/password through supported installer prompts; use driver-specific Oracle connection string:

```text
jdbc:Informatica:oracle://inf-orc-ax.pue.local:2484;ServiceName=INFAPDB;EncryptionMethod=SSL;HostNameInCertificate=inf-orc-ax.pue.local;ValidateServerCertificate=true
```

Verified against 10.5.11 security documentation; confirm identical properties with 10.5.6 shipped drivers and supported database truststore fields. Use for supported bundled JDBC driver only; thin JDBC needs documented Oracle TCPS descriptors. Secure the PC Repository Service and EDC Model Repository as well; configure native connections via TCPS TNS alias. Follow [native client configuration](15-oracle-native-client.md) on both PowerCenter nodes, including service-user trust and SQL session protocol verification; the temporary isolated TCP naming diagnostic is not accepted as TLS evidence. For Node_PC02, use [secure worker join](14-join-powercenter-node.md) with the active site's original encryption key plus the required existing TLS material. Configure DIS/profiling, B2B repositories and connector trust according to exact drivers. If a release cannot validate TCPS and identity, stop; no plaintext fallback.

Admin tools: enable HTTPS 8443 on each distinct domain host and test via approved CA. Configure PC secure Web Services Hub port/keystore, EDC catalog HTTPS port and client/resource TLS. For command tools and Windows clients set INFA_TRUSTSTORE to directory containing infa_truststore.jks and .pem. Where required, set INFA_TRUSTSTORE_PASSWORD to vendor-encrypted value (use documented pmpasswd from same build; protect shell history). Copy trust only. Confirm PC Developer/Repository Manager connects to secure gateway. For EDC managed cluster, use the release's secure cluster/catalog settings and supported certificate replacement; verify inter-service encryption and trust; no arbitrary replacement of cluster internals.

## 6. Axon and B2B

Axon installer: choose HTTPS, explicit CRT/PEM certificate and matching key, custom port 9443 if approved. If the selected release requires unencrypted service key, protect it on filesystem and via vault procedure; not Git. Trust EDC CA in Axon's supported trust configuration and trust Axon CA in EDC scanner configuration. Use secure PostgreSQL transport as supported by Axon release, particularly external PostgreSQL; do not claim every bundled local connection is encrypted until verified. Bind local-only components to approved networks, record any internal transport exceptions for security approval. Test web, broker and integration certs.

B2B: configure supported HTTPS/TLS in Operation Console/server and WSH URL, CA trust, secured repository connections (TCPS with supported driver), secure SFTP/HTTPS partner endpoints, authenticated clients. No plaintext HTTP/FTP or unverified peer. Two B2B nodes only after release supports required HA pattern; both use trusted endpoint identities.

## 7. Positive and negative validation

```bash
bash scripts/check-tls.sh inf-pc-edc-01.pue.local 8443 /secure/trust/ca-chain.pem
# EDC HTTPS only if installed: replace 8443 with the observed distinct port.
bash scripts/check-tls.sh inf-pc-edc-02.pue.local 8443 /secure/trust/ca-chain.pem
bash scripts/check-tls.sh inf-orc-ax.pue.local 9443 /secure/trust/ca-chain.pem
curl --cacert /secure/trust/ca-chain.pem -IL https://inf-pc-edc-01.pue.local:8443/
curl --cacert /secure/trust/ca-chain.pem -IL https://inf-orc-ax.pue.local:9443/
```

Use observed actual ports for EDC catalog, WSH, B2B and other web endpoints; don't mistake Admin port for catalog port. Check client trusts valid leaf and hostname, rejects wrong CA/expired/name mismatch, and requires TLS. Test Oracle TCPS SQL session, scanner, Axon onboarding, workflow and B2B partner event. Do not disable TLS to debug. After every upgrade and restart repeat tests. Track expiry and rotation schedule, backup keys/wallets and domain encryption keys securely, rotate with staged dual CA trust and recovery plan.

## EDC managed infrastructure and current TLS blocker

EDC shares Domain_PC but ICS and Catalog need their release-specific TLS configuration. ICS_EDC is unavailable with ICSServiceCommon_40003 / FileNotFoundException for /opt/informatica/ics/keystore.jks. See the [EDC repair procedure](05-edc.md), verify actual host/process identity/path and CA chain, and follow the documented 10.5.6 certificate-generation/import steps. Do not copy an unrelated domain/Tomcat keystore, make a blank keystore or disable TLS. Confirm actual ICS/Catalog HTTPS ports and use check-tls.sh with CA file and FQDN; 9076/9086 are planning examples only. Oracle TCP connectivity demonstrated in the lab is not accepted TCPS evidence. Record JDBC truststore validation for MRS, DIS profile and DAA.
