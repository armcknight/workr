import ArgumentParser

struct Start: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "start",
    abstract: "Create a worktree (or, with --provider, a cloud devbox) and start a session."
  )

  @Option(
    name: [.short, .long],
    help: "Provision via the named remote provider plugin instead of a local worktree.")
  var provider: String?

  @Flag(name: .long, help: "Skip starting a tmux session (for headless / autonomous use).")
  var headless = false

  @Option(
    name: .long,
    help: "Prompt file to pipe into `claude` after creating the worktree (local --headless mode).")
  var promptFile: String?

  @Option(
    name: .long,
    help: "Log file to capture Claude output (local --headless mode, requires --prompt-file).")
  var logFile: String?

  @Option(
    name: .long,
    help: ArgumentHelp(
      "Start the headless Claude session with this ID, so a caller can resume it later.",
      valueName: "UUID"))
  var sessionId: String?

  @Option(
    name: .long,
    help: ArgumentHelp(
      "Resume the headless Claude session with this ID instead of starting one. The prompt file is sent as the next message, and the log file is appended to.",
      valueName: "UUID"))
  var resume: String?

  @Option(
    name: .customLong("param"),
    help: ArgumentHelp(
      "Provider param override as key=value, forwarded to the plugin. Repeatable.",
      valueName: "KEY=VALUE"))
  var param: [String] = []

  @Option(
    name: [.short, .long],
    help: ArgumentHelp(
      "Check out this remote branch for tracking in the worktree, like `git checkout -b <branch> --track <remote>/<branch>`. It is fetched first. With no remote prefix, `origin` is used. The branch argument defaults to the name without the remote.",
      valueName: "REMOTE/BRANCH"))
  var track: String?

  @Argument(
    help: ArgumentHelp(
      "Branch name. For --provider, must include a Linear ticket ID, e.g. user/team-123-slug. Optional with --track.",
      valueName: "branch"))
  var branchArgument: String?

  /// The local branch to work on: the argument, or else the tracked branch's name.
  var branch: String {
    if let branchArgument { return branchArgument }
    // validate() guarantees track is set when there is no branch argument.
    return StartCommand.splitUpstream(track ?? "", remotes: Git.remotes()).branch
  }

  func validate() throws {
    if branchArgument == nil && track == nil {
      throw ValidationError("Missing expected argument '<branch>'")
    }
    if track != nil && provider != nil {
      throw ValidationError("--track works only with a local worktree, not with --provider")
    }
    if sessionId != nil || resume != nil {
      if sessionId != nil && resume != nil {
        throw ValidationError("--session-id and --resume are mutually exclusive")
      }
      if provider != nil || !headless || promptFile == nil {
        throw ValidationError(
          "--session-id and --resume need local --headless mode with --prompt-file")
      }
    }
  }

  /// The Claude session a headless run starts or resumes, if the caller named one.
  var claudeSession: ClaudeSession? {
    if let sessionId { return .start(sessionId) }
    if let resume { return .resume(resume) }
    return nil
  }

  func run() throws {
    let cfg = try Config.load()
    if let provider {
      try StartCommand.runRemote(self, cfg, provider: provider)
    } else {
      try StartCommand.runLocal(self, cfg)
    }
  }
}

/// A headless Claude session named by the caller rather than by Claude.
enum ClaudeSession: Equatable {
  case start(String)
  case resume(String)
}
