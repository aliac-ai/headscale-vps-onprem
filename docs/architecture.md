# Architecture

## Request Flow

```mermaid
flowchart LR
    Client[Public client] -->|HTTPS| PublicTraefik[Traefik on VPS]
    PublicTraefik -->|HTTP over tailnet| VPS[VPS Tailscale gateway]
    VPS -->|Headscale coordinated tunnel| OnPrem[On-premises Tailscale gateway]
    OnPrem -->|Shared network namespace| Traefik[Traefik]
    Traefik -->|Docker network| Demo[Demo service]
    Headscale[Headscale control server] -. coordination .-> VPS
    Headscale -. coordination .-> OnPrem
```

The VPS Traefik instance preserves the public `Host` header. The on-premises
Traefik instance uses that header to select the demo router. Traffic travels
directly between
Tailscale nodes after coordination when network conditions permit. Headscale is
not an application traffic relay.

## Components

- `headscale-server`: Headscale with SQLite state and a file policy.
- `vps-proxy`: Tailscale and Traefik sharing one network namespace.
- `onprem-proxy`: Tailscale and Traefik sharing one network namespace.
- `onprem-services`: the public demo workload on an external Docker network.

## Trust Boundaries

The public boundary ends at VPS Traefik on TCP ports 80 and 443. Its dashboard
and insecure API are disabled. Headscale is reachable publicly only through a
label-defined HTTPS router.

The tailnet policy permits `tag:vps-gateway` to reach only
`tag:onprem-gateway` on TCP port 80. Traefik sees the Docker socket read-only,
which still grants broad metadata visibility and must be treated as a privileged
host integration. Only containers carrying `traefik.enable=true` are exposed.

## DNS

Public DNS records for the Headscale and demo hostnames point to the VPS. The
private Headscale DNS suffix is independent and must not equal the public
application domain. The VPS gateway accepts tailnet DNS; the on-premises gateway
does not replace the host resolver.

## Failure Behavior

If Headscale is temporarily unavailable, established direct Tailscale sessions
may continue, but new coordination and authentication fail. If either gateway
or proxy is unavailable, public application traffic stops. There is no automatic
failover in this reference implementation.
