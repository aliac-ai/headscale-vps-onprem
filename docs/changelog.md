<!-- markdownlint-disable MD024 -->

# Changelog

All notable changes to this project are documented in this file. The format is
based on Keep a Changelog, and the project follows Semantic Versioning.

## 0.2.0 - Unreleased

## 0.1.1 - 2026-08-13

### Added

- Structured bug and feature request forms with private security reporting.
- A pull request template covering verification, operator impact, and secrets.
- Release validation follows project metadata and both changelog heading forms.

## [0.1.0] - 2026-08-11

### Added

- Generic Headscale, Tailscale, and Traefik reference configuration.
- Neutral `onprem` naming for private gateway and service modules.
- Branded README with an architecture visual, direct operator links, and tested
  project status.
- Flat Aliac light editorial treatment for the README architecture visual.
- Label-driven public Traefik ingress with ACME HTTP-01 and persistent
  certificate state.
- Least-privilege gateway policy and a public Whoami demonstration service.
- Docker-backed local validation and GitHub Actions validation workflow.
- Disposable deployment, ACL, backup, restore, and cleanup smoke rehearsal.
- Operator, security, contributor, compatibility, and release documentation.
- Apache-2.0 licensing and Aliac project attribution.

### Known limitations

- The disposable rehearsal uses example hostnames and does not validate public
  DNS or ACME certificate issuance on a clean host.
- Operators migrating an earlier private copy must rotate credentials issued
  outside this repository. Public tree and Git history scans found no
  credentials in this repository.
