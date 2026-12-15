# AGENTS.md

## Purpose

Godot 4.7 editor addon (`addons/godot_mcp`, GDScript) that serves the open editor as an MCP server on 127.0.0.1, so an MCP client can read and change the live scene tree, scripts and project settings, run the game headless and build .NET projects. The Bun/TypeScript server in `src/` is a dev and conformance harness, not the product. Users, tools and security notes are in `README.md`; design decisions in `docs/plans/`. It is not a service and has no image: a release is an install archive of the addon folder.

## Commands

- Tools: `mise install` (versions in `mise.toml`: bun, node, gitleaks, pre-commit, git-cliff; CI installs from the same file; after changing a tool run `mise lock` and commit `mise.lock` too, CI fails when they differ). In a shell without mise activated, prefix commands with `mise exec --`.
- Install: `bun install --frozen-lockfile` (commit `bun.lock` with any dependency change).
- Lint: `bunx biome ci .` (config in `biome.json`; `bunx biome check --write .` fixes formatting).
- Typecheck: `bunx tsc --noEmit`
- Test: `bun run check` runs Biome, tsc and every test, and writes `coverage/lcov.info` (SonarQube reads it). It needs Godot 4.7 mono (`godot-mono` on PATH or `GODOT_BIN`), the .NET 8 SDK and GNU `timeout`: `tests/godot` and `tests/editor` start a real headless editor. Without them run only `bun test tests/unit`, which needs none, and leave the rest to the PR's `ci / check`.
- Build: none (the addon is GDScript and is not compiled or bundled; `bunx tsc --noEmit` checks the harness).

## Layout

- `addons/godot_mcp/`: the addon. `plugin.gd` loads it, `mcp_server.gd` and `http_server.gd` serve MCP, `tools/*.gd` hold the tools, `setup.gd` writes the agent skill. `SKILL.md` is the skill text the addon installs into a user's project. `plugin.cfg` holds the addon version.
- `src/`: the Bun stdio MCP server (dev and conformance harness: `godot_run`, `godot_import`, `godot_project_info`).
- `tests/unit/`: tests that need no Godot. `tests/godot/`, `tests/editor/`, `tests/stdio.test.ts`: tests against the real engine and editor. `tests/fakes/`: fake `godot` and `dotnet` scripts. `tests/editor/harness.ts` starts editors.
- `fixtures/`: Godot projects the tests copy and run.
- `docs/plans/`: design notes and decisions.
- `.forgejo/workflows/`: `ci.yml` (checks on PRs and `main`), `release-pr.yml` (release PR), `release.yml` (tag, Forgejo release, install archive). `.forgejo/scripts/`: their helpers. `cliff.toml`: git-cliff config.

## Rules

- Work on a branch and open a pull request to `main`. Never push to `main`.
- Conventional Commits for commit messages and PR titles (`feat:`, `fix:`, `refactor:`, `docs:`, `test:`, `ci:`, `chore:`); say why in the body. They drive releases: `feat` bumps the minor version, `fix` and `perf` the patch, `!` or `BREAKING CHANGE:` the minor before 1.0.0; `feat`, `fix`, `perf`, `refactor` and `docs` go into `CHANGELOG.md`.
- Never approve or merge a release PR (`chore(release): v…` from `release/next`); a person does.
- Commit the `.uid` file next to every new `.gd` file Godot makes for it, and keep tabs in GDScript (Biome does not format `.gd`).
- Security guards stay intact: the access token in `.godot/godot_mcp/headers.json` is never logged, returned or written elsewhere; the server listens only on 127.0.0.1 and checks `Host`, `Origin` and the bearer token; script tools refuse paths under `addons/godot_mcp/` (`PROTECTED_PATH`); `install_asset` keeps its https-only host allowlist, size limits, `ZIP_UNSAFE` checks and `NATIVE_CODE` refusal without `allowNativeCode`. A change that loosens one needs its own decision in `docs/plans/`.
- Editor and engine tests must not depend on the developer's own editor settings or on the network; the harness gives each editor a clean config.
- Pin exact versions (`bun add --exact`, action tags). Renovate updates them; don't bump by hand unless the task is about it. The Godot version and zip checksum in `ci.yml` are bumped by hand, together.
- Never commit secrets, tokens, keys or `.env` files. Gitleaks runs in CI and in pre-commit (`pre-commit install`).

## Do not touch

- `.forgejo/`, `CODEOWNERS`, `renovate.json`: owned by the platform; edit them only when the task is about them.
- `CHANGELOG.md` and `v*` tags: written by the release flow. The `version` in `addons/godot_mcp/plugin.cfg` and in `package.json` is written by the release PR; never edit it by hand.
- `mise.lock`, `bun.lock`: generated (`mise lock`, `bun install`); never hand-edit them.

## Verify

Run lint, typecheck and test (without Godot and .NET: lint, typecheck and `bun test tests/unit`, and say the rest is left to CI) before opening a PR; CI (`ci / check`) runs the same plus gitleaks, Trivy and SonarQube. Done means they pass and the change is covered by a test.
