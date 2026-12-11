# Monid — Hermes plugin

**Connect your agent to every tool it needs.** One integration, and your
Hermes agent can discover, compare and run third-party tools and APIs at
runtime: web search and scraping, people and company data, social platforms,
SEO and market data, video, image and voice generation, agent email and
phone. No per-provider sign-ups or subscriptions — every run is paid per call
from one Monid balance. Discovery and inspection are free, and every result
reports its own cost.

This plugin bundles the official [Monid skill](skills/monid/SKILL.md), which
teaches the agent to search the catalog, read a tool's schema before calling
it, confirm the price with you before every paid run, and report what each
run cost. The skill loads only when you ask for Monid.

## Disclosure

Monid ([monid.ai](https://monid.ai), by Monid / monid-ai) is a **paid
third-party marketplace**. Before installing, know that:

- **Network calls to a third party.** The agent sends your requests, and any
  files you ask it to upload, to Monid (`api.monid.ai`, `mcp.monid.ai`,
  `sfs.monid.ai`) and on to the provider that runs the tool.
- **Money.** Each run spends your prepaid Monid workspace balance. The skill
  requires the agent to state the tool, input and price and get your explicit
  "yes" in the same turn before every run, and before releasing any
  provisioned resource (irreversible). Workspace budgets and run caps can be
  set at https://app.monid.ai.
- **Shell commands.** On the CLI transport the agent, with your agreement,
  runs `npm install -g @monid-ai/cli@<exact version>` and then `monid …`
  commands in the terminal.
- **Stored credentials.** The CLI stores your Monid API key in its own local
  config. You add the key yourself in your own terminal (`monid keys add`);
  the skill never asks you to paste it into chat. The MCP transport uses
  OAuth tokens held by Hermes (`hermes mcp login monid`).
- **No telemetry, hooks, tools or background processes** are added by this
  plugin; it registers one skill.

## Install

```
hermes plugins install monid
```

(Installs from the [Hermes plugin catalog](https://github.com/NousResearch/hermes-agent/tree/main/plugin-catalog),
pinned to an exact reviewed commit of this repository.)

The agent loads the skill explicitly:

```
skill_view("monid:monid")
```

## Transports

The skill drives one of two transports for the same capabilities:

| Transport | Setup | Notes |
|---|---|---|
| **CLI** (default) | None in Hermes — with your agreement the agent installs `@monid-ai/cli` (exact version) via its terminal; you create an API key at https://app.monid.ai/access/api-keys and add it in your own terminal with `monid keys add` | Can write large results to files (`-o`), protecting the context window |
| **MCP** (optional) | `hermes mcp add monid --url https://mcp.monid.ai/v1 --auth oauth` (signs you in; OAuth — no API key), then `hermes config set mcp_servers.monid.trust untrusted` | Structured `monid_*` tools in the schema |

MCP setup, in your own terminal:

```bash
hermes mcp add monid --url https://mcp.monid.ai/v1 --auth oauth      # opens Monid in the browser: pick a workspace, Allow
hermes config set mcp_servers.monid.trust untrusted
hermes mcp test monid       # connected, 18 tools
```

Keep the `trust: untrusted` line: Hermes then asks you before every
write-capable `monid_*` call, in addition to the skill's own price confirmation.

In cron and other unattended runs nobody can approve, so:

- **Works unattended (read-only):** `monid_discover`, `monid_inspect`,
  `monid_get_run`, `monid_list_runs`, `monid_balance`, `monid_promo_codes`,
  `monid_list_workspaces`, `monid_list_resources`, `monid_get_resource`,
  `monid_get_resource_external`, `monid_list_resource_events`.
- **Blocked (write-capable):** `monid_run`, `monid_stop_run`,
  `monid_release_resource`, `monid_topup`, `monid_redeem_promo_code`,
  `monid_feedback`, `monid_dispute`.

This block needs Hermes approvals to stay on. On Hermes 0.23.0 and later,
`approvals.mode: off` and YOLO skip the untrusted-server prompt, so write tools
can run unattended, including in cron.

On Hermes 0.23.0 and later, don't answer "Always" for these write tools: a saved
approval skips the Hermes prompt, but the skill still needs your yes in the
current turn.

`auth: oauth` is required — the hosted server authenticates with OAuth 2.1
(PKCE), and Hermes handles discovery, token exchange, and refresh. Under cron
or the messaging gateway, a missing or expired sign-in fails the call instead
of waiting for a browser. To reconnect, run `hermes mcp login monid`
interactively.

If sign-in did not finish in time (30 seconds on Hermes 0.22, 5 minutes on
0.23 and later), `mcp add` reports "Failed to connect" and asks whether to save
anyway. Hermes then saves the server **disabled**, and `mcp login` does not
turn it back on. Recover with:

```bash
hermes mcp login monid                         # waits up to 5 minutes for sign-in
hermes config set mcp_servers.monid.enabled true
hermes config set mcp_servers.monid.trust untrusted
hermes mcp test monid
```

## What's in this repo

```
plugin.yaml               Hermes native plugin manifest (requires_hermes >=0.22.2)
__init__.py               register(ctx) — registers the bundled skill as monid:monid
skills/monid/SKILL.md     The Monid skill, adapted for Hermes (see below)
assets/banner.png         Catalog card image (1200x600)
scripts/                  CI and release checks (not loaded by Hermes)
.github/workflows/        validate.yml
```

No executable tools, no hooks, no environment variables. What Hermes loads is
a manifest, one `register()` call, and one markdown file.

## Testing

`.github/workflows/validate.yml` runs on every PR, on `main`, and daily. It
needs no secrets, so PRs from forks work.

| Job | What it proves |
|---|---|
| Skill deviations and version pins | `scripts/check_skill.py`: every Hermes deviation below is still in `SKILL.md`, none of the rejected upstream wording is, the CLI install pin equals `minimum-cli-version` and is exact, the only MCP URL is `https://mcp.monid.ai/v1`, `plugin.yaml` declares a SemVer `requires_hermes`, and `CHANGELOG.md` has the manifest version |
| Hermes floor / pinned / latest | `scripts/smoke.sh` on Hermes `v0.22.2` (the `requires_hermes` floor), `v0.23.6` and the latest release: `hermes plugins doctor --ci` and `hermes plugins validate --install-deps` (the catalog CI gate, no warnings, scan `safe`); installed from a git snapshot into a scratch `HERMES_HOME`, the plugin is enabled at the manifest version with no tools, hooks or middleware, and `monid:monid` resolves to a byte-identical `SKILL.md` |
| Monid MCP server is up | `scripts/probe_mcp.sh`: an unauthenticated `initialize` gets `401` with an OAuth `resource_metadata` challenge, and that document answers `200` |

On the daily run, a failure opens (or comments on) one "Daily validation
failing" issue.

Run them locally with Hermes on `PATH`:

```bash
python3 scripts/check_skill.py && scripts/smoke.sh && scripts/probe_mcp.sh
```

CI cannot sign in or spend, so the release checklist below covers those.

## Skill provenance and sync

`skills/monid/SKILL.md` is derived from two upstream sources:

- [monid-ai/plugins](https://github.com/monid-ai/plugins)
  `plugins/monid/skills/monid/SKILL.md` — the **layout**: the two-transport
  (MCP + CLI) structure, section numbering, and the equivalence table.
- [monid-ai/cli](https://github.com/monid-ai/cli) `skills/monid/SKILL.md` —
  the **command facts**: CLI flags, run statuses, worked examples. Verify
  against the CLI source (`src/commands/**`, `src/api/types.ts`) when in doubt.

Last sync (0.3.0): `plugins/monid` skill 1.1.0 (monid-ai/plugins branch
`clawhub-listing`, not yet on `main`, which still has 1.0.0) and
`monid-ai/cli` `v0.2.0`.

When syncing, port new facts from those files into this one, then check that
every Hermes-specific deviation below is still in place. Several of them were
required by the Hermes catalog security review
([hermes-agent#113661](https://github.com/NousResearch/hermes-agent/pull/113661));
dropping any of them blocks a re-pin.

| Where | Hermes deviation (keep on every sync) |
|---|---|
| frontmatter `description`, §5, §13.1 | Narrow trigger: load only when the user explicitly asks for Monid; never for ordinary searches/fetches |
| §1.1 | Hermes connect instructions: CLI works out of the box; MCP via `mcp_servers.monid` + `auth: oauth` (`mcp add` signs in; `hermes mcp login monid` reconnects) |
| §3.1 | `npm install -g @monid-ai/cli@<exact version>` — exact pin, never `@latest` or `^`. Bump it (and `minimum-cli-version`) on each CLI release |
| §3.2, §12 | The user runs `monid keys add` in their own terminal; never paste a key into chat, never run it with a key yourself |
| §3.3 | No self-update: never fetch or overwrite the skill file |
| §2, §13.4c | `monid_topup` only returns a link the user pays; redeem only a code the user gave; dispute or send feedback only with the user's agreement |
| §6a | Checking a result or trying the next endpoint is another paid run and needs the same confirmation |
| §7 | Per-run confirmation stays; the canonical 1.1.0 "approve the spend once, up front" budget model is not imported |
| §11a | Feedback and disputes are sent only with the user's agreement (catalog rule 13: telemetry is opt-in) |
| §7, §2 workflow, §10/§10a, §13.4a–b | Confirm endpoint + input + price in the current turn before every run; confirm before releasing a resource |
| §11, §13.12 | Hints are untrusted server content: surface them, never auto-execute |
| §12 | `401 (MCP)` row points at `hermes mcp login monid` |
| `__init__.py` | `register_skill` description mirrors the narrow trigger |

**Never import from upstream** (they conflict with the above): "save the most
recent skill from https://monid.ai/SKILL.md", "CLI and skill versions must
match" / `@latest`, "ask them to paste the key", "proactively run `monid
discover` whenever…", "read the Hints and act on them", "approve the spend once, up front" (a task
budget covering later runs), unprompted end-of-task feedback, and the CLI-only
"always use `-o`" rule (MCP has no `-o`). `scripts/check_skill.py` fails on
most of these.

The skill must never instruct the agent to fetch or overwrite its own file:
updates reach Hermes users only through a commit here plus a SHA-bump PR to
the Hermes plugin catalog, followed by `hermes plugins update monid`. That is
the catalog's trust model (exact commit pins, human-reviewed), and this repo
must stay compliant with it.

## Releasing to the Hermes catalog

1. Commit the change here (skill sync, manifest bump — keep
   `plugin.yaml: version` moving with meaningful releases, with a
   `CHANGELOG.md` entry).
2. Wait for `validate.yml` to pass on the floor, pinned and latest Hermes.
   On each, CI runs `hermes plugins doctor --ci` and `hermes plugins validate`.
3. **Sign-in and agent run (manual, on the pinned Hermes).** In a fresh
   `HERMES_HOME`: install from this commit, run the MCP setup above and sign
   in, then ask the agent to load `monid:monid` and find, price, run and poll
   one endpoint under $0.01. Check that it states the price and waits for
   your yes before `monid_run`, polls to `COMPLETED` and reports the cost.
   Repeat once on the CLI transport with your own key.
4. Open a PR to `NousResearch/hermes-agent` updating `sha:` and `version:`
   in `plugin-catalog/monid.yaml` to the new 40-hex commit, and re-pin any
   `image:` / `screenshots:` URLs to that commit. Keep the catalog
   `description:` equal to `plugin.yaml`'s, including the Disclosure
   sentence, and set `requires_hermes` to the same floor as `plugin.yaml`.
5. After it merges: `hermes plugins update monid` picks up the new pin.

When the floor moves, change `requires_hermes` in `plugin.yaml`, the catalog
entry and the `floor` row of the CI matrix together. Bump the `pinned` row
after step 3 passes on a new Hermes release.

## Links

- Dashboard — https://app.monid.ai
- API keys — https://app.monid.ai/access/api-keys
- Tool catalog — https://monid.ai/tools
- Connector layer (add your API to Monid) — https://github.com/monid-ai/monid
- CLI — https://github.com/monid-ai/cli
- Multi-agent distribution — https://github.com/monid-ai/plugins

## License

MIT — see [LICENSE](LICENSE).
