# Changelog

## 0.3.0

- Skill 1.4.0: synced with `@monid-ai/cli` 0.2.0 (pin and `minimum-cli-version`), checking results and trying the next endpoint, alternatives (free tiers, promotions), `inspect` pricing lines, and the full 18-tool MCP surface (`monid_topup`, `monid_promo_codes`, `monid_redeem_promo_code`, `monid_feedback`, `monid_dispute`), each behind the user's say-so, and feedback/dispute guidance (opt-in). Ported from monid-ai/plugins `plugins/monid` skill 1.1.0 and `monid-ai/cli` 0.2.0; every Hermes deviation is kept, including per-run price confirmation.
- MCP setup in your own terminal: `hermes mcp add monid --url https://mcp.monid.ai/v1 --auth oauth` (signs you in), then `hermes config set mcp_servers.monid.trust untrusted` (recommended; Hermes then asks before each write-capable call). `hermes mcp login monid` is for reconnecting; if a timed-out sign-in during `mcp add` left the server saved disabled, also run `hermes config set mcp_servers.monid.enabled true`. The unattended write block needs approvals on: on Hermes 0.23.0 and later, `approvals.mode: off` and YOLO skip the prompt.
- The skill checks that a result is the entity the user meant (name and website or domain) before reporting it.
- `plugin.yaml` declares `requires_hermes: ">=0.22.2"`.
- CI: `validate.yml` runs the skill guard, the catalog validation and a scratch-home install on Hermes 0.22.2, 0.23.6 and the latest release, and probes the MCP server; a daily run opens an issue on failure.
- `assets/banner.png` for the catalog card.

## 0.2.0

- Skill synced with `@monid-ai/cli` 0.1.7; narrower registration trigger; Disclosure section.

## 0.1.0

- Initial release: bundles the Monid skill as `monid:monid`.
