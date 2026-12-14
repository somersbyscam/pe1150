import api

proc createForResourceLocation(T: typedesc[PackAccessStrategy], location: ResourceLocation, report: PackReport): PackAccessStrategy {.impl: "packaccessstrategy_createForResourceLocation".} =
  let fullPath = location.getFullPath()
  let files = AppPlatform.singleton().getFileInterface(location.fileSystem)
  var hasManifest = true
  if not McFile.exists(fullPath & "/" & PackManifestFactory.MANIFEST_PATH):
    hasManifest = McFile.exists(fullPath & "/" & PackManifestFactory.MANIFEST_PATH_OLD)
  let fileType = files.getFileType(fullPath, location.fileSystem)
  var strategy: PackAccessStrategy
  if fileType == 1:
    strategy = newZipPackAccessStrategy(location, false, "")
  elif not hasManifest:
    if fileType == 3:
      report.errors.add newPackLoadError(PackParseErrorType(2), @[])
      return nil
    elif fileType == 2:
      strategy = newZipPackAccessStrategy(location, true, "")
    else:
      report.errors.add newPackDiscoveryError(PackParseErrorType(1), @[])
      return nil
  elif location.unk8.len == 0:
    strategy = newDirectoryPackAccessStrategy(location, true)
  else:
    strategy = newDirectoryPackWithEncryptionAccessStrategy(location)
  if strategy.isIncomplete():
    report.errors.add newPackDiscoveryError(PackParseErrorType(3), @[])
    return nil
  strategy
