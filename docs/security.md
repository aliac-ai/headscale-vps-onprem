# Security

## Threat Model

Primary threats are VPS compromise, stolen registration keys, published state,
over-broad tailnet policy, malicious container metadata, and exposed management
interfaces.

## Implemented Controls

- Short-lived, one-use, separately tagged gateway keys.
- Policy limited to VPS gateway access to on-premises TCP port 80.
- Traefik dashboard and insecure API disabled.
- Docker socket mounted read-only and container exposure denied by default.
- Images pinned by readable version and immutable manifest digest.
- Tree, history, domain, secret, configuration, and contract validation.
- Headscale gRPC bound to loopback; public TLS terminates at VPS Traefik.

Docker socket read access still exposes host metadata and is a privileged host
integration. Run only trusted containers or deploy a hardened socket proxy.
Compromise of VPS Traefik can expose certificate state and the permitted route
into the tailnet. Harden the host, restrict SSH, patch promptly, and protect the
ACME volume and backups.

Permit inbound VPS traffic only for required SSH, HTTP, and HTTPS. Replace used
key contents with empty mode-0600 sentinels, review nodes and tags regularly,
and require application authentication for real workloads. Follow the
[security policy](../SECURITY.md) for private reporting.
