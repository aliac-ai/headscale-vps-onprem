# Overview

This project is a reference implementation for publishing a small set of
on-premises HTTP services through a public Linux VPS without opening inbound
ports on the on-premises network.

Headscale coordinates a private Tailscale network. Traefik terminates public TLS
on the VPS and discovers explicitly enabled containers on the on-premises host.
A pinned `traefik/whoami` container demonstrates the complete path without
relying on a private workload.

## Intended Use

- Small self-hosted environments and technical evaluations.
- One public Linux VPS and one on-premises Linux Docker host.
- HTTP and HTTPS services selected explicitly by Traefik labels.
- Operators who can manage DNS, Docker, TLS, and host security.

## Non-Goals

- Cloud provisioning or host operating system configuration.
- High availability, multi-region failover, or zero-downtime upgrades.
- Kubernetes, identity-provider integration, or end-user device management.
- A managed service or a substitute for an independent security review.

## Support Boundary

The repository maintains its Compose configuration, policy, validation, and
documentation. Upstream software behavior belongs to the respective Headscale,
Tailscale, Traefik, Docker, and demo projects. Upstream Headscale does not
officially support container deployment; this repository maintains and tests
that integration as a reference pattern.
