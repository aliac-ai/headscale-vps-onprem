# Configuration

Copy each `.env.example` to `.env` on its target host and replace reserved
examples. Never commit `.env`, authentication keys, certificates, or state.

## Headscale Server

| Variable | Required | Purpose |
| --- | --- | --- |
| `HEADSCALE_SERVER_URL` | Yes | Public HTTPS URL used by Tailscale clients. |
| `HEADSCALE_HOSTNAME` | Yes | Public hostname for the Headscale router. |
| `HEADSCALE_DNS_BASE_DOMAIN` | Yes | Private MagicDNS suffix for the tailnet. |
| `VPS_PROXY_NETWORK` | No | Shared external Docker network on the VPS. |

The default policy grants `admin@` ownership of the two gateway tags and allows
only the VPS gateway to reach on-premises TCP port 80. Change the owner identity
in `headscale-server/config/policy.hujson` if the Headscale user is not `admin`.

## VPS Proxy

| Variable | Required | Purpose |
| --- | --- | --- |
| `HEADSCALE_URL` | Yes | Same public Headscale URL used above. |
| `DEMO_HOSTNAME` | Yes | Public hostname for the demo router. |
| `ACME_EMAIL` | Yes | Contact address for the ACME account. |
| `ACME_CA_SERVER` | No | ACME directory URL; defaults to production. |
| `VPS_HOSTNAME` | No | Tailnet node name; default is `vps-gateway`. |
| `VPS_PROXY_NETWORK` | No | Shared external Docker network on the VPS. |
| `TS_AUTHKEY_FILE` | Yes | Path to the one-use tagged Headscale key. |

Ports 80 and 443 bind publicly. Traefik redirects ordinary HTTP requests to
HTTPS and uses HTTP-01 on port 80 for certificate issuance.

## On-Premises Proxy

| Variable | Required | Purpose |
| --- | --- | --- |
| `HEADSCALE_URL` | Yes | Public Headscale URL. |
| `ONPREM_HOSTNAME` | No | Tailnet node name; default is `onprem-gateway`. |
| `SERVICE_PROXY_NETWORK` | No | Shared external on-premises Docker network. |
| `TS_AUTHKEY_FILE` | Yes | Path to the one-use tagged Headscale key. |

## Demo Service

| Variable | Required | Purpose |
| --- | --- | --- |
| `DEMO_HOSTNAME` | Yes | Public hostname matched by the Traefik router. |
| `SERVICE_PROXY_NETWORK` | No | Shared external on-premises Docker network. |

## Runtime Secrets

Each gateway reads an authentication key from a file mounted as a Compose
secret. The checked-in `auth-key.example` files are inert placeholders. Set file
permissions to `0600` and use a distinct one-use key for each gateway. After
registration, truncate each file to an empty mode-0600 sentinel instead of
removing it; Compose needs the source path when recreating a container. Tailscale
identity persists in the named state volumes, and `TS_AUTH_ONCE` prevents a new
login attempt when that state already contains an authenticated identity.
