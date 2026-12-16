import api
import network, files
when defined(android):
  import ./clock
  proc storageAccess(request: cint): cint {.importc: "synStorageAccess", cdecl.}
  proc requestImage(): cint {.importc: "synPickImage", cdecl.}

type AppPlatformPosix* = ref object of AppPlatform
  systemRegion, applicationId: string
  when defined(android):
    external: bool
    pendingStorage: bool
    imageCallback: ImagePickingCallback
    storageChanged: proc (path: string) {.closure, raises: [].}
    storageDenied: proc (directory: FileStorageDirectory) {.closure, raises: [].}
  mainQueue: MPMCQueue[proc () {.closure, raises: [].}]
  engine*: MC_ENGINE
  game*: MinecraftGame
  densityDpi*: int32
  destroyRequested*, paused*: bool

{.emit: """
#include <unistd.h>
#include <stdio.h>
#include <sys/resource.h>
#include <sys/sysinfo.h>
#if defined(__ANDROID__) && __ANDROID_API__ < 19
#include <sys/vfs.h>
static long long synDiskFree(const char *path) {
    struct statfs fs;
    return statfs(path, &fs) ? 0 : (long long)fs.f_bavail * fs.f_bsize;
}
#else
#include <sys/statvfs.h>
static long long synDiskFree(const char *path) {
    struct statvfs fs;
    return statvfs(path, &fs) ? 0 : (long long)fs.f_bavail * fs.f_frsize;
}
#endif
static long long synMemory(int available) {
    if (available) {
        FILE *file = fopen("/proc/meminfo", "r");
        if (file) {
            char line[128];
            long long kb;
            while (fgets(line, sizeof(line), file)) {
                if (sscanf(line, "MemAvailable: %lld", &kb) == 1) {
                    fclose(file);
                    return kb * 1024;
                }
            }
            fclose(file);
        }
    }
    struct sysinfo info;
    if (sysinfo(&info)) return 0;
    return (long long)(available ? info.freeram : info.totalram) * info.mem_unit;
}
static long long synUsedMemory(void) {
    FILE *file = fopen("/proc/self/statm", "r");
    if (file) {
        long long total, resident;
        int fields = fscanf(file, "%lld %lld", &total, &resident);
        fclose(file);
        if (fields == 2) return resident * sysconf(_SC_PAGESIZE);
    }
    struct rusage usage;
    return getrusage(RUSAGE_SELF, &usage) ? 0 : (long long)usage.ru_maxrss * 1024;
}
static int synProcessors(void) { return sysconf(_SC_NPROCESSORS_ONLN); }
""".}

proc diskFree(path: cstring): int64 {.importc: "synDiskFree", nodecl.}
proc memoryBytes(available: cint): int64 {.importc: "synMemory", nodecl.}
proc usedBytes(): int64 {.importc: "synUsedMemory", nodecl.}
proc processorCount(): int32 {.importc: "synProcessors", nodecl.}
when defined(android):
  proc keyboardAction(mode: int32, text: cstring, maxLength, flags: int32) {.importc: "synKeyboard", cdecl.}
  proc keyboardHeight(): int32 {.importc: "synKeyboardHeight", cdecl.}

proc randomHex(count: int): string =
  const digits = "0123456789abcdef"
  for i in 0 ..< count:
    result.add digits[int(randomDeviceNext() and 15)]

proc randomUuid(): string =
  randomHex(8) & "-" & randomHex(4) & "-4" & randomHex(3) & "-a" & randomHex(3) & "-" & randomHex(12)

proc dotted(address: uint32): string =
  $(address and 0xff) & "." & $((address shr 8) and 0xff) & "." & $((address shr 16) and 0xff) & "." & $(address shr 24)

