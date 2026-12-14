import api
import winbase, winthread, winsock, winfile

type
  AppPlatformWin* = ref object of AppPlatform
    systemRegion*: string
    storagePath*: string
    tempPath2*: string
    mainQueue*: MPMCQueue[proc () {.closure, raises: [].}]

proc getDiskFreeSpaceExW(directory: ptr uint16, freeToCaller, total, free: ptr uint64): WinBool {.importc: "GetDiskFreeSpaceExW", stdcall.}

proc randomHex(count: int): string =
  const digits = "0123456789abcdef"
  for i in 0 ..< count:
    result.add digits[int(randomDeviceNext() and 15)]

proc randomUuid(): string =
  randomHex(8) & "-" & randomHex(4) & "-4" & randomHex(3) & "-a" & randomHex(3) & "-" & randomHex(12)

proc dotted(address: uint32): string =
  $(address and 0xff) & "." & $((address shr 8) and 0xff) & "." & $((address shr 16) and 0xff) & "." & $(address shr 24)

method getDataUrl*(self: AppPlatformWin): string = "file:///android_asset/"
method getUserDataUrl*(self: AppPlatformWin): string = self.storagePath & AppPlatform.HOME_PATH
method getPackagePath*(self: AppPlatformWin): string = ""
method getSystemRegion*(self: AppPlatformWin): string = self.systemRegion
method getGraphicsTearingSupport*(self: AppPlatformWin): bool = false
method getCurrentStoragePath*(self: AppPlatformWin): string = self.storagePath
method getExternalStoragePath*(self: AppPlatformWin): string = self.storagePath
method getInternalStoragePath*(self: AppPlatformWin): string = self.storagePath
method getUserdataPath*(self: AppPlatformWin): string = self.storagePath & AppPlatform.HOME_PATH
method getPlatformTempPath*(self: AppPlatformWin): string = self.tempPath2
method getApplicationId*(self: AppPlatformWin): string = "com.mojang.minecraftpe"
method createDeviceID*(self: AppPlatformWin): string = randomUuid()
method createUUID*(self: AppPlatformWin): string = randomUuid()
method isFirstSnoopLaunch*(self: AppPlatformWin): bool = false
method hasHardwareInformationChanged*(self: AppPlatformWin): bool = false
method isTablet*(self: AppPlatformWin): bool = false
method getBuildPlatform*(self: AppPlatformWin): int32 = 1
method hasHardwareBackButton*(self: AppPlatformWin): bool = false

method queueForMainThread*(self: AppPlatformWin, task: proc () {.closure, raises: [].}) =
  push[proc () {.closure, raises: [].}](self.mainQueue, task)

method calculateAvailableDiskFreeSpace*(self: AppPlatformWin, path: string): int64 =
  let wide = widen(toNative(path))
  var free: uint64
  if getDiskFreeSpaceExW(wide.p, addr free, nil, nil) == 0:
    return 0
  cast[int64](free)

method getTotalMemory*(self: AppPlatformWin): int64 =
  var status = MemoryStatusEx(length: uint32(sizeof(MemoryStatusEx)))
  discard globalMemoryStatusEx(status)
  cast[int64](status.totalPhys)

method getAvailableMemory*(self: AppPlatformWin): int64 =
  var status = MemoryStatusEx(length: uint32(sizeof(MemoryStatusEx)))
  discard globalMemoryStatusEx(status)
  cast[int64](status.availPhys)

method getUsedMemory*(self: AppPlatformWin): int64 =
  var counters = ProcessMemoryCounters(cb: uint32(sizeof(ProcessMemoryCounters)))
  discard getProcessMemoryInfo(getCurrentProcess(), counters, counters.cb)
  int64(counters.workingSetSize)

method getIPAddresses*(self: AppPlatformWin): seq[string] =
  for item in interfaces():
    result.add dotted(item.address)

method getBroadcastAddresses*(self: AppPlatformWin): seq[string] =
  for item in interfaces():
    result.add dotted(item.broadcast)

var assetReadHook*: proc (path: string, length: int) {.nimcall, gcsafe, raises: [].}

method readAssetFile*(self: AppPlatformWin, path: string): string =
  let manager = AppPlatform_android23.assetManager
  if manager != nil:
    let asset = assetOpen(manager, path, 3)
    if asset != nil:
      let length = assetGetLength(asset)
      if length >= 1:
        let buffer = assetGetBuffer(asset)
        if buffer != nil:
          result = newString(length)
          copyMem(addr result[0], buffer, length)
      assetClose(asset)
  if result.len == 0:
    result = AppPlatform_readAssetFile(self, path)
  if assetReadHook != nil:
    assetReadHook(path, result.len)

proc initAppPlatformWin*(result: AppPlatformWin, region: string) =
  construct(AppPlatform(result))
  result.systemRegion = region
  result.storagePath = ""
  result.tempPath2 = "/cache"
  constructQueue(result.mainQueue)

  AppPlatform_android23.assetManager = cast[pointer](result)
  result.packageFileInterface = AndroidPackageFileInterface(platform: result)
  var info: SystemInfo
  getSystemInfo(info)
  result.hardwareInformation.unk0 = "Windows"
  result.hardwareInformation.unk14 = int32(info.numberOfProcessors)
  let memory = result.getAvailableMemory()
  result.hardwareInformation.unk18 = cast[int32](uint32(memory and 0xffffffff'i64))
  result.hardwareInformation.unk1c = cast[int32](uint32((memory shr 32) and 0xffffffff'i64))
  result.hardwareInformation.unk24 = result.getScreenWidth()
  result.hardwareInformation.unk28 = result.getScreenHeight()

proc newAppPlatformWin*(region: string): AppPlatformWin =
  new(result)
  initAppPlatformWin(result, region)

proc drainMainQueue*(self: AppPlatformWin): int =
  var task: proc () {.closure, raises: [].}
  while pop[proc () {.closure, raises: [].}](self.mainQueue, task):
    task()
    inc result
