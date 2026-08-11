# Deployment

This runbook assumes Linux hosts with Docker Engine and the Compose plugin,
public DNS control, Docker access, and on-premises UDP egress.

## 1. Validate the Snapshot

Run `scripts/validate.sh`. Maintainers can also run the privileged disposable
rehearsal with `scripts/smoke-test.sh` on an otherwise idle Linux Docker host.

## 2. Prepare the VPS

Point the public Headscale and demo DNS records at the VPS. Allow inbound TCP
ports 80 and 443. Then prepare configuration and empty secret source files:

```bash
docker network create headscale_public_proxy
cp headscale-server/.env.example headscale-server/.env
cp vps-proxy/.env.example vps-proxy/.env
install -m 0600 /dev/null vps-proxy/secrets/auth-key
docker compose --project-directory headscale-server up --detach
```

Create the policy owner and two separate one-use gateway keys:

```bash
docker compose --project-directory headscale-server exec headscale \
  headscale users create admin
docker compose --project-directory headscale-server exec headscale \
  headscale preauthkeys create --expiration 1h --tags tag:vps-gateway
docker compose --project-directory headscale-server exec headscale \
  headscale preauthkeys create --expiration 1h --tags tag:onprem-gateway
```

Write the VPS value to `vps-proxy/secrets/auth-key` without putting it in shell
history or command arguments. Store the on-premises value for secure transfer
to the private host. Start public ingress:

```bash
docker compose --project-directory vps-proxy up --detach
```

Traefik configures both routers from Compose labels. It obtains certificates
with ACME HTTP-01 and redirects ordinary HTTP traffic to HTTPS. Verify
`https://headscale.example.com/health` before continuing.

## 3. Prepare the On-Premises Host

Copy the repository and the gateway key securely to the on-premises host, then
run:

```bash
docker network create headscale_service_proxy
cp onprem-proxy/.env.example onprem-proxy/.env
cp onprem-services/.env.example onprem-services/.env
install -m 0600 /dev/null onprem-proxy/secrets/auth-key
docker compose --project-directory onprem-proxy up --detach
docker compose --project-directory onprem-services up --detach
```

After registration, replace both consumed key files with an empty mode-0600 sentinel
at the same path. Compose needs each secret source path during later container
recreation, while the Tailscale identity persists in its state volume.

Confirm both nodes are online with `headscale nodes list`. Verify the demo URL
from outside both hosts and confirm the response identifies the Whoami service.

## Rollback

Stop the on-premises service first, then its gateway. Stop VPS ingress only
after confirming no route still depends on it. Preserve named volumes until
backup and recovery decisions are complete.