method getDataUrl*(self: AppPlatformPosix): string = "file:///android_asset/"
method getUserDataUrl*(self: AppPlatformPosix): string = AppPlatform.HOME_PATH
method getPackagePath*(self: AppPlatformPosix): string = ""
method getSystemRegion*(self: AppPlatformPosix): string = self.systemRegion
method getGraphicsTearingSupport*(self: AppPlatformPosix): bool = false
when defined(android):
  method pickImage*(self: AppPlatformPosix, callback: ImagePickingCallback) =
    if callback == nil: return
    if self.imageCallback != nil:
      if self.imageCallback != callback: callback.onImagePickingCanceled()
      return
    self.imageCallback = callback
    if requestImage() == 0:
      self.imageCallback = nil
      callback.onImagePickingCanceled()

  proc imageResult(path: cstring) {.exportc: "synImageResult", cdecl.} =
    let self = AppPlatformPosix(AppPlatform.singleton())
    if self == nil or self.imageCallback == nil: return
    let callback = move(self.imageCallback)
    if path == nil: callback.onImagePickingCanceled()
    else: callback.onImagePickingSuccess($path)

  method getCurrentStoragePath*(self: AppPlatformPosix): string =
    if self.external: externalMount else: ""

  method getExternalStoragePath*(self: AppPlatformPosix): string =
    if externalRoot.len > 0: externalMount else: ""

  proc selectedStorage(self: AppPlatformPosix): FileStorageDirectory =
    FileStorageDirectory(if self.external: 1 else: 2)

  method getStorageDirectory*(self: AppPlatformPosix): FileStorageDirectory =
    self.selectedStorage()

  method setStorageDirectoryChanged*(self: AppPlatformPosix, callback: proc (a0: string) {.closure, raises: [].}) =
    self.storageChanged = callback

  method setStorageDirectoryChangeDenied*(self: AppPlatformPosix, callback: proc (a0: FileStorageDirectory) {.closure, raises: [].}) =
    self.storageDenied = callback

  proc selectStorage(self: AppPlatformPosix, directory: FileStorageDirectory, request = true) {.raises: [].} =
    if int32(directory) != 1: self.pendingStorage = false
    if int32(directory) == int32(self.selectedStorage()): return
    let external = int32(directory) == 1
    let playing = self.game != nil and self.game.clientInstances.len > 0 and self.game.getPrimaryLocalPlayer() != nil
    var available = not playing and int32(directory) in 1 .. 2
    if external and available:
      if self.pendingStorage: return
      let access = storageAccess(cint(request))
      if access == 0:
        self.pendingStorage = true
        return
      available = access == 1 and externalRoot.len > 0
    if not available:
      shellLog("storage switch unavailable", 5)
      if self.storageDenied != nil: self.storageDenied(self.selectedStorage())
      return
    self.external = external
    let path = if external: externalMount else: ""
    shellLog("worlds " & toNative(path & AppPlatform.HOME_PATH & "minecraftWorlds"))
    if self.storageChanged != nil: self.storageChanged(path & "/")

  proc storageResult(granted: cint) {.exportc: "synStorageResult", cdecl.} =
    let self = AppPlatformPosix(AppPlatform.singleton())
    if self == nil or not self.pendingStorage: return
    self.pendingStorage = false
    if granted != 0:
      self.selectStorage(FileStorageDirectory(1), false)
    else:
      shellLog("shared storage permission denied", 5)
      if self.storageDenied != nil: self.storageDenied(self.selectedStorage())

  method setStorageDirectory*(self: AppPlatformPosix, directory: FileStorageDirectory, force: bool) =
    self.selectStorage(directory)

  method setInitialStorageDirectory*(self: AppPlatformPosix, directory: FileStorageDirectory): FileStorageDirectory =
    self.selectStorage(directory)
    self.selectedStorage()
else:
  method getCurrentStoragePath*(self: AppPlatformPosix): string = ""
  method getExternalStoragePath*(self: AppPlatformPosix): string = ""
method getInternalStoragePath*(self: AppPlatformPosix): string = ""
method getUserdataPath*(self: AppPlatformPosix): string = AppPlatform.HOME_PATH
method getPlatformTempPath*(self: AppPlatformPosix): string = "/cache"
method getApplicationId*(self: AppPlatformPosix): string = self.applicationId
method createDeviceID*(self: AppPlatformPosix): string = randomUuid()
method createUUID*(self: AppPlatformPosix): string = randomUuid()
method isFirstSnoopLaunch*(self: AppPlatformPosix): bool = false
method hasHardwareInformationChanged*(self: AppPlatformPosix): bool = false
method isTablet*(self: AppPlatformPosix): bool =
  min(self.engine.width, self.engine.height) * 160 >= 600 * self.densityDpi
