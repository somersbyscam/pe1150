import api

proc createResourceLockOrResetGlobalResources(T: typedesc[GlobalResourcesCrashRecovery], callback: proc () {.closure, raises: [].}) {.impl: "globalresourcescrashrecovery_createResourceLockOrResetGlobalResources".} =
  let initLock = GlobalResourcesCrashRecovery.getResourceInitLockPath()
  if not McFile.exists(initLock):
    if not McFile.exists(GlobalResourcesCrashRecovery.getMenuLoadLockPath()):
      discard McFile.createFile(GlobalResourcesCrashRecovery.getResourceInitLockPath())
      return
  callback()
  discard McFile.deleteFile(GlobalResourcesCrashRecovery.getGlobalResourcesFilePath())

proc getResourceInitLockPath(T: typedesc[GlobalResourcesCrashRecovery]): string {.impl: "globalresourcescrashrecovery_getResourceInitLockPath".} =
  if GlobalResourcesCrashRecovery.mResourceInitLockPath.len == 0:
    GlobalResourcesCrashRecovery.mResourceInitLockPath = AppPlatform.singleton().getSettingsPath() & "resource_init_lock"
  GlobalResourcesCrashRecovery.mResourceInitLockPath

proc getMenuLoadLockPath(T: typedesc[GlobalResourcesCrashRecovery]): string {.impl: "globalresourcescrashrecovery_getMenuLoadLockPath".} =
  if GlobalResourcesCrashRecovery.mMenuLoadLockPath.len == 0:
    GlobalResourcesCrashRecovery.mMenuLoadLockPath = AppPlatform.singleton().getSettingsPath() & "menu_load_lock"
  GlobalResourcesCrashRecovery.mMenuLoadLockPath

proc resetGlobalResources(T: typedesc[GlobalResourcesCrashRecovery]) {.impl: "globalresourcescrashrecovery_resetGlobalResources".} =
  discard McFile.deleteFile(GlobalResourcesCrashRecovery.getGlobalResourcesFilePath())

proc createResourceLoadLock(T: typedesc[GlobalResourcesCrashRecovery]) {.impl: "globalresourcescrashrecovery_createResourceLoadLock".} =
  discard McFile.createFile(GlobalResourcesCrashRecovery.getResourceInitLockPath())

proc deleteResourceLoadLock(T: typedesc[GlobalResourcesCrashRecovery]) {.impl: "globalresourcescrashrecovery_deleteResourceLoadLock".} =
  discard McFile.deleteFile(GlobalResourcesCrashRecovery.getResourceInitLockPath())

proc createMenuLoadLock(T: typedesc[GlobalResourcesCrashRecovery]) {.impl: "globalresourcescrashrecovery_createMenuLoadLock".} =
  discard McFile.createFile(GlobalResourcesCrashRecovery.getMenuLoadLockPath())

proc deleteMenuLoadLock(T: typedesc[GlobalResourcesCrashRecovery]) {.impl: "globalresourcescrashrecovery_deleteMenuLoadLock".} =
  discard McFile.deleteFile(GlobalResourcesCrashRecovery.getMenuLoadLockPath())

proc getGlobalResourcesFilePath(T: typedesc[GlobalResourcesCrashRecovery]): string {.impl: "globalresourcescrashrecovery_getGlobalResourcesFilePath".} =
  if GlobalResourcesCrashRecovery.mGlobalResourcesFilePath.len == 0:
    GlobalResourcesCrashRecovery.mGlobalResourcesFilePath = AppPlatform.singleton().getSettingsPath() & MinecraftGame.RESOURCE_PACKS_SAVE_FILENAME
  GlobalResourcesCrashRecovery.mGlobalResourcesFilePath
