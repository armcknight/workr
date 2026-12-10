# Changelog

All notable changes to this project are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.0.0/), and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.4.0] 2026-12-09

### Added

- `work start --track <remote>/<branch>` (`-t`) fetches a remote branch and creates the worktree on a local branch that tracks it.

## [1.3.0] 2026-11-03

### Added

- `make install` builds with the git commit in the version: `work --version`
  prints `1.2.0+<commit>`, and `.dirty` when the working tree had changes. A
  release build prints the version alone.

### Changed

- `work finish` also removes XcodeBuildMCP's data for the worktree: its
  directory under `~/Library/Developer/XcodeBuildMCP/workspaces`, which holds
  the DerivedData, logs, result bundles and state of XcodeBuildMCP sessions
  run in the worktree. The directory is found by XcodeBuildMCP's key for the
  worktree's real path.
- `work clean <branch>` also removes the DerivedData XcodeBuildMCP built from
  the worktree, and keeps its logs and state.
- `work clean --orphans` also removes XcodeBuildMCP's data for this
  repository's branches whose worktrees no longer exist.

### Fixed

- `work finish` removes worktrees that have submodules. git refuses to remove
  them unless forced, and forcing deletes each submodule's git directory with
  the worktree, so it is forced only when nothing would be lost: no
  uncommitted or untracked changes in the worktree or any checked-out
  submodule, nested ones included, no stashes in a submodule, and no commit on
  a submodule's HEAD or local branches that no remote branch has (fetched
  first if one seems missing). Otherwise `work finish` stops, lists what would
  be lost, and keeps the worktree and branch.

## [1.2.0] 2026-10-11

### Added

- `work clean <branch>` removes a worktree's build output — its SwiftPM
  `.build` directories, at the root and one level down, and the Xcode
  DerivedData built from it — and keeps the worktree, its source and its
  ignored files such as `.env`. `--idle-minutes <n>` leaves the output alone
  if any was used within that time; `--dry-run` lists what would go, with
  sizes. DerivedData is matched by the path recorded in its `info.plist` and
  by Xcode's name hash of the worktree's `.xcodeproj`, `.xcworkspace` or
  package path, so directories without an `info.plist` are found too.
- `work clean --orphans` removes the DerivedData of this repository's
  worktrees that no longer exist, including worktrees from before the
  repository moved, recognised by their branch.

### Changed

- `work finish` also removes the Xcode DerivedData built from the worktree.
  It used to remove the worktree and its `.build` but leave DerivedData,
  which lies outside the worktree.

## [1.1.0] 2026-10-09

### Added

- `work start --headless` takes `--session-id <uuid>` to start the Claude
  session with a known ID, and `--resume <uuid>` to continue that session
  instead of starting a new one. With `--resume`, the prompt file is sent as the
  next message and the log file is appended to rather than replaced. Both need
  `--prompt-file`. This lets a caller such as superlinear continue an agent that
  was interrupted.

## [1.0.2] 2026-08-26

### Fixed

- `work term` and `work start` now hand the terminal to tmux with `exec` instead
  of spawning it. `Foundation.Process` puts the child in a new process group and
  nothing makes that group foreground, so the kernel delivered `SIGWINCH` to
  `work` and never to tmux — resizing the terminal window left the tmux session
  at its old size until you detached and reattached. The Rust implementation was
  unaffected, because `Command::status()` lets the child inherit the process
  group.
- `work term` no longer reports "not in a git repository" mid-rebase, and now
  attaches to the branch's existing tmux session instead of spawning a duplicate
  when HEAD is detached. It checks repo membership directly (via `Git.inRepo()`)
  rather than inferring it from an empty `git branch --show-current`, which is
  also empty on any detached HEAD. Session resolution recovers the underlying
  branch from the rebase head-name, and from `BISECT_START` during a bisect (so
  each good/bad step reuses one session rather than opening a fresh one per
  commit); git state is read via `git rev-parse --git-path`, so it works in
  linked worktrees too. Merge, cherry-pick and revert stay on their branch and
  need no special handling.

## [1.0.1] 2026-08-10

### Fixed

- First published build. The 1.0.0 release was tagged but its CI release job
  failed before publishing (a signing-pipeline bug); 1.0.1 ships the Developer
  ID signed, notarized binary.

## [1.0.0] 2026-08-10

First stable release. No functional changes since 0.3.0 — the bump marks the
provider-plugin architecture, CLI surface, and config layout as stable and
committed to under semantic versioning.

### Added

- Release binaries are now Developer ID signed and notarized, so the Homebrew
  cask installs and runs without a Gatekeeper prompt.

### Changed

- CI and releases now delegate to armcknight/workflows' reusable SwiftPM
  pipelines: build + test on every push and PR, and a tag-driven signed cask
  release. Removes the bespoke in-repo release YAML.

## [0.3.0] - 2026-08-06

### Changed

- Reimplemented the entire tool in Swift (previously Rust). Same `work` binary
  and behavior; builds and releases now go through SwiftPM.
- Cloud-devbox support is now a **pluggable provider system**. Provider
  mechanics live in out-of-tree `work-remote-<name>` plugin executables that
  core drives over a JSON-over-stdio contract; workr core carries no
  provider-specific knowledge.
- Replaced the `--coder` / `--boxdev` flags and the `work coder` / `work boxdev`
  command groups with a generic `--provider <name>` (`-p`) flag and a
  `work remote <status|log|prompt|test>` group. The default provider comes from
  `[remote] provider` in config.
- Replaced `--coder-param` / `--box-param` with a single repeatable
  `--param key=value`.
- Restructured config: removed the `[coder]` / `[boxdev]` sections from core;
  added `[remote]` (`provider`, `path`) and `[project]` (`repos`).
  Provider-specific settings now live in each plugin's own config file.
- `work remote status` columns are now defined centrally by core
  (`SESSION | STATUS | AGENT | ACTIVITY | <provider extras> | PR`), so every
  provider renders a consistent layout.

### Added

- `WorkRemoteContract` SwiftPM library product defining the provider plugin
  protocol (ops, request/response types, version negotiation), depended on by
  provider plugins.
- `make help` target listing the available Makefile tasks.

### Removed

- All organization-specific values from the shipped config template and source
  (generic placeholders now); no provider or organization identity remains in
  core.

## [0.2.0] - 2026-06-24

- Built-in cloud-devbox flows (`start`/`finish`/`status`/`log`/`prompt`/
  `test`), Rust implementation.

## [0.1.0]

- Initial release: local git worktree + tmuxinator session management
  (`start`/`term`/`finish`). Rust implementation.

[0.3.0]: https://github.com/armcknight/workr/compare/0.2.0...0.3.0
[0.2.0]: https://github.com/armcknight/workr/compare/v0.1.0...0.2.0
[0.1.0]: https://github.com/armcknight/workr/releases/tag/v0.1.0