method getBuildPlatform*(self: AppPlatformPosix): int32 = 1
method hasHardwareBackButton*(self: AppPlatformPosix): bool = true

method queueForMainThread*(self: AppPlatformPosix, task: proc () {.closure, raises: [].}) =
  push[proc () {.closure, raises: [].}](self.mainQueue, task)

method getScreenWidth*(self: AppPlatformPosix): int32 = self.engine.width
method getScreenHeight*(self: AppPlatformPosix): int32 = self.engine.height
method getPixelsPerMillimeter*(self: AppPlatformPosix): float32 = float32(self.densityDpi) / 25.4'f32
method getPlatformDpi*(self: AppPlatformPosix): int32 = self.densityDpi
method getPlatformType*(self: AppPlatformPosix): int32 = 1
method getPlatformUIScalingRules*(self: AppPlatformPosix): UIScalingRules = UIScalingRules.PocketAndroid
method getEdition*(self: AppPlatformPosix): string = "pocket"
method useXboxControlHelpers*(self: AppPlatformPosix): bool = false
method supportsFilePicking*(self: AppPlatformPosix): bool = false
method supportsClipboard*(self: AppPlatformPosix): bool = false
method supportsVibration*(self: AppPlatformPosix): bool = false
method swapBuffers*(self: AppPlatformPosix) = discard
method finish*(self: AppPlatformPosix) = self.destroyRequested = true
when defined(android):
  method getKeyboardHeight*(self: AppPlatformPosix): float32 =
    if self.keyboardVisible: float32(keyboardHeight()) else: 0'f32

  method showKeyboard*(self: AppPlatformPosix, text: string, maxLength: int32,
                       limitInput, numbersOnly, multiline: bool, pos: Vec2) =
    AppPlatform_showKeyboard(self, text, maxLength, limitInput, numbersOnly, multiline, pos)
    Keyboard.inputCaretLocation.add Util.utf8len(text, false)
    keyboardAction(1, text.cstring, maxLength, int32(numbersOnly) or (int32(multiline) shl 1))

  method updateTextBoxText*(self: AppPlatformPosix, text: string) =
    keyboardAction(2, text.cstring, 0, 0)

  method hideKeyboard*(self: AppPlatformPosix) =
    AppPlatform_hideKeyboard(self)
    keyboardAction(0, "", 0, 0)

method calculateAvailableDiskFreeSpace*(self: AppPlatformPosix, path: string): int64 = diskFree(files.nbShellRoot.cstring)
method getTotalMemory*(self: AppPlatformPosix): int64 = memoryBytes(0)
method getAvailableMemory*(self: AppPlatformPosix): int64 = memoryBytes(1)
method getUsedMemory*(self: AppPlatformPosix): int64 = usedBytes()

method getIPAddresses*(self: AppPlatformPosix): seq[string] =
  for item in interfaces():
    result.add dotted(item.address)

method getBroadcastAddresses*(self: AppPlatformPosix): seq[string] =
  for item in interfaces():
    result.add dotted(item.broadcast)

method readAssetFile*(self: AppPlatformPosix, path: string): string =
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

proc initPlatform*(result: AppPlatformPosix, region, packageName, deviceModel: string, width, height, dpi: int32) =
  construct(AppPlatform(result))
  result.systemRegion = region
  result.applicationId = packageName
  result.engine.width = width
  result.engine.height = height
  result.densityDpi = max(1'i32, dpi)
  constructQueue(result.mainQueue)
  AppPlatform_android23.assetManager = cast[pointer](result)
  result.packageFileInterface = AndroidPackageFileInterface(platform: result)
  result.hardwareInformation.unk0 = deviceModel
  result.hardwareInformation.unk14 = max(1'i32, processorCount())
  let memory = result.getAvailableMemory()
  result.hardwareInformation.unk18 = cast[int32](uint32(memory and 0xffffffff'i64))
  result.hardwareInformation.unk1c = cast[int32](uint32((memory shr 32) and 0xffffffff'i64))
  result.hardwareInformation.unk24 = result.getScreenWidth()
  result.hardwareInformation.unk28 = result.getScreenHeight()

proc drainMainQueue*(self: AppPlatformPosix): int =
  var task: proc () {.closure, raises: [].}
  while pop[proc () {.closure, raises: [].}](self.mainQueue, task):
    task()
    inc result
