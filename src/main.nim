import std/[os, strutils, times]
import api, allimpl
import ../shell/win/[winbase, winclient, crashlog, fileopen]
import imports
import game/inventory/containertrace

const appTitle {.strdefine.} = "synonim"
const profileName {.strdefine.} = ""
static: doAssert profileName.len > 0, "missing profile name from apk"

proc attachConsole(id: uint32): WinBool {.importc: "AttachConsole", stdcall, header: "<windows.h>".}
proc getStdHandle(id: int32): Handle {.importc: "GetStdHandle", stdcall, header: "<windows.h>".}
proc getConsoleMode(handle: Handle, mode: var culong): WinBool {.importc: "GetConsoleMode", stdcall, header: "<windows.h>".}
proc writeConsole(handle: Handle, data: ptr uint16, count: uint32, written: var culong,
                  reserved: pointer): WinBool {.importc: "WriteConsoleW", stdcall, header: "<windows.h>".}
proc writeBytes(handle: Handle, data: pointer, count: uint32, written: var culong,
                overlapped: pointer): WinBool {.importc: "WriteFile", stdcall, header: "<windows.h>".}

var
  debugFile: File
  terminal: Handle
  consoleOutput: bool

proc logLine(message: string) {.nimcall, raises: [].} =
  let line = message & "\r\n"
  if debugFile != nil:
    try:
      debugFile.write(line)
      debugFile.flushFile()
    except IOError:
      discard
  if terminal != nil and terminal != invalidHandle:
    var written: culong
    if consoleOutput:
      let wide = widen(line)
      discard writeConsole(terminal, wide.p, uint32(wide.data.len - 1), written, nil)
    else:
      discard writeBytes(terminal, unsafeAddr line[0], uint32(line.len), written, nil)

var openingStack {.threadvar.}: NativeStack

proc logContainer(event: ContainerEvent, player: LocalPlayer, manager: IContainerManager) {.nimcall, raises: [].} =
  let detail = describeContainer(event, player, manager)
  case event
  of ContainerEvent.opened:
    openingStack = captureStack()
    logLine(detail)
  of ContainerEvent.closed, ContainerEvent.replaced:
    logLine(detail)
    openingStack = default(NativeStack)
  of ContainerEvent.outsideMenu:
    logLine("errcode 1 " & detail & " still attached without a menu")
    logLine("container opened from")
    logStack(openingStack)

proc enableDebug(folder: string) =
  discard attachConsole(high(uint32))
  terminal = getStdHandle(-11)
  var mode: culong
  consoleOutput = getConsoleMode(terminal, mode) != 0
  let path = folder / (now().format("HH-mm-ss'_'dd-MM-yyyy") & ".log")
  if not open(debugFile, path, fmAppend):
    logLine("could not open " & path)
  enableCrashLog(logLine)
  traceContainer = logContainer
  nbShellLog = proc (source, message: string) {.nimcall, raises: [].} =
    logLine("[" & source & "] " & message.strip(leading = false))
  nbShellAbort = proc () {.nimcall, raises: [].} =
    logLine("game aborted\n" & getStackTrace())
  logLine(appTitle)

proc runGame(folder: string, debug: bool): bool =
  let sources = importPaths(commandLineParams())
  var startup = beginStartup()
  defer: endStartup(startup)
  if forwardImports(sources):
    if debug: logLine("import queued in running game")
    return true
  let assets = folder / "data"
  for pack in ["resource_packs", "behavior_packs"]:
    let path = assets / pack / "vanilla"
    if not dirExists(path):
      raise newException(IOError, "Missing game data in " & path)
  let profile = getEnv("APPDATA", getHomeDir() / "AppData/Roaming") / (profileName & "PE")
  createDir(profile)
  var pending: seq[string]
  for source in sources:
    if extractFilename(source).toLowerAscii == "options.txt":
      importOptions(profile, source)
      logLine("imported options.txt")
    else:
      pending.add source
  var job: ImportJob
  var failed = false
  let config = ClientConfig(
    shell: ShellConfig(root: profile, assets: assets),
    sound: SoundSetup(),
    title: appTitle, width: 1280, height: 720, visible: true,
    profile: gpCompat, presentation: gpEs2)
  if debug:
    logLine("profile " & profile)
    logLine("assets " & config.shell.assets)
  let platform = clientStart(config, if debug: logLine else: nil)
  endStartup(startup)
  defer: platform.clientStop()
  var ready = false
  while platform.clientFrame():
    if platform.initialized:
      if not ready:
        if debug: logLine("game initialized")
        registerImports(getAppFilename(), appTitle)
        ready = true
      pending.add takeDrops()
      if job != nil and job.done:
        platform.game.finishImport(job)
        if job.error.len > 0:
          logLine("import failed " & job.name & " " & job.error)
          failed = true
        else:
          logLine("imported " & job.name)
        job = nil
      if pending.len > 0 and job == nil and platform.game.clientInstances.len > 0:
        let path = pending[0]
        pending.delete(0)
        job = startImport(path)
  if debug:
    logLine("game closed after " & $platform.frames & " frames")
    logLine("shader errors " & $glHookShaderErrors)
  not failed

proc main(): int =
  let args = commandLineParams()
  let debug = "--debug" in args
  let folder = getAppDir()
  if debug:
    enableDebug(folder)
  try:
    if not runGame(folder, debug):
      return 1
  except CatchableError as error:
    logLine(error.msg)
    if not debug:
      raise
    return 1

quit(main())
