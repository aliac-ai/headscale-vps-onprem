# Troubleshooting

## A Compose Project Does Not Render

Run `docker compose --project-directory <directory> config`. Confirm its `.env`
exists and shared external network names match.

## A Gateway Does Not Register

Verify Headscale health, key expiry and use state, host time, and outbound HTTPS.
Inspect Tailscale logs without printing the key. Create a fresh one-use key when
its status is uncertain.

## Nodes Are Online but the Demo Is Unreachable

Confirm the gateway tags and policy, the on-premises Docker network, the demo's
Traefik labels, and matching `DEMO_HOSTNAME` values. From VPS Traefik, verify
that `onprem-gateway.<private-domain>` resolves and port 80 is reachable.

## TLS Issuance Fails

Confirm both public DNS records point to the VPS, ports 80 and 443 reach it, no
other process owns those ports, `ACME_EMAIL` is valid, and the certificate
authority rate limit is not exhausted. Inspect VPS Traefik logs. Do not disable
TLS verification as a workaround.

## Validation Reports a Missing Tool

Install the command named in the error. CI records compatible ShellCheck,
markdownlint, Actionlint, and lychee installation methods. Docker must include
the Compose plugin and access to the daemon.
