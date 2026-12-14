import api
import std/algorithm
import core/resource/coreresourceutil

var
  gpModalPresenter: pointer

proc modalErrorMessage() {.nimcall.} =
  discard

proc imageBytes(data: string): ptr int8 =
  if data.len == 0: nil else: cast[ptr int8](unsafeAddr data[0])

proc textureFromImage(image: var MceImageBuffer): MceTextureContainer =
  var blank: MceImageBuffer
  construct(blank, image.getImageDescription())
  result = initMceTextureContainer(blank)
  result.setImage(image, 0'u32)

proc supportsMSAA(self: AppPlatform): bool {.impl: "appplatform_supportsMSAA".} =
  when defined(android):
    false
  else:
    IntOption(Options.mOptions[OptionID.msaa]).values.len > 1

proc getPlatformDpi(self: AppPlatform): int32 {.impl: "appplatform_getPlatformDpi".} =
  0

proc getPlatformUIScalingRules(self: AppPlatform): UIScalingRules {.impl: "appplatform_getPlatformUIScalingRules".} =
  UIScalingRules.Desktop

proc isInitialized(T: typedesc[AppPlatform]): bool {.impl: "appplatform_isInitialized".} =
  AppPlatform.mSingleton != nil

proc singleton(T: typedesc[AppPlatform]): AppPlatform {.impl: "appplatform_singleton".} =
  if gpModalPresenter == nil:
    gpModalPresenter = AppPlatform.mSingleton.getModalErrorMessageProc()
  AppPlatform.mSingleton

proc construct(self: AppPlatform) {.impl: "appplatform_construct".} =
  self.pointerFocus = false
  self.keyboardVisible = false
  self.uriListenerRegistrationDone = false
  self.controllerType = ControllerType(0)
  construct(self.hardwareInformation)
  self.storagePermissionCallback = nil
  construct(self.appLifecycleContext)
  self.focusState = 1
  self.fileInterface = FileInterface()
  self.packageFileInterface = ReadOnlyFileInterface()
  self.scalingOverridden = false
  self.showLostFocusToasts = true
  self.allowLostFocusToasts = false
  self.threadsFrozen = false
  self.lowMemoryDevice = false
  self.tempPath = ""
  self.deviceId = ""
  self.initializerTaskGroup = nil
  AppPlatform.mSingleton = self

proc construct(self: var AppPlatformHardwareInformation) {.impl: "appplatform_constructV2".} =
  self.unk0 = ""
  self.unk4 = ""
  self.unk8 = ""
  self.unkc = ""
  self.unk10 = ""
  self.unk14 = 0
  self.unk18 = 0
  self.unk1c = 0
  self.unk20 = false
  self.unk24 = 0
  self.unk28 = 0

proc destruct(self: var AppPlatformHardwareInformation) {.impl: "appplatform_destruct".} =
  discard

proc destruct(self: AppPlatform) {.impl: "appplatform_destructV2".} =
  discard

proc initialize(self: AppPlatform) {.impl: "appplatform_initialize".} =
  let self {.cursor.} = self
  let cores = int32(threadHardwareConcurrency())
  Scheduler.singleton()[].start(uint32(if cores > 1: cores else: 2))

  self.initializerTasks.insert(proc () {.closure, raises: [].} = discard, 0)
  self.initializerTaskGroup = newTaskGroup(WorkerPool.ASYNC[], "Initialization group")
  self.initializerTaskGroup.queue(proc (): bool {.closure, raises: [].} =
    for task in self.initializerTasks:
      task()
    self.initializerTasks.setLen(0)
    true, nil, 1, -1)

proc teardown(self: AppPlatform) {.impl: "appplatform_teardown".} =
  self.initializerTaskGroup.flush()
  self.initializerTaskGroup = nil
  Scheduler.destroySingleton()

proc getDeviceId(self: AppPlatform): string {.impl: "appplatform_getDeviceId".} =
  if self.deviceId.len == 0:
    self.deviceId = self.createDeviceID()
  self.deviceId

proc getAlternateDataUrl(self: AppPlatform): string {.impl: "appplatform_getAlternateDataUrl".} =
  self.getDataUrl()

proc loadPNG(self: AppPlatform, image: var MceImageBuffer, path: string) {.impl: "appplatform_loadPNG".} =
  discard ImageUtils.loadImageFromFile(image, path)

proc loadTGA(self: AppPlatform, image: var MceImageBuffer, path: string) {.impl: "appplatform_loadTGA".} =
  discard ImageUtils.loadImageFromFile(image, path)

proc loadJPEG(self: AppPlatform, image: var MceImageBuffer, path: string) {.impl: "appplatform_loadJPEG".} =
  discard ImageUtils.loadImageFromFile(image, path)

proc loadImage(self: AppPlatform, image: var MceImageBuffer, path: string) {.impl: "appplatform_loadImage".} =
  if Util.endsWith(path, ".png"):
    self.loadPNG(image, path)
  elif Util.endsWith(path, ".tga"):
    self.loadTGA(image, path)
  elif Util.endsWith(path, ".jpeg") or Util.endsWith(path, ".jpg"):
    self.loadJPEG(image, path)

proc loadImageFromStream(self: AppPlatform, image: var MceImageBuffer, data: string) {.impl: "appplatform_loadImageFromStream".} =
  discard ImageUtils.loadImageFromMemory(image, imageBytes(data), int32(data.len))

proc loadRawTexture(self: AppPlatform, path: string): MceTextureContainer {.impl: "appplatform_loadRawTexture".} =
  var data = self.readAssetFile(path)
  initMceTextureContainer(data)

proc loadTexture(self: AppPlatform, path: string): MceTextureContainer {.impl: "appplatform_loadTexture".} =
  var description: MceImageDescription
  construct(description, 0'u32, 0'u32, MceTextureFormat(0x1c), 1'u32, false)
  var image: MceImageBuffer
  construct(image, description)
  self.loadImage(image, path)
  if image.isEmpty():
    return emptyTextureContainer()
  textureFromImage(image)

proc loadTextureFromStream(self: AppPlatform, data: string): MceTextureContainer {.impl: "appplatform_loadTextureFromStream".} =
  var description: MceImageDescription
  construct(description, 0'u32, 0'u32, MceTextureFormat(0), 1'u32, false)
  var image: MceImageBuffer
  construct(image, description)
  discard ImageUtils.loadImageFromMemory(image, imageBytes(data), int32(data.len))
  textureFromImage(image)

proc getKeyFromKeyCode(self: AppPlatform, keyCode: int32, metaState: int32, deviceId: int32): int32 {.impl: "appplatform_getKeyFromKeyCode".} =
  0

proc setPendingProtocolActivation(T: typedesc[AppPlatform], uri: ActivationUri) {.impl: "appplatform_setPendingProtocolActivation".} =
  AppPlatform.mPendingProtocolActivation = uri

proc registerUriListener(self: AppPlatform, listener: UriListener) {.impl: "appplatform_registerUriListener".} =
  self.uriListeners.add (uri: "*", listener: listener)

proc registerUriListener(self: AppPlatform, uri: string, listener: UriListener) {.impl: "appplatform_registerUriListenerV2".} =
  if uri.len == 0:
    self.uriListeners.add (uri: "*", listener: listener)
  else:
    self.uriListeners.add (uri: uri, listener: listener)

proc unregisterUriListener(self: AppPlatform, listener: UriListener) {.impl: "appplatform_unregisterUriListener".} =
  var i = 0
  while i < self.uriListeners.len:
    if self.uriListeners[i].listener == listener:
      self.uriListeners.delete(i)
    else:
      inc i

proc notifyUriListeners(self: AppPlatform, uri: ActivationUri) {.impl: "appplatform_notifyUriListeners".} =
  if uri.verb.len == 0:
    if uri.arguments.len == 0:
      return
  else:
    self.notifyUriListeners(uri, false)
  self.notifyUriListeners(uri, true)

proc notifyUriListeners(self: AppPlatform, uri: ActivationUri, wildcard: bool) {.impl: "appplatform_notifyUriListenersV2".} =
  threadMutexLock(addr AppPlatform.mProtocolMutex)
  if not self.uriListenerRegistrationDone:
    AppPlatform.mPendingProtocolActivation = uri
    threadMutexUnlock(addr AppPlatform.mProtocolMutex)
    return
  threadMutexUnlock(addr AppPlatform.mProtocolMutex)
  let key = if wildcard: "*" else: uri.verb

  for i in countdown(self.uriListeners.len - 1, 0):
    if self.uriListeners[i].uri == key:
      self.uriListeners[i].listener.onUri(uri)

proc notifyUriListenerRegistrationDone(self: AppPlatform) {.impl: "appplatform_notifyUriListenerRegistrationDone".} =
  threadMutexLock(addr AppPlatform.mProtocolMutex)
  self.uriListenerRegistrationDone = true
  let pendingArguments = AppPlatform.mPendingProtocolActivation.arguments.len
  let pendingVerb = AppPlatform.mPendingProtocolActivation.verb.len
  threadMutexUnlock(addr AppPlatform.mProtocolMutex)
  if pendingArguments != 0 or pendingVerb != 0:
    let pending = AppPlatform.mPendingProtocolActivation
    self.notifyUriListeners(pending)
    AppPlatform.mPendingProtocolActivation = ActivationUri(verb: "", arguments: initHashMap[string, string](10))

proc fireLowMemory(self: AppPlatform) {.impl: "appplatform_fireLowMemory".} =
  for entry in self.listeners:
    entry.listener.onLowMemory()

proc fireAppSuspended(self: AppPlatform) {.impl: "appplatform_fireAppSuspended".} =
  self.appLifecycleContext.setHasGraphicsContext(false)
  for i in countdown(self.listeners.len - 1, 0):
    self.listeners[i].listener.onAppSuspended()
  for entry in self.listeners:
    entry.listener.onLowMemory()

proc fireAppResumed(self: AppPlatform) {.impl: "appplatform_fireAppResumed".} =
  self.appLifecycleContext.setHasGraphicsContext(true)
  for entry in self.listeners:
    entry.listener.onAppResumed()

proc fireAppFocusLost(self: AppPlatform) {.impl: "appplatform_fireAppFocusLost".} =
  self.appLifecycleContext.setFocus(false)
  for entry in self.listeners:
    entry.listener.onAppFocusLost()

proc fireAppFocusGained(self: AppPlatform) {.impl: "appplatform_fireAppFocusGained".} =
  self.appLifecycleContext.setFocus(true)
  for entry in self.listeners:
    entry.listener.onAppFocusGained()

proc fireAppTerminated(self: AppPlatform) {.impl: "appplatform_fireAppTerminated".} =
  for entry in self.listeners:
    entry.listener.terminate()

proc fireAppConfigurationChanged(self: AppPlatform) {.impl: "appplatform_fireAppConfigurationChanged".} =
  discard

proc fireAppPaused(self: AppPlatform) {.impl: "appplatform_fireAppPaused".} =
  for entry in self.listeners:
    entry.listener.onAppPaused()

proc discardBackbuffer(self: AppPlatform) {.impl: "appplatform_discardBackbuffer".} =
  discard

proc pickFile(self: AppPlatform, settings: var FilePickerSettings) {.impl: "appplatform_pickFile".} =
  discard

proc supportsFilePicking(self: AppPlatform): bool {.impl: "appplatform_supportsFilePicking".} =
  false

proc supportsClipboard(self: AppPlatform): bool {.impl: "appplatform_supportsClipboard".} =
  false

proc setClipboard(self: AppPlatform, text: string) {.impl: "appplatform_setClipboard".} =
  discard

proc supportsBeihai(self: AppPlatform): bool {.impl: "appplatform_supportsBeihai".} =
  false

proc pushNotificationReceived(self: AppPlatform, message: PushNotificationMessage) {.impl: "appplatform_pushNotificationReceived".} =
  for entry in self.listeners:
    entry.listener.onPushNotificationReceived(message)

proc openStoragePermissionRequest(self: AppPlatform, reason: PermissionRequestReason, callback: proc () {.closure, raises: [].}) {.impl: "appplatform_openStoragePermissionRequest".} =
  self.storagePermissionCallback = callback
  self.runStoragePermissionResultCallback()

proc setStorageDirectory(self: AppPlatform, directory: FileStorageDirectory, force: bool) {.impl: "appplatform_setStorageDirectory".} =
  discard

proc setInitialStorageDirectory(self: AppPlatform, directory: FileStorageDirectory): FileStorageDirectory {.impl: "appplatform_setInitialStorageDirectory".} =
  FileStorageDirectory(3)

proc getStorageDirectory(self: AppPlatform): FileStorageDirectory {.impl: "appplatform_getStorageDirectory".} =
  FileStorageDirectory(2)

proc setStorageDirectoryChangeDenied(self: AppPlatform, callback: proc (a0: FileStorageDirectory) {.closure, raises: [].}) {.impl: "appplatform_setStorageDirectoryChangeDenied".} =
  discard

proc setStorageDirectoryChanged(self: AppPlatform, callback: proc (a0: string) {.closure, raises: [].}) {.impl: "appplatform_setStorageDirectoryChanged".} =
  discard

proc runStoragePermissionResultCallback(self: AppPlatform) {.impl: "appplatform_runStoragePermissionResultCallback".} =
  if self.storagePermissionCallback != nil:
    let callback = self.storagePermissionCallback
    self.queueForMainThread(proc () {.closure, raises: [].} = callback())
    self.storagePermissionCallback = nil

proc hasExternalStoragePermission(self: AppPlatform): bool {.impl: "appplatform_hasExternalStoragePermission".} =
  true

proc createHolographicPlatform(self: AppPlatform, a0: bool): HolographicPlatform {.impl: "appplatform_createHolographicPlatform".} =
  newHolographicPlatform()

proc createAndroidLaunchIntent(self: AppPlatform): pointer {.impl: "appplatform_createAndroidLaunchIntent".} =
  nil

proc setAllowLostFocusToasts(self: AppPlatform, allow: bool) {.impl: "appplatform_setAllowLostFocusToasts".} =
  self.allowLostFocusToasts = allow

proc setShowLostFocusToasts(self: AppPlatform, show: bool) {.impl: "appplatform_setShowLostFocusToasts".} =
  self.showLostFocusToasts = show

proc getShowLostFocusToasts(self: AppPlatform): bool {.impl: "appplatform_getShowLostFocusToasts".} =
  self.showLostFocusToasts and self.allowLostFocusToasts

proc showKeyboard(self: AppPlatform, text: string, maxLength: int32, limitInput: bool, numbersOnly: bool, multiline: bool, pos: Vec2) {.impl: "appplatform_showKeyboard".} =
  self.keyboardVisible = true

proc hideKeyboard(self: AppPlatform) {.impl: "appplatform_hideKeyboard".} =
  self.keyboardVisible = false

proc isFullScreenKeyboard(self: AppPlatform): bool {.impl: "appplatform_isFullScreenKeyboard".} =
  false

proc getKeyboardHeight(self: AppPlatform): float32 {.impl: "appplatform_getKeyboardHeight".} =
  0.0'f32

proc hideMousePointer(self: AppPlatform) {.impl: "appplatform_hideMousePointer".} =
  discard

proc showMousePointer(self: AppPlatform) {.impl: "appplatform_showMousePointer".} =
  discard

proc getPointerFocus(self: AppPlatform): bool {.impl: "appplatform_getPointerFocus".} =
  self.pointerFocus

proc setPointerFocus(self: AppPlatform, focus: bool) {.impl: "appplatform_setPointerFocus".} =
  self.pointerFocus = focus

proc toggleSimulateTouchWithMouse(self: AppPlatform) {.impl: "appplatform_toggleSimulateTouchWithMouse".} =
  discard

proc getModalErrorMessageProc(self: AppPlatform): pointer {.impl: "appplatform_getModalErrorMessageProc".} =
  cast[pointer](modalErrorMessage)

proc updateLocalization(self: AppPlatform, locale: string) {.impl: "appplatform_updateLocalization".} =
  discard

proc setSleepEnabled(self: AppPlatform, enabled: bool) {.impl: "appplatform_setSleepEnabled".} =
  discard

proc readAssetFile(self: AppPlatform, path: string): string {.impl: "appplatform_readAssetFile".} =
  let file = stdioFopen(path, "rb")
  if file == nil:
    return ""
  result = newString(McFile.getRemainingSize(file))
  if result.len > 0:
    discard stdioFread(addr result[0], 1'u32, uint32(result.len), file)
  discard stdioFclose(file)

proc readAssetFileZipped(self: AppPlatform, zipPath: string, path: string): string {.impl: "appplatform_readAssetFileZipped".} =
  var stream = ""
  let zip = unzOpen64(zipPath, nil)
  if zip != nil:
    if unzLocateFile(zip, path, 2) == 0:
      if unzOpenCurrentFile(zip) == 0:
        var buffer: array[256, uint8]
        var count = 0'i32
        while true:
          count = unzReadCurrentFile(zip, addr buffer[0], 0xff'u32)
          if count < 1:
            break
          let start = stream.len
          stream.setLen(start + int(count))
          copyMem(addr stream[start], addr buffer[0], int(count))
        if count != 0:
          discard unzCloseCurrentFile(zip)
          discard unzClose(zip)
          return ""
      discard unzCloseCurrentFile(zip)
    discard unzClose(zip)
  result = stream

proc listAssetFilesIn(self: AppPlatform, path: string, extension: string): seq[string] {.impl: "appplatform_listAssetFilesIn".} =
  let found = new(seq[string])
  discard McFile.forEachIn(path, false, proc (name: string, info: pointer) {.closure, raises: [].} =
    if McFile.isDirectory(cast[ptr McFileStat](info)[]):
      return
    if extension.len == 0 or Util.getExtension(name) == extension:
      found[].add(name))
  found[].sort()
  var last = ""
  for name in found[]:
    if result.len == 0 or name != last:
      result.add(name)
      last = name

proc getFormattedDateString(self: AppPlatform, time: int32): string {.impl: "appplatform_getFormattedDateString".} =
  var tm: LibcTm
  discard libcLocaltime(time, tm)
  result = timePutDate(tm)

proc getFileTimestamp(self: AppPlatform, time: int32): string {.impl: "appplatform_getFileTimestamp".} =
  ""

proc checkLicense(self: AppPlatform): int32 {.impl: "appplatform_checkLicense".} =
  0

proc hasBuyButtonWhenInvalidLicense(self: AppPlatform): bool {.impl: "appplatform_hasBuyButtonWhenInvalidLicense".} =
  false

proc uploadPlatformDependentData(self: AppPlatform, size: int32, data: pointer) {.impl: "appplatform_uploadPlatformDependentData".} =
  discard

proc isNetworkEnabled(self: AppPlatform, onlyWifiAllowed: bool): bool {.impl: "appplatform_isNetworkEnabled".} =
  true

proc buyGame(self: AppPlatform) {.impl: "appplatform_buyGame".} =
  discard

proc finish(self: AppPlatform) {.impl: "appplatform_finish".} =
  discard

proc launchUri(self: AppPlatform, uri: string) {.impl: "appplatform_launchUri".} =
  discard

proc useXboxControlHelpers(self: AppPlatform): bool {.impl: "appplatform_useXboxControlHelpers".} =
  false

proc showPointMenuCursor(self: AppPlatform): bool {.impl: "appplatform_showPointMenuCursor".} =
  false

proc getBuildPlatform(self: AppPlatform): int32 {.impl: "appplatform_getBuildPlatform".} =
  -1

proc getPlatformType(self: AppPlatform): int32 {.impl: "appplatform_getPlatformType".} =
  1

proc getDpi(self: AppPlatform): int32 {.impl: "appplatform_getDpi".} =
  if self.scalingOverridden: self.dpi else: self.getPlatformDpi()

proc setDpi(self: AppPlatform, dpi: int32) {.impl: "appplatform_setDpi".} =
  self.scalingOverridden = true
  self.dpi = dpi

proc getUIScalingRules(self: AppPlatform): UIScalingRules {.impl: "appplatform_getUIScalingRules".} =
  if self.scalingOverridden: self.uiScalingRules else: self.getPlatformUIScalingRules()

proc setUIScalingRules(self: AppPlatform, rules: UIScalingRules) {.impl: "appplatform_setUIScalingRules".} =
  self.uiScalingRules = rules
  self.scalingOverridden = true

proc setControllerType(self: AppPlatform, controllerType: ControllerType) {.impl: "appplatform_setControllerType".} =
  self.controllerType = controllerType

proc getControllerType(self: AppPlatform): ControllerType {.impl: "appplatform_getControllerType".} =
  self.controllerType

proc hasIDEProfiler(self: AppPlatform): bool {.impl: "appplatform_hasIDEProfiler".} =
  false

proc getMaxActiveTesselatorChunks(self: AppPlatform): int32 {.impl: "appplatform_getMaxActiveTesselatorChunks".} =
  let t = self.getPlatformType()
  if t == 0: 50
  elif t == 2: 25
  else: 10

proc getPlatformStringVar(self: AppPlatform, id: int32): string {.impl: "appplatform_getPlatformStringVar".} =
  "<getPlatformStringVar NotImplemented>"

proc getAvailableMemory(self: AppPlatform): int64 {.impl: "appplatform_getAvailableMemory".} =
  0

proc getTotalMemory(self: AppPlatform): int64 {.impl: "appplatform_getTotalMemory".} =
  0

proc getUsedMemory(self: AppPlatform): int64 {.impl: "appplatform_getUsedMemory".} =
  0

proc calculateIfLowMemoryDevice(self: AppPlatform) {.impl: "appplatform_calculateIfLowMemoryDevice".} =
  let available = AppPlatform.singleton().getAvailableMemory()
  self.lowMemoryDevice = cast[uint64](available - 1) < 0x1ea00000'u64

proc isLowMemoryDevice(self: AppPlatform): bool {.impl: "appplatform_isLowMemoryDevice".} =
  self.lowMemoryDevice

proc getBroadcastAddresses(self: AppPlatform): seq[string] {.impl: "appplatform_getBroadcastAddresses".} =
  @[]

proc getIPAddresses(self: AppPlatform): seq[string] {.impl: "appplatform_getIPAddresses".} =
  @[]

proc getModelName(self: AppPlatform): string {.impl: "appplatform_getModelName".} =
  self.hardwareInformation.unk0

proc getHardwareInformation(self: AppPlatform): AppPlatformHardwareInformation {.impl: "appplatform_getHardwareInformation".} =
  self.hardwareInformation

proc getHardwareInformationToModify(self: AppPlatform): var AppPlatformHardwareInformation {.impl: "appplatform_getHardwareInformationToModify".} =
  self.hardwareInformation

proc setFullscreenMode(self: AppPlatform, mode: FullscreenMode) {.impl: "appplatform_setFullscreenMode".} =
  discard

proc isNetworkThrottled(self: AppPlatform): bool {.impl: "appplatform_isNetworkThrottled".} =
  not self.isNetworkEnabled(true)

proc trackPurchaseEvent(self: AppPlatform, contentId: string, contentType: string, revenue: string, clientId: string, userId: string) {.impl: "appplatform_trackPurchaseEvent".} =
  discard

proc collectGraphicsHardwareDetails(self: AppPlatform) {.impl: "appplatform_collectGraphicsHardwareDetails".} =
  discard

proc getEdition(self: AppPlatform): string {.impl: "appplatform_getEdition".} =
  "pocket"

proc realmsBeta(self: AppPlatform): bool {.impl: "appplatform_realmsBeta".} =
  false

proc getAppLifecycleContext(self: AppPlatform): var AppLifecycleContext {.impl: "appplatform_getAppLifecycleContext".} =
  self.appLifecycleContext

proc speakTextToSpeech(self: AppPlatform, text: string) {.impl: "appplatform_speakTextToSpeech".} =
  discard

proc setTextToSpeechEnabled(self: AppPlatform, enabled: bool) {.impl: "appplatform_setTextToSpeechEnabled".} =
  self.textToSpeechEnabled = enabled
  if not enabled:
    self.stopTextToSpeech()

proc getTextToSpeechEnabled(self: AppPlatform): bool {.impl: "appplatform_getTextToSpeechEnabled".} =
  self.textToSpeechEnabled

proc stopTextToSpeech(self: AppPlatform) {.impl: "appplatform_stopTextToSpeech".} =
  discard

proc isTextToSpeechSpeaking(self: AppPlatform): bool {.impl: "appplatform_isTextToSpeechSpeaking".} =
  false

proc isFireTV(self: AppPlatform): bool {.impl: "appplatform_isFireTV".} =
  false

proc getDefaultInputMode(self: AppPlatform): InputMode {.impl: "appplatform_getDefaultInputMode".} =
  let platformType = self.getPlatformType()
  if platformType == 1: InputMode(2)
  elif platformType == 2: InputMode(3)
  else: InputMode(1)

proc getFocusState(self: AppPlatform): int32 {.impl: "appplatform_getFocusState".} =
  self.focusState

proc getTempPath(self: AppPlatform): string {.impl: "appplatform_getTempPath".} =
  if self.tempPath.len == 0:
    self.tempPath = self.getPlatformTempPath() & "/minecraftpe"
    discard McFile.createFolder(self.tempPath)
  self.tempPath

proc getSettingsPath(self: AppPlatform): string {.impl: "appplatform_getSettingsPath".} =
  self.getUserdataPath() & AppPlatform.SETTINGS_PATH

proc getUserdataPathForLevels(self: AppPlatform): string {.impl: "appplatform_getUserdataPathForLevels".} =
  self.getUserdataPath()

proc getApiEnvironmentPath(self: AppPlatform): string {.impl: "appplatform_getApiEnvironmentPath".} =
  self.getUserdataPath()

proc showDialog(self: AppPlatform, dialogId: int32) {.impl: "appplatform_showDialog".} =
  discard

proc createUserInput(self: AppPlatform) {.impl: "appplatform_createUserInput".} =
  discard

proc createUserInput(self: AppPlatform, dialogId: int32) {.impl: "appplatform_createUserInputV2".} =
  self.showDialog(dialogId)
  self.createUserInput()

proc getUserInputStatus(self: AppPlatform): int32 {.impl: "appplatform_getUserInputStatus".} =
  0

proc getUserInput(self: AppPlatform): seq[string] {.impl: "appplatform_getUserInput".} =
  @[]

proc getFileInterface(self: AppPlatform, fileSystem: ResourceFileSystem): FileInterface {.impl: "appplatform_getFileInterface".} =
  if int32(fileSystem) == 1: self.packageFileInterface else: self.fileInterface

proc copyImportFileToTempFolder(self: AppPlatform, path: string): string {.impl: "appplatform_copyImportFileToTempFolder".} =
  let target = self.tempPath & "/" & Util.getFileNameWithExt(path)
  if McFile.copyFile(path, target): target else: ""

proc getScreenWidth(self: AppPlatform): int32 {.impl: "appplatform_getScreenWidth".} =
  854

proc getScreenHeight(self: AppPlatform): int32 {.impl: "appplatform_getScreenHeight".} =
  480

proc setScreenSize(self: AppPlatform, width: int32, height: int32) {.impl: "appplatform_setScreenSize".} =
  discard

proc setWindowSize(self: AppPlatform, width: int32, height: int32) {.impl: "appplatform_setWindowSize".} =
  discard

proc setWindowText(self: AppPlatform, text: string) {.impl: "appplatform_setWindowText".} =
  discard

proc getPixelsPerMillimeter(self: AppPlatform): float32 {.impl: "appplatform_getPixelsPerMillimeter".} =
  10.0'f32

proc updateTextBoxText(self: AppPlatform, text: string) {.impl: "appplatform_updateTextBoxText".} =
  discard

proc isKeyboardVisible(self: AppPlatform): bool {.impl: "appplatform_isKeyboardVisible".} =
  self.keyboardVisible

proc supportsVibration(self: AppPlatform): bool {.impl: "appplatform_supportsVibration".} =
  true

proc vibrate(self: AppPlatform, milliseconds: int32) {.impl: "appplatform_vibrate".} =
  discard

proc getAssetFileFullPath(self: AppPlatform, path: string): string {.impl: "appplatform_getAssetFileFullPath".} =
  path

proc StringizeUIScalingRules(T: typedesc[AppPlatform], rules: UIScalingRules): string {.impl: "appplatform_StringizeUIScalingRules".} =
  case int32(ord(rules))
  of 0: "Desktop"
  of 1: "PocketApple"
  of 2: "PocketAndroid"
  of 3: "PocketWindows"
  else: "BadUIScalingRules"

proc addListener(self: AppPlatform, listener: AppPlatformListener, priority: float32) {.impl: "appplatform_addListener".} =
  var i = 0
  while i < self.listeners.len and self.listeners[i].priority <= priority:
    inc i
  self.listeners.insert((priority: priority, listener: unowned(listener)), i)

proc removeListener(self: AppPlatform, listener: AppPlatformListener) {.impl: "appplatform_removeListener".} =
  for i in 0 ..< self.listeners.len:
    if self.listeners[i].listener == listener:
      self.listeners.delete(i)
      return

proc getDefaultSafeZoneScale(self: AppPlatform): float32 {.impl: "appplatform_getDefaultSafeZoneScale".} =
  if self.getPlatformType() == 2: 0.9'f32 else: 1.0'f32

proc isReadyForGameUpdate(self: AppPlatform): bool {.impl: "appplatform_isReadyForGameUpdate".} =
  self.initializerTaskGroup.isEmpty()

proc queueInitializerTask(self: AppPlatform, task: proc () {.closure, raises: [].}) {.impl: "appplatform_queueInitializerTask".} =
  self.initializerTasks.add task

proc setThreadsFrozen(self: AppPlatform, frozen: bool) {.impl: "appplatform_setThreadsFrozen".} =
  self.threadsFrozen = frozen

proc areThreadsFrozen(self: AppPlatform): bool {.impl: "appplatform_areThreadsFrozen".} =
  self.threadsFrozen

proc getSecureStorage(self: AppPlatform): SecureStorage {.impl: "appplatform_getSecureStorage".} =
  NullSecureStorage()

proc compareAppReceiptToLocalReceipt(self: AppPlatform, receipt: string): bool {.impl: "appplatform_compareAppReceiptToLocalReceipt".} =
  false

proc hasHardwareBackButton(self: AppPlatform): bool {.impl: "appplatform_hasHardwareBackButton".} =
  false

listLinkGone = proc (owner: pointer) {.nimcall, raises: [], gcsafe.} =
  {.cast(gcsafe).}:
    let platform = AppPlatform.mSingleton
    if platform != nil:
      var i = 0
      while i < platform.listeners.len:
        if cast[pointer](platform.listeners[i].listener) == owner:
          platform.listeners.delete(i)
        else:
          inc i
