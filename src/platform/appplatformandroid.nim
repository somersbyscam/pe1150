import api

type
  SwapScopeTimer = object
    parent: ptr SwapScopeTimer
    time: float64
    frameTime: float64
    scope: int32

staticinit 16:

  AppPlatform_android.gMainQueue.constructQueue()
  construct[proc () {.closure, raises: [].}](AppPlatform_android.nativeCallQueue)
proc androidPackageName(vr: bool, platform: AppPlatform_android): string =
  if vr: "com.mojang.minecraftvr"
  elif platform.isFireTV(): "com.mojang.minecraftfiretv"
  else: "com.mojang.minecraftpe"

proc swapRedBlue(pixel: uint32): uint32 =
  ((pixel and 0xff'u32) shl 16) or ((pixel shr 16) and 0xff'u32) or (pixel and 0xff00ff00'u32)

proc CallStringMethod(self: AppPlatform_android, env: pointer, methodId: pointer): string {.impl: "appplatformandroid_CallStringMethod".} =
  result = ""
  discard jniCallStringMethod(env, self.activityObject, methodId, result)

proc construct(self: AppPlatform_android) {.impl: "appplatformandroid_construct".} =
  construct(AppPlatform(self))
  self.unkb8 = -1
  self.screenWidth = 854
  self.screenHeight = 480
  self.unkc4 = ""
  self.storageDirectoryChangeDenied = nil
  self.storageDirectoryChanged = nil
  self.externalStoragePath = ""
  self.currentStoragePath = ""
  self.platformTempPath = ""
  self.internalStoragePath = ""
  self.userdataPath = ""
  self.unk100 = false
  self.nativeActivity = nil
  self.systemRegion = ""
  self.tablet = false
  self.fireTV = false
  self.javaVM = nil
  self.hardwareInformationChanged = false
  self.initialized = false
  self.firstSnoopLaunch = false
  self.engine = nil

proc init(self: AppPlatform_android, javaVM: pointer): int32 {.impl: "appplatformandroid_init".} =
  if self.initialized:
    return -1
  var attacher: JVMAttacher
  construct(attacher, javaVM)
  defer: destruct(attacher)
  var env = attacher.getEnv()
  if env == nil:
    return -2
  discard jniAttachCurrentThread(javaVM, env, nil)
  let mainActivity = jniFindClass(env, "com/mojang/minecraftpe/MainActivity")
  if mainActivity == nil:
    return -3
  AppPlatform_android.activityClass = jniNewGlobalRef(env, mainActivity)
  AppPlatform_android.gHardwareInformationClass = jniNewGlobalRef(env, jniFindClass(env, "com/mojang/minecraftpe/HardwareInformation"))
  AppPlatform_android.gBuildClass = jniNewGlobalRef(env, jniFindClass(env, "android/os/Build"))
  let activityClass = AppPlatform_android.activityClass
  let hardwareClass = AppPlatform_android.gHardwareInformationClass
  template inst(target: untyped, clazz: pointer, name, signature: string) =
    target = jniGetMethodId(env, clazz, name, signature)

  AppPlatform_android.mMethodSaveScreenshot = jniGetStaticMethodId(env, activityClass, "saveScreenshot", "(Ljava/lang/String;II[I)V")
  inst(AppPlatform_android.mPostScreenshotToFacebook, activityClass, "postScreenshotToFacebook", "(Ljava/lang/String;II[I)V")
  inst(AppPlatform_android.mGetImageData, activityClass, "getImageData", "(Ljava/lang/String;)[I")
  inst(AppPlatform_android.mReadAssetFile, activityClass, "getFileDataBytes", "(Ljava/lang/String;)[B")
  inst(AppPlatform_android.mShowDialog, activityClass, "displayDialog", "(I)V")
  inst(AppPlatform_android.mMethodTick, activityClass, "tick", "()V")
  inst(AppPlatform_android.mMethodFinish, activityClass, "quit", "()V")
  inst(AppPlatform_android.mMethodUserInputInitiate, activityClass, "initiateUserInput", "(I)V")
  inst(AppPlatform_android.mMethodUserInputStatus, activityClass, "getUserInputStatus", "()I")
  inst(AppPlatform_android.mMethodUserInputString, activityClass, "getUserInputString", "()[Ljava/lang/String;")
  inst(AppPlatform_android.mMethodGetFormattedDateString, activityClass, "getFormattedDateString", "(I)Ljava/lang/String;")
  inst(AppPlatform_android.mMethodGetFileTimestamp, activityClass, "getFileTimestamp", "(I)Ljava/lang/String;")
  inst(AppPlatform_android.mMethodCheckLicense, activityClass, "checkLicense", "()I")
  inst(AppPlatform_android.mMethodHasBuyButton, activityClass, "hasBuyButtonWhenInvalidLicense", "()Z")
  inst(AppPlatform_android.mMethodBuyGame, activityClass, "buyGame", "()V")
  inst(AppPlatform_android.mMethodVibrate, activityClass, "vibrate", "(I)V")
  inst(AppPlatform_android.mMethodSetIsPowerVR, activityClass, "setIsPowerVR", "(Z)V")
  inst(AppPlatform_android.mMethodIsNetworkEnabled, activityClass, "isNetworkEnabled", "(Z)Z")
  inst(AppPlatform_android.mMethodGetPixelsPerMillimeter, activityClass, "getPixelsPerMillimeter", "()F")
  inst(AppPlatform_android.mMethodGetPlatformStringVar, activityClass, "getPlatformStringVar", "(I)Ljava/lang/String;")
  AppPlatform_android.classWindow = jniNewGlobalRef(env, jniFindClass(env, "android/view/Window"))
  AppPlatform_android.classContext = jniNewGlobalRef(env, jniFindClass(env, "android/content/Context"))
  AppPlatform_android.classView = jniNewGlobalRef(env, jniFindClass(env, "android/view/View"))
  AppPlatform_android.classInputManager = jniNewGlobalRef(env, jniFindClass(env, "android/view/inputmethod/InputMethodManager"))
  AppPlatform_android.fieldINPUT_METHOD_SERVICE = jniGetStaticFieldId(env, AppPlatform_android.classContext, "INPUT_METHOD_SERVICE", "Ljava/lang/String;")
  inst(AppPlatform_android.mMethodGetSystemService, activityClass, "getSystemService", "(Ljava/lang/String;)Ljava/lang/Object;")
  inst(AppPlatform_android.mMethodGetWindow, activityClass, "getWindow", "()Landroid/view/Window;")
  inst(AppPlatform_android.mMethodGetDecorView, AppPlatform_android.classWindow, "getDecorView", "()Landroid/view/View;")
  inst(AppPlatform_android.mMethodShowSoftInput, AppPlatform_android.classInputManager, "showSoftInput", "(Landroid/view/View;I)Z")
  inst(AppPlatform_android.mMethodGetWindowToken, AppPlatform_android.classView, "getWindowToken", "()Landroid/os/IBinder;")
  inst(AppPlatform_android.mMethodHideSoftInput, AppPlatform_android.classInputManager, "hideSoftInputFromWindow", "(Landroid/os/IBinder;I)Z")
  inst(AppPlatform_android.mMethodGetKeyFromKeyCode, activityClass, "getKeyFromKeyCode", "(III)I")
  inst(AppPlatform_android.mMethodUpdateLocalization, activityClass, "updateLocalization", "(Ljava/lang/String;Ljava/lang/String;)V")
  inst(AppPlatform_android.mMethodShowKeyboard, activityClass, "showKeyboard", "(Ljava/lang/String;IZZ)V")
  inst(AppPlatform_android.mMethodHideKeyboard, activityClass, "hideKeyboard", "()V")
  inst(AppPlatform_android.mMethodKeyboardHeight, activityClass, "getKeyboardHeight", "()F")
  inst(AppPlatform_android.mMethodUpdateTextboxText, activityClass, "updateTextboxText", "(Ljava/lang/String;)V")
  inst(AppPlatform_android.mMethodGetCursorPosition, activityClass, "getCursorPosition", "()I")
  inst(AppPlatform_android.mMethodGetAccessToken, activityClass, "getAccessToken", "()Ljava/lang/String;")
  inst(AppPlatform_android.mMethodGetClientId, activityClass, "getClientId", "()Ljava/lang/String;")
  inst(AppPlatform_android.mMethodGetProfileId, activityClass, "getProfileId", "()Ljava/lang/String;")
  inst(AppPlatform_android.mMethodGetProfileName, activityClass, "getProfileName", "()Ljava/lang/String;")
  inst(AppPlatform_android.mMethodBroadcastAddresses, activityClass, "getBroadcastAddresses", "()[Ljava/lang/String;")
  inst(AppPlatform_android.mMethodGetIPAddresses, activityClass, "getIPAddresses", "()[Ljava/lang/String;")
  inst(AppPlatform_android.mMethodGetTotalMemory, activityClass, "getTotalMemory", "()J")
  inst(AppPlatform_android.mMethodGetUsedMemory, activityClass, "getUsedMemory", "()J")
  inst(AppPlatform_android.mMethodGetAvailableMemory, activityClass, "getAvailableMemory", "()J")
  inst(AppPlatform_android.mMethodLaunchUri, activityClass, "launchUri", "(Ljava/lang/String;)V")
  inst(AppPlatform_android.mMethodSetClipboard, activityClass, "setClipboard", "(Ljava/lang/String;)V")
  inst(AppPlatform_android.mMethodGetLaunchIntent, activityClass, "createAndroidLaunchIntent", "()Landroid/content/Intent;")
  inst(AppPlatform_android.mMethodCalculateAvailableDiskFreeSpace, activityClass, "calculateAvailableDiskFreeSpace", "(Ljava/lang/String;)J")
  inst(AppPlatform_android.mMethodStartTextToSpeech, activityClass, "startTextToSpeech", "(Ljava/lang/String;)V")
  inst(AppPlatform_android.mMethodStopTextToSpeech, activityClass, "stopTextToSpeech", "()V")
  inst(AppPlatform_android.mMethodIsTextToSpeechInProgress, activityClass, "isTextToSpeechInProgress", "()Z")
  inst(AppPlatform_android.mMethodSetTextToSpeechEnabled, activityClass, "setTextToSpeechEnabled", "(Z)V")
  inst(AppPlatform_android.mMethodGetExternalStoragePath, activityClass, "getExternalStoragePath", "()Ljava/lang/String;")
  inst(AppPlatform_android.mMethodRequestStoragePermission, activityClass, "requestStoragePermission", "(I)V")
  inst(AppPlatform_android.mMethodHasWriteExternalStoragePermission, activityClass, "hasWriteExternalStoragePermission", "()Z")
  inst(AppPlatform_android.methodTrackPurchaseEvent, activityClass, "trackPurchaseEvent", "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V")
  inst(AppPlatform_android.mMethodPickImage, activityClass, "pickImage", "(J)V")
  inst(AppPlatform_android.mMethodSetFileDialogCallback, activityClass, "setFileDialogCallback", "(J)V")
  inst(AppPlatform_android.gMethodCreateDeviceID, activityClass, "createDeviceID", "()Ljava/lang/String;")
  inst(AppPlatform_android.gMethodCreateUUID, activityClass, "createUUID", "()Ljava/lang/String;")
  template stat(target: untyped, name, signature: string) =
    target = jniGetStaticMethodId(env, hardwareClass, name, signature)
  stat(AppPlatform_android.gMethodGetDeviceModelName, "getDeviceModelName", "()Ljava/lang/String;")
  stat(AppPlatform_android.gMethodGetAndroidVersion, "getAndroidVersion", "()Ljava/lang/String;")
  stat(AppPlatform_android.gMethodGetCPUType, "getCPUType", "()Ljava/lang/String;")
  stat(AppPlatform_android.gMethodGetCPUName, "getCPUName", "()Ljava/lang/String;")
  stat(AppPlatform_android.gMethodGetCPUFeatures, "getCPUFeatures", "()Ljava/lang/String;")
  stat(AppPlatform_android.gMethodGetNumCores, "getNumCores", "()I")
  if jniExceptionOccurred(env) != nil:
    jniExceptionClear(env)
  AppPlatform_android.gVM = javaVM
  self.javaVM = javaVM
  self.initialized = true
  0x10004

proc initConsts(self: AppPlatform_android, engine: ptr MC_ENGINE): int32 {.impl: "appplatformandroid_initConsts".} =
  self.engine = engine
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  let env = attacher.getEnv()
  let activityClass = AppPlatform_android.activityClass
  let activity = self.activityObject
  let widthId = jniGetMethodId(env, activityClass, "getScreenWidth", "()I")
  let heightId = jniGetMethodId(env, activityClass, "getScreenHeight", "()I")
  let modelId = jniGetMethodId(env, activityClass, "getDeviceModel", "()Ljava/lang/String;")
  let versionId = jniGetMethodId(env, activityClass, "getAndroidVersion", "()I")
  let localeId = jniGetMethodId(env, activityClass, "getLocale", "()Ljava/lang/String;")
  let snooperId = jniGetMethodId(env, activityClass, "isFirstSnooperStart", "()Z")
  let hardwareChangedId = jniGetMethodId(env, activityClass, "hasHardwareChanged", "()Z")
  let tabletId = jniGetMethodId(env, activityClass, "isTablet", "()Z")
  self.fireTV = false
  self.screenWidth = javaGetScreenWidth(env, activity, widthId)
  self.screenHeight = javaGetScreenHeight(env, activity, heightId)
  let androidVersion = javaGetAndroidVersion(env, activity, versionId)
  Gl.hardwareOverideOpenGLES3 = androidVersion < 0x12
  let model = self.CallStringMethod(env, modelId)
  if model.len != 0:
    self.unkc4 = model
  self.systemRegion = self.CallStringMethod(env, localeId)
  self.storageDirectory = FileStorageDirectory(3)
  let canWrite = javaHasWriteExternalStoragePermission(env, activity, AppPlatform_android.mMethodHasWriteExternalStoragePermission)
  self.externalStoragePath = self.CallStringMethod(env, AppPlatform_android.mMethodGetExternalStoragePath)
  if canWrite:
    let externalOptions = self.externalStoragePath & AppPlatform.HOME_PATH & AppPlatform.SETTINGS_PATH
    var internalOptions = self.getAppDataOptionsLocation()
    if not McFile.folderExists(internalOptions):
      discard McFile.createFolder(internalOptions)
    internalOptions.add "options.txt"
    if not McFile.exists(internalOptions):
      if McFile.folderExists(externalOptions):
        discard McFile.copyFile(externalOptions, internalOptions)
  discard self.setInitialStorageDirectory(FileStorageDirectory(int32(if canWrite: 1 else: 2)))
  var filesDirId: pointer = nil
  let contextWrapper = jniFindClass(env, "android/content/ContextWrapper")
  if contextWrapper != nil:
    filesDirId = jniGetMethodId(env, contextWrapper, "getFilesDir", "()Ljava/io/File;")
  var pathId: pointer = nil
  let fileClass = jniFindClass(env, "java/io/File")
  if fileClass != nil:
    pathId = jniGetMethodId(env, fileClass, "getPath", "()Ljava/lang/String;")
  var text: JStringToString
  construct(text, env, jniCallObjectMethod(env, jniCallObjectMethod(env, activity, filesDirId), pathId))
  self.internalStoragePath = text.value
  let contextWrapperAgain = jniFindClass(env, "android/content/ContextWrapper")
  var cacheDirId: pointer = nil
  if contextWrapperAgain != nil:
    cacheDirId = jniGetMethodId(env, contextWrapperAgain, "getCacheDir", "()Ljava/io/File;")
  construct(text, env, jniCallObjectMethod(env, jniCallObjectMethod(env, activity, cacheDirId), pathId))
  self.platformTempPath = text.value
  self.firstSnoopLaunch = javaIsFirstSnooperStart(env, activity, snooperId)
  self.hardwareInformationChanged = javaHasHardwareChanged(env, activity, hardwareChangedId)
  self.tablet = javaIsTablet(env, activity, tabletId)
  let hardwareClass = AppPlatform_android.gHardwareInformationClass
  javaHardwareString(env, hardwareClass, AppPlatform_android.gMethodGetDeviceModelName, self.hardwareInformation.unk0)
  javaHardwareString(env, hardwareClass, AppPlatform_android.gMethodGetAndroidVersion, self.hardwareInformation.unk4)
  javaHardwareString(env, hardwareClass, AppPlatform_android.gMethodGetCPUType, self.hardwareInformation.unk8)
  javaHardwareString(env, hardwareClass, AppPlatform_android.gMethodGetCPUName, self.hardwareInformation.unkc)
  javaHardwareString(env, hardwareClass, AppPlatform_android.gMethodGetCPUFeatures, self.hardwareInformation.unk10)
  self.hardwareInformation.unk14 = javaHardwareNumCores(env, hardwareClass, AppPlatform_android.gMethodGetNumCores)
  let memory = self.getAvailableMemory()
  self.hardwareInformation.unk18 = int32(memory and 0xffffffff'i64)
  self.hardwareInformation.unk1c = int32(memory shr 32)
  self.hardwareInformation.unk24 = self.getScreenWidth()
  self.hardwareInformation.unk28 = self.getScreenHeight()
  if AppPlatform_android.mMethodHasWriteExternalStoragePermission != nil:
    if javaHasWriteExternalStoragePermission(env, activity, AppPlatform_android.mMethodHasWriteExternalStoragePermission):
      self.createMediaExclusion()
  0

proc getAppDataOptionsLocation(self: AppPlatform_android): string {.impl: "appplatformandroid_getAppDataOptionsLocation".} =
  AppPlatform_android.ANDROID_APPDATA_PATH & androidPackageName(self.getBuildPlatform() == 5, self) & AppPlatform.HOME_PATH & AppPlatform.SETTINGS_PATH

proc createMediaExclusion(self: AppPlatform_android) {.impl: "appplatformandroid_createMediaExclusion".} =
  let folder = self.getUserdataPath()
  discard McFile.createFolder(folder)
  let file = stdioFopen(folder & ".nomedia", "w")
  if file != nil:
    discard stdioFclose(file)

proc initWithActivity(self: AppPlatform_android, activity: pointer) {.impl: "appplatformandroid_initWithActivity".} =
  self.nativeActivity = activity

proc update(self: AppPlatform_android) {.impl: "appplatformandroid_update".} =
  if self.initialized:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    let env = attacher.getEnv()
    if AppPlatform_android.mMethodTick != nil:
      javaTick(env, self.activityObject, AppPlatform_android.mMethodTick)
    if AppPlatform_android.mMethodGetCursorPosition != nil:
      let caret = javaGetCursorPosition(env, self.activityObject, AppPlatform_android.mMethodGetCursorPosition)
      if self.unkb8 != caret:
        Keyboard.inputCaretLocation.add caret
        self.unkb8 = caret

proc sendCursorPosition(self: AppPlatform_android, position: int32) {.impl: "appplatformandroid_sendCursorPosition".} =
  Keyboard.inputCaretLocation.add position
  self.unkb8 = position

proc showDialog(self: AppPlatform_android, dialogId: int32) {.impl: "appplatformandroid_showDialog".} =
  if self.initialized and AppPlatform_android.mShowDialog != nil:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    javaShowDialog(attacher.getEnv(), self.activityObject, AppPlatform_android.mShowDialog, dialogId)

proc createUserInput(self: AppPlatform_android) {.impl: "appplatformandroid_createUserInput".} =
  if self.initialized and AppPlatform_android.mMethodUserInputInitiate != nil:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    javaUserInputInitiate(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodUserInputInitiate, 1)

proc getUserInputStatus(self: AppPlatform_android): int32 {.impl: "appplatformandroid_getUserInputStatus".} =
  result = -2
  if self.initialized and AppPlatform_android.mMethodUserInputStatus != nil:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    result = javaUserInputStatus(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodUserInputStatus)

proc getPixelsPerMillimeter(self: AppPlatform_android): float32 {.impl: "appplatformandroid_getPixelsPerMillimeter".} =
  result = 10'f32
  if self.initialized and AppPlatform_android.mMethodGetPixelsPerMillimeter != nil:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    result = javaGetPixelsPerMillimeter(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodGetPixelsPerMillimeter)

proc getUserInput(self: AppPlatform_android): seq[string] {.impl: "appplatformandroid_getUserInput".} =
  if not self.initialized or AppPlatform_android.mMethodUserInputString == nil:
    return @[]
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  for item in javaUserInputString(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodUserInputString):
    var text = item
    text.setLen(min(text.len, 0x3ff))
    result.add text

proc convertOpenGlToAndroidPixels(self: AppPlatform_android, width: int32, height: int32, pixels: ptr uint32) {.impl: "appplatformandroid_convertOpenGlToAndroidPixels".} =
  let data = cast[ptr UncheckedArray[uint32]](pixels)
  if 1 < height and 0 < width:
    for y in 0 ..< int(height div 2):
      let top = y * int(width)
      let bottom = (int(height) - 1 - y) * int(width)
      for x in 0 ..< int(width):
        let low = data[bottom + x]
        let high = data[top + x]
        data[top + x] = swapRedBlue(low)
        data[bottom + x] = swapRedBlue(high)
  if (height and 1) != 0 and 0 < width:

    let start = int(height * width) div 2
    for i in start ..< start + int(width):
      data[i] = swapRedBlue(data[i])

proc uploadPlatformDependentData(self: AppPlatform_android, size: int32, data: pointer) {.impl: "appplatformandroid_uploadPlatformDependentData".} =
  discard

proc launchUri(self: AppPlatform_android, uri: string) {.impl: "appplatformandroid_launchUri".} =
  if self.initialized and AppPlatform_android.mMethodLaunchUri != nil:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    javaLaunchUri(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodLaunchUri, uri)

proc getDataUrl(self: AppPlatform_android): string {.impl: "appplatformandroid_getDataUrl".} =
  "file:///android_asset/"

proc getUserDataUrl(self: AppPlatform_android): string {.impl: "appplatformandroid_getUserDataUrl".} =
  self.userdataPath

proc getPackagePath(self: AppPlatform_android): string {.impl: "appplatformandroid_getPackagePath".} =
  ""

proc loadImageViaJNI(self: AppPlatform_android, image: var MceImageBuffer, path: string) {.impl: "appplatformandroid_loadImageViaJNI".} =
  if not self.initialized or AppPlatform_android.mGetImageData == nil:
    return
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  var data = javaGetImageData(attacher.getEnv(), self.activityObject, AppPlatform_android.mGetImageData, path)
  let count = data.len
  if count == 0:
    return
  let pixels = cast[ptr UncheckedArray[uint32]](addr data[0])
  let width = pixels[0]
  let height = pixels[1]
  var description: MceImageDescription
  construct(description, width, height, MceTextureFormat(0x1c), 1, false)
  image.allocateStorage(description)
  copyMem(image.get(0), addr pixels[2], int(image.getImageDescription().getStorageSize()))
  let target = cast[ptr UncheckedArray[uint32]](image.get(0))
  for i in 0 ..< count - 2:
    target[i] = swapRedBlue(target[i])

proc getDefaultStoragePath(self: AppPlatform_android): string {.impl: "appplatformandroid_getDefaultStoragePath".} =
  AppPlatform_android.ANDROID_APPDATA_PATH & androidPackageName(self.getBuildPlatform() == 5, self)

proc getPackageName(self: AppPlatform_android): string {.impl: "appplatformandroid_getPackageName".} =
  androidPackageName(self.getBuildPlatform() == 5, self)

proc loadPNG(self: AppPlatform_android, image: var MceImageBuffer, path: string) {.impl: "appplatformandroid_loadPNG".} =
  self.loadImageViaJNI(image, path)

proc loadTGA(self: AppPlatform_android, image: var MceImageBuffer, path: string) {.impl: "appplatformandroid_loadTGA".} =
  if self.initialized and AppPlatform_android.mReadAssetFile != nil:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    var found = false
    var bytes = javaGetFileDataBytes(attacher.getEnv(), self.activityObject, AppPlatform_android.mReadAssetFile, path, found)
    if found:
      discard ImageUtils.loadImageFromMemory(image, (if bytes.len > 0: cast[ptr int8](addr bytes[0]) else: nil), int32(bytes.len))

proc loadJPEG(self: AppPlatform_android, image: var MceImageBuffer, path: string) {.impl: "appplatformandroid_loadJPEG".} =
  self.loadImageViaJNI(image, path)

proc readAssetFile(self: AppPlatform_android, path: string): string {.impl: "appplatformandroid_readAssetFile".} =
  result = ""
  if not self.initialized or AppPlatform_android.mReadAssetFile == nil:
    return
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  var found = false
  let bytes = javaGetFileDataBytes(attacher.getEnv(), self.activityObject, AppPlatform_android.mReadAssetFile, path, found)
  if found:
    result = newString(bytes.len)
    if bytes.len > 0:
      copyMem(addr result[0], unsafeAddr bytes[0], bytes.len)

proc getFormattedDateString(self: AppPlatform_android, time: int32): string {.impl: "appplatformandroid_getFormattedDateString".} =
  result = ""
  if not self.initialized or AppPlatform_android.mMethodGetFormattedDateString == nil:
    return
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  result = javaGetFormattedDateString(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodGetFormattedDateString, time)

proc getFileTimestamp(self: AppPlatform_android, time: int32): string {.impl: "appplatformandroid_getFileTimestamp".} =
  result = ""
  if not self.initialized or AppPlatform_android.mReadAssetFile == nil:
    return
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  result = javaGetFileTimestamp(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodGetFileTimestamp, time)

proc getPlatformStringVar(self: AppPlatform_android, id: int32): string {.impl: "appplatformandroid_getPlatformStringVar".} =
  result = ""
  if not self.initialized or AppPlatform_android.mMethodGetPlatformStringVar == nil:
    return
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  result = javaGetPlatformStringVar(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodGetPlatformStringVar, id)

proc getApplicationId(self: AppPlatform_android): string {.impl: "appplatformandroid_getApplicationId".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  let env = attacher.getEnv()
  let context = jniFindClass(env, "android/content/Context")
  if context == nil:
    return "Android.invalidNoContext"
  let packageName = jniGetMethodId(env, context, "getPackageName", "()Ljava/lang/String;")
  if packageName == nil:
    return "Android.invalidNoMethod"
  var text: JStringToString
  construct(text, env, jniCallObjectMethod(env, self.activityObject, packageName))
  text.value

proc checkLicense(self: AppPlatform_android): int32 {.impl: "appplatformandroid_checkLicense".} =
  0

proc hasBuyButtonWhenInvalidLicense(self: AppPlatform_android): bool {.impl: "appplatformandroid_hasBuyButtonWhenInvalidLicense".} =
  false

proc buyGame(self: AppPlatform_android) {.impl: "appplatformandroid_buyGame".} =
  discard

proc finish(self: AppPlatform_android) {.impl: "appplatformandroid_finish".} =
  if self.initialized and AppPlatform_android.mMethodFinish != nil:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    let env = attacher.getEnv()
    javaFinish(env, self.activityObject, AppPlatform_android.mMethodFinish)
    jniDeleteGlobalRef(env, AppPlatform_android.activityClass)
    jniDeleteGlobalRef(env, AppPlatform_android.gHardwareInformationClass)
    jniDeleteGlobalRef(env, AppPlatform_android.gBuildClass)
    jniDeleteGlobalRef(env, AppPlatform_android.classWindow)
    jniDeleteGlobalRef(env, AppPlatform_android.classContext)
    jniDeleteGlobalRef(env, AppPlatform_android.classView)
    jniDeleteGlobalRef(env, AppPlatform_android.classInputManager)
    discard jniDetachCurrentThread(self.javaVM)

proc getBuildPlatform(self: AppPlatform_android): int32 {.impl: "appplatformandroid_getBuildPlatform".} =
  1

proc vibrate(self: AppPlatform_android, milliseconds: int32) {.impl: "appplatformandroid_vibrate".} =
  if self.initialized and AppPlatform_android.mMethodVibrate != nil:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    javaVibrate(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodVibrate, milliseconds)

proc supportsClipboard(self: AppPlatform_android): bool {.impl: "appplatformandroid_supportsClipboard".} =
  true

proc setClipboard(self: AppPlatform_android, text: string) {.impl: "appplatformandroid_setClipboard".} =
  if self.initialized and AppPlatform_android.mMethodSetClipboard != nil:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    javaSetClipboard(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodSetClipboard, text)

proc isNetworkEnabled(self: AppPlatform_android, onlyWifiAllowed: bool): bool {.impl: "appplatformandroid_isNetworkEnabled".} =
  if self.initialized and AppPlatform_android.mMethodIsNetworkEnabled != nil:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    result = javaIsNetworkEnabled(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodIsNetworkEnabled, onlyWifiAllowed)

proc updateLocalization(self: AppPlatform_android, locale: string) {.impl: "appplatformandroid_updateLocalization".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  let env = attacher.getEnv()
  if AppPlatform_android.mMethodUpdateLocalization != nil and self.initialized:
    let language = Localization.getLanguageCode(locale)
    let region = Localization.getRegionCode(locale)
    javaUpdateLocalization(env, self.activityObject, AppPlatform_android.mMethodUpdateLocalization, language, region)

proc showKeyboard(self: AppPlatform_android, text: string, maxLength: int32, limitInput: bool, numbersOnly: bool, multiline: bool, pos: Vec2) {.impl: "appplatformandroid_showKeyboard".} =
  AppPlatform_showKeyboard(self, text, maxLength, limitInput, numbersOnly, multiline, pos)
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  let env = attacher.getEnv()
  if AppPlatform_android.mMethodShowKeyboard != nil and self.initialized:
    javaShowKeyboard(env, self.activityObject, AppPlatform_android.mMethodShowKeyboard, text, maxLength, limitInput, numbersOnly)
    let caret = int32(Util.utf8len(text, false))
    Keyboard.inputCaretLocation.add caret
    self.unkb8 = caret

proc hideKeyboard(self: AppPlatform_android) {.impl: "appplatformandroid_hideKeyboard".} =
  AppPlatform_hideKeyboard(self)
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  let env = attacher.getEnv()
  if AppPlatform_android.mMethodHideKeyboard != nil and self.initialized:
    javaHideKeyboard(env, self.activityObject, AppPlatform_android.mMethodHideKeyboard)

proc isFullScreenKeyboard(self: AppPlatform_android): bool {.impl: "appplatformandroid_isFullScreenKeyboard".} =
  false

proc updateTextBoxText(self: AppPlatform_android, text: string) {.impl: "appplatformandroid_updateTextBoxText".} =
  if self.initialized:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    let env = attacher.getEnv()
    if AppPlatform_android.mMethodUpdateTextboxText != nil:
      javaUpdateTextboxText(env, self.activityObject, AppPlatform_android.mMethodUpdateTextboxText, text)
    if AppPlatform_android.mMethodGetCursorPosition != nil:
      let caret = javaGetCursorPosition(env, self.activityObject, AppPlatform_android.mMethodGetCursorPosition)
      Keyboard.inputCaretLocation.add caret
      self.unkb8 = caret

proc getKeyFromKeyCode(self: AppPlatform_android, keyCode: int32, metaState: int32, deviceId: int32): int32 {.impl: "appplatformandroid_getKeyFromKeyCode".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  javaGetKeyFromKeyCode(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodGetKeyFromKeyCode, keyCode, metaState, deviceId)

proc getBroadcastAddresses(self: AppPlatform_android): seq[string] {.impl: "appplatformandroid_getBroadcastAddresses".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  for item in javaGetBroadcastAddresses(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodBroadcastAddresses):
    var text = item
    text.setLen(min(text.len, 0x3ff))
    result.add text

proc getIPAddresses(self: AppPlatform_android): seq[string] {.impl: "appplatformandroid_getIPAddresses".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  for item in javaGetIpAddresses(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodGetIPAddresses):
    var text = item
    text.setLen(min(text.len, 0x3ff))
    result.add text

proc getModelName(self: AppPlatform_android): string {.impl: "appplatformandroid_getModelName".} =
  self.unkc4

proc getUsedMemory(self: AppPlatform_android): int64 {.impl: "appplatformandroid_getUsedMemory".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  javaGetUsedMemory(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodGetUsedMemory)

proc getTotalMemory(self: AppPlatform_android): int64 {.impl: "appplatformandroid_getTotalMemory".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  javaGetTotalMemory(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodGetTotalMemory)

proc getAvailableMemory(self: AppPlatform_android): int64 {.impl: "appplatformandroid_getAvailableMemory".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  javaGetAvailableMemory(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodGetAvailableMemory)

proc swapBuffers(self: AppPlatform_android) {.impl: "appplatformandroid_swapBuffers".} =
  if self.engine != nil and self.appLifecycleContext.canRender():
    var discardAll = [0x1801'u32, 0x1802'u32]
    Mce.glInvalidateFramebufferMCE(0x8d40, 2, addr discardAll[0])
    var timer: SwapScopeTimer
    timer.scope = 0x17
    timer.parent = cast[ptr SwapScopeTimer](MinecraftGame.profilerScopeTop)
    MinecraftGame.profilerScopeTop = addr timer
    let begin = getTimeS()
    timer.time = -begin
    timer.frameTime = -begin
    if timer.parent != nil:
      timer.parent.time = begin + timer.parent.time
    discard eglSwapInterval(self.engine.display, if MceRendererSettings.instance.unk30: 1 else: 0)
    discard eglSwapBuffers(self.engine.display, self.engine.surface)
    var discardColor = [0x1800'u32]
    Mce.glInvalidateFramebufferMCE(0x8d40, 1, addr discardColor[0])
    let finish = getTimeS()
    timer.time = finish + timer.time
    timer.frameTime = finish + timer.frameTime
    if timer.parent != nil:
      timer.parent.time = timer.parent.time - finish
    MinecraftGame.profilerScopeTop = cast[pointer](timer.parent)
    ProfilerLite.gProfilerLiteInstance.endScope(ProfilerLiteScope(timer.scope), timer.time, timer.frameTime)

proc createDeviceID(self: AppPlatform_android): string {.impl: "appplatformandroid_createDeviceID".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  result = self.CallStringMethod(attacher.getEnv(), AppPlatform_android.gMethodCreateDeviceID)

proc createUUID(self: AppPlatform_android): string {.impl: "appplatformandroid_createUUID".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  result = self.CallStringMethod(attacher.getEnv(), AppPlatform_android.gMethodCreateUUID)

proc isFirstSnoopLaunch(self: AppPlatform_android): bool {.impl: "appplatformandroid_isFirstSnoopLaunch".} =
  self.firstSnoopLaunch

proc hasHardwareInformationChanged(self: AppPlatform_android): bool {.impl: "appplatformandroid_hasHardwareInformationChanged".} =
  self.hardwareInformationChanged

proc getGraphicsTearingSupport(self: AppPlatform_android): bool {.impl: "appplatformandroid_getGraphicsTearingSupport".} =
  false

proc getPlatformType(self: AppPlatform_android): int32 {.impl: "appplatformandroid_getPlatformType".} =
  if self.fireTV: 2 else: 1

proc isTablet(self: AppPlatform_android): bool {.impl: "appplatformandroid_isTablet".} =
  self.tablet

proc pickImage(self: AppPlatform_android, callback: ImagePickingCallback) {.impl: "appplatformandroid_pickImage".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  javaPickImage(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodPickImage, callback)

proc createHolographicPlatform(self: AppPlatform_android, a0: bool): HolographicPlatform {.impl: "appplatformandroid_createHolographicPlatform".} =
  newHolographicPlatform()

proc createAndroidLaunchIntent(self: AppPlatform_android): pointer {.impl: "appplatformandroid_createAndroidLaunchIntent".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  let env = attacher.getEnv()
  result = javaCreateAndroidLaunchIntent(env, self.activityObject, AppPlatform_android.mMethodGetLaunchIntent)
  if AppPlatform_android.launchIntent != nil:
    jniDeleteGlobalRef(env, AppPlatform_android.launchIntent)
    AppPlatform_android.launchIntent = nil
  result = jniNewGlobalRef(env, result)
  AppPlatform_android.launchIntent = result

proc openStoragePermissionRequest(self: AppPlatform_android, reason: PermissionRequestReason, callback: proc () {.closure, raises: [].}) {.impl: "appplatformandroid_openStoragePermissionRequest".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  let env = attacher.getEnv()
  self.storagePermissionCallback = callback
  if AppPlatform_android.mMethodHasWriteExternalStoragePermission != nil:
    let granted = javaHasWriteExternalStoragePermission(env, self.activityObject, AppPlatform_android.mMethodHasWriteExternalStoragePermission)
    if granted:
      self.runStoragePermissionResultCallback()
      return
  if AppPlatform_android.mMethodRequestStoragePermission != nil:
    javaRequestStoragePermission(env, self.activityObject, AppPlatform_android.mMethodRequestStoragePermission, int32(reason))

proc setStorageDirectory(self: AppPlatform_android, directory: FileStorageDirectory, force: bool) {.impl: "appplatformandroid_setStorageDirectory".} =
  if int32(self.storageDirectory) == int32(directory):
    return
  var target = directory
  if int32(target) == 3 and force:
    self.storageDirectoryChangeDenied(self.storageDirectory)
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  let env = attacher.getEnv()
  if self.getBuildPlatform() == 5:
    target = FileStorageDirectory(1)
  var useInternal = false
  if int32(target) == 1:
    let canWrite = javaHasWriteExternalStoragePermission(env, self.activityObject, AppPlatform_android.mMethodHasWriteExternalStoragePermission)
    if canWrite:
      self.currentStoragePath = self.CallStringMethod(env, AppPlatform_android.mMethodGetExternalStoragePath)
      self.userdataPath = self.currentStoragePath & AppPlatform.HOME_PATH
      self.storageDirectory = FileStorageDirectory(1)
      if self.storageDirectoryChanged != nil:
        self.storageDirectoryChanged(self.currentStoragePath & "/")
      return
    if not force:
      javaRequestStoragePermission(env, self.activityObject, AppPlatform_android.mMethodRequestStoragePermission, 2)
    useInternal = true
  elif int32(target) == 2:
    useInternal = true
  if useInternal:
    let package =
      if self.getBuildPlatform() == 5: "com.mojang.minecraftvr"
      elif self.isFireTV(): "com.mojang.minecraftfiretv"
      else: "com.mojang.minecraftpe"
    self.currentStoragePath = AppPlatform_android.ANDROID_APPDATA_PATH & package
    self.userdataPath = self.currentStoragePath & AppPlatform.HOME_PATH
    self.storageDirectory = FileStorageDirectory(2)
    if self.storageDirectoryChanged != nil:
      self.storageDirectoryChanged(self.currentStoragePath & "/")

proc getStorageDirectory(self: AppPlatform_android): FileStorageDirectory {.impl: "appplatformandroid_getStorageDirectory".} =
  self.storageDirectory

proc setInitialStorageDirectory(self: AppPlatform_android, directory: FileStorageDirectory): FileStorageDirectory {.impl: "appplatformandroid_setInitialStorageDirectory".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  let env = attacher.getEnv()
  var chosen = 2'i32
  if int32(directory) == 1:
    let canWrite = javaHasWriteExternalStoragePermission(env, self.activityObject, AppPlatform_android.mMethodHasWriteExternalStoragePermission)
    if canWrite:
      chosen = 1
  self.setStorageDirectory(FileStorageDirectory(chosen), false)
  FileStorageDirectory(chosen)

proc setStorageDirectoryChangeDenied(self: AppPlatform_android, callback: proc (a0: FileStorageDirectory) {.closure, raises: [].}) {.impl: "appplatformandroid_setStorageDirectoryChangeDenied".} =
  self.storageDirectoryChangeDenied = callback

proc setStorageDirectoryChanged(self: AppPlatform_android, callback: proc (a0: string) {.closure, raises: [].}) {.impl: "appplatformandroid_setStorageDirectoryChanged".} =
  self.storageDirectoryChanged = callback

proc runStoragePermissionResultCallback(self: AppPlatform_android) {.impl: "appplatformandroid_runStoragePermissionResultCallback".} =
  let callback = self.storagePermissionCallback
  self.queueForMainThread(proc () {.closure, raises: [].} =
    if callback != nil:
      callback())
  self.storagePermissionCallback = nil

proc hasExternalStoragePermission(self: AppPlatform_android): bool {.impl: "appplatformandroid_hasExternalStoragePermission".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  let env = attacher.getEnv()
  result = false
  if AppPlatform_android.mMethodHasWriteExternalStoragePermission != nil:
    result = javaHasWriteExternalStoragePermission(env, self.activityObject, AppPlatform_android.mMethodHasWriteExternalStoragePermission)

proc getKeyboardHeight(self: AppPlatform_android): float32 {.impl: "appplatformandroid_getKeyboardHeight".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  javaGetKeyboardHeight(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodKeyboardHeight)

proc queueForMainThread(self: AppPlatform_android, task: proc () {.closure, raises: [].}) {.impl: "appplatformandroid_queueForMainThread".} =
  push[proc () {.closure, raises: [].}](AppPlatform_android.gMainQueue, task)

proc trackPurchaseEvent(self: AppPlatform_android, contentId: string, contentType: string, revenue: string, clientId: string, userId: string) {.impl: "appplatformandroid_trackPurchaseEvent".} =
  discard

proc getDefaultInputMode(self: AppPlatform_android): InputMode {.impl: "appplatformandroid_getDefaultInputMode".} =
  AppPlatform_getDefaultInputMode(self)

proc calculateAvailableDiskFreeSpace(self: AppPlatform_android, path: string): int64 {.impl: "appplatformandroid_calculateAvailableDiskFreeSpace".} =
  result = 0
  if self.initialized and AppPlatform_android.mMethodCalculateAvailableDiskFreeSpace != nil:
    var attacher: JVMAttacher
    construct(attacher, self.javaVM)
    defer: destruct(attacher)
    result = javaCalculateAvailableDiskFreeSpace(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodCalculateAvailableDiskFreeSpace, path)

proc speakTextToSpeech(self: AppPlatform_android, text: string) {.impl: "appplatformandroid_speakTextToSpeech".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  javaStartTextToSpeech(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodStartTextToSpeech, text)

proc stopTextToSpeech(self: AppPlatform_android) {.impl: "appplatformandroid_stopTextToSpeech".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  javaStopTextToSpeech(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodStopTextToSpeech)

proc isTextToSpeechSpeaking(self: AppPlatform_android): bool {.impl: "appplatformandroid_isTextToSpeechSpeaking".} =
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  javaIsTextToSpeechInProgress(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodIsTextToSpeechInProgress)

proc setTextToSpeechEnabled(self: AppPlatform_android, enabled: bool) {.impl: "appplatformandroid_setTextToSpeechEnabled".} =
  AppPlatform_setTextToSpeechEnabled(self, enabled)
  var attacher: JVMAttacher
  construct(attacher, self.javaVM)
  defer: destruct(attacher)
  javaSetTextToSpeechEnabled(attacher.getEnv(), self.activityObject, AppPlatform_android.mMethodSetTextToSpeechEnabled, enabled)

proc getPlatformUIScalingRules(self: AppPlatform_android): UIScalingRules {.impl: "appplatformandroid_getPlatformUIScalingRules".} =
  UIScalingRules.PocketAndroid

proc getEdition(self: AppPlatform_android): string {.impl: "appplatformandroid_getEdition".} =
  if AppPlatform.singleton().isFireTV(): "fire_tv" else: "pocket"

proc destruct(self: AppPlatform_android) {.impl: "appplatformandroid_destruct".} =
  AppPlatform_destruct(self)

proc getSystemRegion(self: AppPlatform_android): string {.impl: "appplatformandroid_getSystemRegion".} =
  self.systemRegion

proc hasHardwareBackButton(self: AppPlatform_android): bool {.impl: "appplatformandroid_hasHardwareBackButton".} =
  true

proc getCurrentStoragePath(self: AppPlatform_android): string {.impl: "appplatformandroid_getCurrentStoragePath".} =
  self.currentStoragePath

proc getExternalStoragePath(self: AppPlatform_android): string {.impl: "appplatformandroid_getExternalStoragePath".} =
  self.externalStoragePath

proc getInternalStoragePath(self: AppPlatform_android): string {.impl: "appplatformandroid_getInternalStoragePath".} =
  self.internalStoragePath

proc getUserdataPath(self: AppPlatform_android): string {.impl: "appplatformandroid_getUserdataPath".} =
  self.userdataPath

proc getSettingsPath(self: AppPlatform_android): string {.impl: "appplatformandroid_getSettingsPath".} =
  self.getAppDataOptionsLocation()

proc getUserdataPathForLevels(self: AppPlatform_android): string {.impl: "appplatformandroid_getUserdataPathForLevels".} =
  self.userdataPath

proc getScreenWidth(self: AppPlatform_android): int32 {.impl: "appplatformandroid_getScreenWidth".} =
  self.screenWidth

proc getScreenHeight(self: AppPlatform_android): int32 {.impl: "appplatformandroid_getScreenHeight".} =
  self.screenHeight

proc supportsVibration(self: AppPlatform_android): bool {.impl: "appplatformandroid_supportsVibration".} =
  true

proc realmsBeta(self: AppPlatform_android): bool {.impl: "appplatformandroid_realmsBeta".} =
  true

proc isFireTV(self: AppPlatform_android): bool {.impl: "appplatformandroid_isFireTV".} =
  self.fireTV

proc getPlatformTempPath(self: AppPlatform_android): string {.impl: "appplatformandroid_getPlatformTempPath".} =
  self.platformTempPath
