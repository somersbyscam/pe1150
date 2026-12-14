import api

proc construct(self: AppPlatform_android23) {.impl: "appplatformandroid23_construct".} =
  construct(AppPlatform_android(self))
  self.packageFileInterface = self.createPackageFileInterface()

proc createPackageFileInterface(self: AppPlatform_android23): FileInterface {.impl: "appplatformandroid23_createPackageFileInterface".} =
  AndroidPackageFileInterface(platform: self)

proc destruct(self: AppPlatform_android23) {.impl: "appplatformandroid23_destruct".} =
  AppPlatform_android_destruct(self)

proc readAssetFile(self: AppPlatform_android23, path: string): string {.impl: "appplatformandroid23_readAssetFile".} =
  if not self.initialized:
    return ""
  if AppPlatform_android23.assetManager != nil:
    let asset = assetOpen(AppPlatform_android23.assetManager, path, 3)
    if asset != nil:
      let length = assetGetLength(asset)
      result = ""
      if length >= 1:
        let buffer = assetGetBuffer(asset)
        if buffer != nil:
          result = newString(length)
          copyMem(addr result[0], buffer, length)
      assetClose(asset)
      if result.len != 0:
        return
  result = AppPlatform_android_readAssetFile(self, path)

proc initWithActivity(self: AppPlatform_android23, activity: pointer) {.impl: "appplatformandroid23_initWithActivity".} =
  AppPlatform_android_initWithActivity(self, activity)
  AppPlatform_android23.assetManager = assetManagerOfActivity(activity)

proc getAssetManager(T: typedesc[AppPlatform_android23]): pointer {.impl: "appplatformandroid23_getAssetManager".} =
  AppPlatform_android23.assetManager

proc getFileInterface(self: AppPlatform_android23, fileSystem: ResourceFileSystem): FileInterface {.impl: "appplatformandroid23_getFileInterface".} =
  if int32(fileSystem) == 1: self.packageFileInterface else: self.fileInterface
