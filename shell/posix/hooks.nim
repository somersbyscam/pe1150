import api
import game/inventory/containertrace
import ../crypto
import threads, clock, files, assets, audio, image, compression, network

proc logContainer(event: ContainerEvent, player: LocalPlayer, manager: IContainerManager) {.nimcall, raises: [].} =
  let detail = describeContainer(event, player, manager)
  if event == ContainerEvent.outsideMenu:
    shellLog("errcode 1 " & detail & " still attached without a menu", 6)
  else:
    shellLog(detail)

proc installUpnpHooks() =
  nbUpnpCreatePortMappingAsyncHook = proc (port: uint16, timeoutMs: uint32, description: string, ipv6: bool, callback: proc (result: UPNPResult) {.closure, raises: [].}) {.nimcall, raises: [].} =
    discard threadStart(proc () {.closure, raises: [].} =
      callback(UPNPResult(success: false)))
  nbUpnpGetExternalIpAsyncHook = proc (timeoutMs: uint32, callback: proc (result: UPNPResult) {.closure, raises: [].}) {.nimcall, raises: [].} =
    discard threadStart(proc () {.closure, raises: [].} =
      callback(UPNPResult(success: false)))

proc installHooks*(root, data: string) =
  installThreadHooks()
  installClockHooks()
  traceContainer = logContainer
  installFileHooks(root)
  installZlibHooks()
  installAssetHooks(data)
  installNetworkHooks()
  installCryptoHooks()
  installUpnpHooks()
  installImageHooks()
  installAudioHooks()
