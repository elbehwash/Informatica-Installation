# Source and target server media

The user specified the exact Linux x86_64 archives:

- 10.5.6: `informatica_1056_server_linux-x64.tar`
- 10.5.11: `informatica_10511_server_linux-x64.tar`

Obtain the licensed archives through the approved download source, plus exact release readmes and supporting EDC catalog/agent packages, Windows clients, and any certified B2B/DT/Axon media required. Do not infer the independent products' version names, or assume one tar contains every product or installer mode.

## Verification and staging

Under the approved Informatica software account on the staging host, with sufficient disk and a trusted copy of both archives:

```bash
MEDIA=/software/informatica
sha256sum "$MEDIA/10.5.6/informatica_1056_server_linux-x64.tar"
sha256sum "$MEDIA/10.5.11/informatica_10511_server_linux-x64.tar"
tar -tf "$MEDIA/10.5.6/informatica_1056_server_linux-x64.tar" | head -50
tar -tf "$MEDIA/10.5.11/informatica_10511_server_linux-x64.tar" | head -50
```

Compare checksums against approved download records. Review archive paths (no absolute paths, traversal or other unsafe entries) and release readmes; establish product entitlements and supported install/hotfix options before extracting. Stage into a new empty, service-owned directory not inside the live home. Never unpack a tar on top of the running application. For PUE use 10.5.6 full installation first; for existing GStats do not reinstall the source. Retain 10.5.6 source media for recovery.

```bash
mkdir -m 750 -p "$MEDIA/10.5.11/stage"
# Ensure stage is empty before proceeding.
tar -xf "$MEDIA/10.5.11/informatica_10511_server_linux-x64.tar" \
    -C "$MEDIA/10.5.11/stage"
find "$MEDIA/10.5.11/stage" -type f -name install.sh
```

Installer path and exact hotfix steps depend on confirmed media content. Follow 10.5.11 vendor instructions for each existing installation. If this package does not present the documented Apply HotFix mode for the relevant product/build, stop and request the correct package. Treat all node binaries, service/repository/catalog changes, Windows client and scanner packages as one coordinated compatibility plan. No media or actual checksum values are committed.
