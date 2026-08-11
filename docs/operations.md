# Operations

## Health Checks

- Fetch the public Headscale `/health` endpoint.
- Confirm both tagged gateways are online with `headscale nodes list`.
- Inspect `docker compose ps` and recent logs in every project.
- Fetch the demo URL externally and confirm the expected response.

## Backup and Restore

Stop affected stacks for consistent filesystem snapshots. Protect backups as
secrets. Preserve Headscale `headscale_data`, VPS `traefik_letsencrypt`, both
`tailscale_state` volumes, all operator-owned `.env` files, and the customized
policy. Record exact image references with each backup.

Restore the recorded configuration and volumes on a clean host, start the same
pinned images, and verify Headscale health, node identity, certificates, ACLs,
and the demo route. A backup is not verified until it has been restored in a
disposable environment.

## Upgrades

Change one component at a time. Read upstream migration notes, update its tag
and digest together, validate, back up state, and test in a disposable
environment. Headscale configuration is version-sensitive. Upstream Headscale
does not officially support container deployment, so compare the configuration
against the exact release and treat this repository's tested matrix as the
support boundary.

## Key and Certificate Rotation

Create a new one-use tagged key, stop the affected gateway, and remove its
Tailscale state only after a verified backup. Register again, empty the key
file, confirm the tag, then remove the old node. Protect and back up Traefik's
ACME volume. Account-key or certificate recovery can interrupt all public
routes, so rehearse it separately.
