import api
from std/os import getEnv
import winbase, winthread, winclock, winfd, winfile, winzlib, winassets, winsock, winapp
import ../crypto

export winthread, winclock, winfile, winassets, winapp, winfd

type
  ShellConfig* = object
    root*: string
    assets*: string
    region*: string
    cores*: uint32
    loopback*: bool
    overlay*: string

proc isDirectory(native: string): bool =
  let wide = widen(native)
  let attributes = getFileAttributesW(wide.p)
  attributes != invalidFileAttributes and (attributes and fileAttributeDirectory) != 0

proc installUpnpHooks() =
  nbUpnpCreatePortMappingAsyncHook = proc (port: uint16, timeoutMs: uint32, description: string, ipv6: bool, callback: proc (result: UPNPResult) {.closure, raises: [].}) {.nimcall, raises: [].} =
    discard threadStart(proc () {.closure, raises: [].} =
      callback(UPNPResult(success: false)))
  nbUpnpGetExternalIpAsyncHook = proc (timeoutMs: uint32, callback: proc (result: UPNPResult) {.closure, raises: [].}) {.nimcall, raises: [].} =
    discard threadStart(proc () {.closure, raises: [].} =
      callback(UPNPResult(success: false)))

proc installWinHooks*(config: ShellConfig) =
  nbShellRoot = config.root
  nbShellCores = config.cores
  shellLoopbackOnly = config.loopback or getEnv("NB_NET_LOOPBACK") == "1"
  installThreadHooks()
  installClockHooks()
  installFileHooks("/shell_stderr.txt")
  installZlibHooks()
  installAssetHooks()
  installSocketHooks()
  installCryptoHooks()
  installUpnpHooks()
  if not threadHooksComplete():
    quit("shell: a thread hook is missing", 71)
  if config.assets.len != 0:
    if isDirectory(config.assets):
      openAssetDirectory(config.assets)
    elif not openArchive(config.assets, "assets/"):
      quit("shell: can not read the asset archive " & config.assets, 72)
  if config.overlay.len != 0:
    openAssetOverlay(config.overlay)

proc installWinShell*(config: ShellConfig): AppPlatformWin =
  installWinHooks(config)
  result = newAppPlatformWin(if config.region.len != 0: config.region else: "en_US")
