# Contributing Documentation

The root [contribution guide](../CONTRIBUTING.md) defines the project workflow.
This page adds documentation-specific expectations.

- Keep examples generic and use IANA-reserved example domains.
- Never paste runtime output containing keys, public addresses, account IDs, or
  private image names.
- Update configuration reference tables when variables change.
- Update architecture and security documentation when a trust boundary changes.
- Add an Unreleased changelog entry for every operator-visible change.
- Run the complete `scripts/validate.sh` gate before requesting review.

Use concise language, fenced code blocks with language identifiers, and relative
links for repository documents. Architecture diagrams should remain diffable
when practical; this project uses Mermaid for its primary diagram.
