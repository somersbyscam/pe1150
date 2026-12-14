import std/[os, strutils, times]
import api, allimpl, imports
import ../shell/posix/[hooks, client, clock]
import ../shell/linux/[desktop, launcher]

var debugFile: File

proc logLine(source, text: string) {.nimcall, raises: [].} =
  let prefix = if source.len == 0: "" else: "[" & source & "] "
  let line = prefix & text.strip(leading = false) & "\n"
  for output in [stderr, debugFile]:
    if output != nil:
      try:
        output.write(line)
        output.flushFile()
      except IOError: discard

proc main() =
  let
    args = commandLineParams()
    home = getAppDir()
    title = readFile(home / "assets/title.txt").strip()
    data = home / "data"
    base = getEnv("XDG_DATA_HOME")
    folder = if base.isAbsolute: base else: getHomeDir() / ".local/share"
    profile = if "--install-desktop" in args: ""
              else: folder / (title.split(" - ", 1)[0] & "PE")
    ipc = profile / ".ipc"
  if "--debug" in args:
    debugFile = open(home / (now().format("HH-mm-ss'_'dd-MM-yyyy") & ".log"), fmAppend)
  nbShellLog = logLine
  nbShellAbort = proc () {.raises: [].} = logLine("error", "engine aborted")
  errorMessageWriter = proc (msg: string) {.gcsafe, raises: [].} = logLine("error", msg)
  if profile.len > 0: logLine("", title & "\nprofile " & profile & "\nassets " & data)
  for pack in ["resource_packs", "behavior_packs"]:
    if not dirExists(data / pack / "vanilla"):
      raise newException(IOError, "missing " & pack)
  if "--install-desktop" in args:
    installLauncher(folder, title)
    return
  var pending = importPaths(args)
  if args.len == 1 and args[0].isAbsolute:
    pending.add args[0]
  createDir(ipc)
  setFilePermissions(ipc, {fpUserRead, fpUserWrite, fpUserExec})
  defer: gameClose()
  if gameInbox(ipc.cstring) == 1 and pending.len > 0:
    for path in pending:
      if gameSend(path.cstring) == 0: raise newException(IOError, "cannot forward " & path)
      logLine("", "forwarded " & path)
    return
  var packs: seq[string]
  for path in pending:
    if extractFilename(path).toLowerAscii == "options.txt":
      importOptions(profile, path)
      logLine("", "imported options.txt")
    else: packs.add path
  var locale = getEnv("LC_ALL", getEnv("LC_MESSAGES", getEnv("LANG"))).split('.')[0]
  if locale in ["", "C", "POSIX"]: locale = "en_US"
  installHooks(profile, data)
  let driver = if "--wayland" in args: "wayland" elif "--x11" in args: "x11" else: ""
  let app = openDesktop(driver, title, home / "assets/icon.png", locale)
  defer: clientStop()
  logLine("", "game initialized")
  while app.tick(packs): discard
  logLine("", "game closing")

try: main()
except CatchableError as error:
  logLine("error", error.msg)
  quit(1)
