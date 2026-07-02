# Web Infra Lab — Home Activity

Home activity for the web infrastructure lab (web-01, web-02, lb-01), based on
[waka-man/web_infra_lab](https://github.com/waka-man/web_infra_lab).

## Contents

- [`docs/ssh-security-writeup.md`](docs/ssh-security-writeup.md) — write-up on the
  asymmetric cryptography SSH uses for authentication, and the symmetric
  cryptography it uses to secure the session afterward.
- [`scripts/harden-ssh.sh`](scripts/harden-ssh.sh) — configures private-key
  authentication and disables password authentication on a lab server.

## Status

- [x] SSH authentication/session-security write-up
- [ ] Servers provisioned (`docker compose up -d --build`) — pending Docker
      Desktop install on host
- [ ] Key-based auth configured + password auth disabled on web-01
- [ ] Key-based auth configured + password auth disabled on web-02
- [ ] Key-based auth configured + password auth disabled on lb-01

## Next steps (once Docker Desktop is installed)

```bash
git clone https://github.com/waka-man/web_infra_lab.git
cd web_infra_lab
docker compose up -d --build

# from this repo:
./scripts/harden-ssh.sh 2211   # web-01
./scripts/harden-ssh.sh 2212   # web-02
./scripts/harden-ssh.sh 2210   # lb-01
```
