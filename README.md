<!-- markdownlint-disable MD033 MD041 -->

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)"
      srcset="assets/aliac/aliac-logo-dark.svg">
    <source media="(prefers-color-scheme: light)"
      srcset="assets/aliac/aliac-logo-light.svg">
    <img src="assets/aliac/aliac-logo-light.svg" width="360" alt="Aliac">
  </picture>

  <h1>Headscale VPS to On-Premises Gateway</h1>

  <p>
    <strong>Publish selected on-premises services through a public VPS<br>
    without opening inbound ports at the private site.</strong>
  </p>

  <p>
    <a href="LICENSE">
      <img src="https://img.shields.io/badge/license-Apache--2.0-0066cc.svg"
        alt="License: Apache-2.0">
    </a>
    <a href="https://github.com/aliac-ai/headscale-vps-onprem/releases">
      <img src="https://img.shields.io/github/v/release/aliac-ai/headscale-vps-onprem?sort=semver&amp;display_name=tag&amp;label=release"
        alt="Latest release">
    </a>
    <a href="https://github.com/aliac-ai/headscale-vps-onprem/actions/workflows/validate.yml">
      <img src="https://github.com/aliac-ai/headscale-vps-onprem/actions/workflows/validate.yml/badge.svg?branch=develop"
        alt="Validation workflow">
    </a>
  </p>

  <p>
    <a href="docs/deployment.md">Deploy</a> |
    <a href="docs/architecture.md">Architecture</a> |
    <a href="docs/security.md">Security</a> |
    <a href="docs/releases.md">Releases</a> |
    <a href="https://aliac.eu">Aliac</a>
  </p>
</div>

<!-- markdownlint-enable MD033 MD041 -->

---

<!-- markdownlint-disable MD033 -->

<p align="center">
  <a href="docs/architecture.md">
    <img src="assets/architecture.svg" width="100%"
      alt="Public request path through the VPS and private tailnet">
  </a>
</p>

<!-- markdownlint-enable MD033 -->

## Why this exists

Publishing a service from a private site usually means opening a firewall port,
placing an application directly on the internet, or depending on a proprietary
tunnel. This repository provides another path: a small public VPS handles TLS
and ingress while Headscale and Tailscale carry application traffic to a
selected service on the private host.

The result is a complete, inspectable reference implementation. It uses public
images, reserved example domains, explicit access rules, and configuration that
can be rendered and tested before deployment.

## What you get

| Capability | Implementation |
| --- | --- |
| Public HTTPS | Traefik on the VPS with ACME HTTP-01 and forced HTTPS. |
| Private transport | Two Tailscale gateways coordinated by Headscale. |
| Service discovery | MagicDNS between gateways and Traefik labels on-site. |
| Restricted access | Tailnet policy permits only private gateway TCP 80. |
| Reproducible inputs | Images are pinned by version and manifest digest. |
| Release evidence | Static validation plus a live disposable rehearsal. |

The repository includes one `traefik/whoami` service to prove the complete
request path without relying on a private workload.

## Architecture

```text
Public client
  -> VPS Traefik (TLS and public routing)
  -> VPS Tailscale gateway
  -> Headscale-managed tailnet
  -> on-premises Tailscale gateway
  -> on-premises Traefik
  -> explicitly enabled service
```

Headscale coordinates the two gateway nodes. It is not in the application data
path. The on-premises firewall does not accept inbound application traffic.

Read [the architecture guide](docs/architecture.md) for network namespaces,
trust boundaries, DNS behavior, and failure modes.

## Quick start

You need a Linux VPS, a Linux host at the private site, Docker Engine with the
Compose plugin, public DNS control, and permission to create Headscale keys.

Clone the repository:

```bash
git clone https://github.com/aliac-ai/headscale-vps-onprem.git
cd headscale-vps-onprem
```

Validate the snapshot before supplying deployment values:

```bash
scripts/validate.sh
```

On an otherwise idle Linux Docker host, maintainers can run the disposable live
rehearsal:

```bash
scripts/smoke-test.sh
```

The rehearsal creates two gateways, verifies public HTTPS routing and the
negative ACL case, recreates both gateways without retained authentication
keys, restores Headscale state, and removes its Docker resources.

Continue with the [deployment runbook](docs/deployment.md). It covers DNS,
configuration files, one-use keys, startup order, verification, and rollback.

## Project layout

| Path | Responsibility |
| --- | --- |
| `headscale-server/` | Control plane, SQLite state, DNS, and access policy. |
| `vps-proxy/` | Public Traefik and the VPS Tailscale gateway. |
| `onprem-proxy/` | Private Tailscale gateway and service-facing Traefik. |
| `onprem-services/` | Public Whoami reference workload. |
| `scripts/` | Validation, smoke rehearsal, publication, and release checks. |
| `tests/` | Shell contracts and disposable Compose fixtures. |
| `docs/` | Deployment, operations, security, and maintainer documentation. |

## Tested stack

| Component | Tested version |
| --- | --- |
| Headscale | 0.29.1 |
| Tailscale container | 1.98.9 |
| Traefik | 3.7.1 |
| Traefik Whoami | 1.11.0 |
| Docker Engine | 29.2.0 |
| Docker Compose | 5.0.2 |

These are verified versions, not implied minimums. Upstream Headscale does not
officially support container deployment. This repository maintains and tests
that integration within the documented version matrix.

## Security model

- Public ingress binds only TCP ports 80 and 443 on the VPS.
- The Traefik dashboard and insecure API are disabled.
- The Docker provider denies container exposure by default.
- Headscale tags restrict the VPS gateway to the intended private port.
- Gateway registration uses separate, short-lived, one-use keys.
- Used key files become empty mode-0600 sentinels for safe recreation.
- Tree, credential, domain, configuration, and release contracts run in CI.

The Docker socket remains a privileged integration even when mounted read-only.
Review the [security model](docs/security.md) and
[security policy](SECURITY.md) before exposing a real service.

## Status and releases

`v0.1.0` is the first public preview. Local validation, CI, the public Git
history scan, and the disposable live deployment rehearsal pass. This preview
does not claim a clean-host public DNS and ACME rehearsal. Operators migrating
an earlier private copy must rotate any credentials previously used with it.

See [release compatibility and procedure](docs/releases.md) and the
[changelog](docs/changelog.md).

## Documentation

- [Overview](docs/overview.md)
- [Architecture](docs/architecture.md)
- [Configuration](docs/configuration.md)
- [Deployment](docs/deployment.md)
- [Operations](docs/operations.md)
- [Security](docs/security.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Releases](docs/releases.md)

## Contributing

Issues and pull requests are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md)
and run `scripts/validate.sh` before requesting review. Report vulnerabilities
through the private process in [SECURITY.md](SECURITY.md), not a public issue.

## Maintained by Aliac

An open-source reference implementation by Aliac. The project is open to
independent use and contribution. Learn more at [aliac.eu](https://aliac.eu).

## License

Licensed under the [Apache License 2.0](LICENSE). The license includes an
explicit patent grant and preserves attribution through [NOTICE](NOTICE).

Third-party container images remain under the licenses published by their
respective owners.
