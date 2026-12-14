import api
import game/components/componentstypes
import core/util/jsontext

{.push raises: [].}

type
  ManifestString* = object
    value*: JsonValue
    status*: int32

const
  hiddenPackId = "6989C411-4355-4756-9163-51C1DF5EF677"
  modulePackTypes = [1'i8, 2, 2, 2, 0, 3]

proc addError(report: PackReport, code: int32, params: seq[string]) =
  report.errors.add newPackDiscoveryError(PackParseErrorType(code), params)

proc addWarning(report: PackReport, code: int32, params: seq[string]) =
  report.warnings.add newPackDiscoveryError(PackParseErrorType(code), params)

proc pop(path: var seq[string]) =
  path.setLen(path.len - 1)

proc packTypeFromString*(name: string): PackType =
  for entry in PackManifestFactory.packTypeNames:
    if entry[0] == name:
      return PackType(entry[1])
  PackType(0)

proc manifestReadString*(json: JsonValue, key: string): ManifestString =
  let v = json[key]
  if v.isNull:
    result.value = toJson("")
    result.status = 1
  elif v.kind != jvString:
    result.value = toJson("")
    result.status = 2
  else:
    let s = v.asString("")
    if s.len != 0:
      result.value = toJson(s)
      result.status = 0
    else:
      result.value = toJson("")
      result.status = 3

proc manifestCheckedString*(json: JsonValue, key: string, path: var seq[string], report: PackReport, optional: bool): ManifestString =
  path.add key
  result = manifestReadString(json, key)
  case result.status
  of 1:
    if not optional:
      report.addError(6, @[McFile.stringizePath(path)])
  of 2:
    report.addError(8, @[McFile.stringizePath(path)])
  of 3:
    if not optional:
      report.addError(9, @[McFile.stringizePath(path)])
  else:
    discard
  path.pop()

proc manifestString*(json: JsonValue, key: string, path: var seq[string], report: PackReport, optional: bool): string =
  let r = manifestCheckedString(json, key, path, report, optional)
  if r.value.isString:
    r.value.asString("")
  else:
    Util.EMPTY_STRING

proc manifestUuid*(json: JsonValue, key: string, salt: string, path: var seq[string], report: PackReport, upgrade: bool): MceUUID =
  let r = manifestCheckedString(json, key, path, report, false)
  result = MceUUID()
  if r.value.isString:
    let text = r.value.asString("")
    result = MceUUID.fromString(text)
    if r.status == 0 and result.hi == MceUUID.EMPTY.hi and result.lo == MceUUID.EMPTY.lo:
      path.add key
      result = MceUUID.seedFromString(salt & text)
      if not upgrade:
        report.addError(0xc, @[McFile.stringizePath(path)])
      else:
        report.addWarning(0xd, @[McFile.stringizePath(path), result.asString()])
      path.pop()

proc manifestVersion*(json: JsonValue, key: string, path: var seq[string], report: PackReport, upgrade: bool, allowString: bool): SemVersion =
  construct(result)
  path.add key
  let v = json[key]
  let missing = v.isNull
  var wrongType = false
  var malformed = false
  if allowString and v.isString:
    let parsed = int32(SemVersion.fromString(v.asString(""), result))
    if parsed != 0:
      malformed = true
      if not upgrade:
        construct(result)
      elif parsed == 2:
        construct(result, 1'u16, 0'u16, 0'u16, "", "", false)
  else:
    wrongType = true
    if v.kind == jvArray and v.size == 3 and v[0].isConvertibleTo(jvUInt) and
        v[1].isConvertibleTo(jvUInt) and v[2].isConvertibleTo(jvUInt):
      let major = uint16(v[0].asUInt(0) and 0xffff)
      let minor = uint16(v[1].asUInt(0) and 0xffff)
      let patch = uint16(v[2].asUInt(0) and 0xffff)
      construct(result, major, minor, patch, "", "", false)
      wrongType = false
  if not missing:
    if wrongType:
      if not upgrade:
        report.addError(8, @[McFile.stringizePath(path)])
      else:
        report.addWarning(8, @[McFile.stringizePath(path)])
    elif malformed:
      if upgrade:
        report.addWarning(0xf, @[McFile.stringizePath(path), result.asString()])
      else:
        report.addError(0xe, @[McFile.stringizePath(path)])
  elif not upgrade:
    report.addError(6, @[McFile.stringizePath(path)])
  else:
    report.addWarning(7, @[McFile.stringizePath(path), result.asString()])
  path.pop()

proc manifestHeader*(root: JsonValue, path: var seq[string], manifest: PackManifest, report: PackReport, upgrade: bool, allowString: bool, versionKey: string, uuidKey: string): JsonValue =
  path.add "header"
  let header = root["header"]
  if header.isNull:
    report.addError(6, @[McFile.stringizePath(path)])
    result = jsonNull()
  elif not header.isObject:
    report.addError(8, @[McFile.stringizePath(path)])
    result = jsonNull()
  else:
    let originalId = manifestReadString(header, uuidKey)
    let originalVersion = manifestReadString(header, versionKey)
    if originalId.value.isString and originalVersion.value.isString:
      report.setOriginalIdentity(originalId.value.asString(""), originalVersion.value.asString(""))
    let id = manifestUuid(header, uuidKey, PackManifestFactory.MANIFEST_PACK_UUID_UPGRADE_SALT, path, report, upgrade)
    let hidden = MceUUID.fromString(hiddenPackId)
    manifest.setHidden(id.hi == hidden.hi and id.lo == hidden.lo)
    var name = manifestString(header, "name", path, report, true)
    if name.len == 0:
      if not upgrade:
        report.addError(9, @[McFile.stringizePath(path)])
      else:
        name = id.asString()
        report.addWarning(10, @[McFile.stringizePath(path), name])
    manifest.setName(name)
    manifest.setDescription(manifestString(header, "description", path, report, true))
    let version = manifestVersion(header, versionKey, path, report, upgrade, allowString)
    let identity = initPackIdVersion(id, version)
    manifest.setIdentity(identity)
    report.setIdentity(identity)
    result = header
  path.pop()

proc manifestModules*(json: JsonValue, path: var seq[string], manifest: PackManifest, report: PackReport, upgrade: bool, allowString: bool) =
  path.add "modules"
  let modules = json["modules"]
  if not modules.isNull:
    if modules.isArray:
      var count = 0'i32
      for entry in modules:
        if not entry.isObject:
          report.addError(8, @[McFile.stringizePath(path)])
        else:
          path.add $count
          let id = manifestUuid(entry, "uuid", Util.EMPTY_STRING, path, report, upgrade)
          let version = manifestVersion(entry, "version", path, report, upgrade, allowString)
          let description = manifestString(entry, "description", path, report, true)
          var typeName = manifestString(entry, "type", path, report, upgrade)
          let entryPoint = manifestString(entry, "entry", path, report, true)
          manifest.setPackType(packTypeFromString(typeName))
          if int8(manifest.getPackType()) == 0:
            path.add "type"
            if not upgrade:
              report.addError(0xb, @[McFile.stringizePath(path)])
            else:
              report.addWarning(0x12, @[McFile.stringizePath(path), typeName])
              typeName = ResourceInformation.StringFromResourceType(ResourceInformationResourceType(1))
              manifest.setPackType(PackType(1))
            path.pop()
          manifest.addModule(initResourceInformation(description, version, id, typeName, entryPoint))
          path.pop()
        inc count
      if count > 1:
        if not upgrade:
          var first = 0'i8
          for module in manifest.getModules():
            let index = int32(module.resourceType) - 1
            let packType = if uint32(index) < 6'u32: modulePackTypes[index] else: 0'i8
            if first == 0:
              first = packType
            elif first != packType:
              report.addError(0x15, @[])
              break
        else:
          let all = manifest.getModules()
          if all.len != 0:
            let last = all[^1]
            manifest.clearModules()
            manifest.addModule(last)
            report.addWarning(0x16, @[ResourceInformation.StringFromResourceType(last.resourceType)])
    else:
      report.addError(8, @[McFile.stringizePath(path)])
  elif not upgrade:
    report.addError(0x13, @[McFile.stringizePath(path)])
  else:
    report.addWarning(0x13, @[McFile.stringizePath(path)])
    manifest.setPackType(PackType(1))
    var version: SemVersion
    construct(version, 1'u16, 0'u16, 0'u16, "", "", false)
    let name = manifest.getName()
    let description = manifest.getDescription()
    let id = MceUUID.seedFromString(name & description)
    manifest.addModule(initResourceInformation(Util.EMPTY_STRING, version, id, ResourceInformationResourceType(1), ""))
  path.pop()

proc manifestMetadata*(json: JsonValue, path: var seq[string], manifest: PackManifest, report: PackReport) =
  path.add "metadata"
  let meta = json["metadata"]
  if not meta.isNull:
    if not meta.isObject:
      report.addError(8, @[McFile.stringizePath(path)])
    else:
      var metadata: ResourceMetadata
      construct(metadata)
      metadata.url = manifestString(meta, "url", path, report, true)
      metadata.license = manifestString(meta, "license", path, report, true)
      path.add "authors"
      let authors = meta["authors"]
      if not authors.isArray:
        report.addError(8, @[McFile.stringizePath(path)])
      else:
        for author in authors:
          if not author.isString:
            report.addError(8, @[McFile.stringizePath(path)])
          else:
            metadata.authors.add author.asString("")
      path.pop()
      manifest.setMetadata(metadata)
  path.pop()

proc manifestLegacyDependencies*(json: JsonValue, path: var seq[string], manifest: PackManifest, report: PackReport, optional: bool, key: string) =
  path.add key
  let list = json[key]
  if not list.isNull:
    if not list.isArray:
      report.addError(8, @[McFile.stringizePath(path)])
    else:
      var index = 0'i32
      for entry in list:
        path.add $index
        if not entry.isObject:
          report.addError(8, @[McFile.stringizePath(path)])
        else:
          let id = manifestString(entry, "uuid", path, report, optional)
          let version = manifestString(entry, "version", path, report, optional)
          manifest.addLegacyModuleDependency(initLegacyPackIdVersion(id, version))
        path.pop()
        inc index
  path.pop()

proc manifestDependencies*(root: JsonValue, path: var seq[string], manifest: PackManifest, report: PackReport) =
  path.add "dependencies"
  let list = root["dependencies"]
  if not list.isNull:
    if not list.isArray:
      report.addError(8, @[McFile.stringizePath(path)])
    else:
      var index = 0'i32
      for entry in list:
        path.add $index
        if not entry.isObject:
          report.addError(8, @[McFile.stringizePath(path)])
        else:
          let id = manifestUuid(entry, "uuid", Util.EMPTY_STRING, path, report, false)
          let version = manifestVersion(entry, "version", path, report, false, false)
          manifest.addPackDependency(initPackIdVersion(id, version))
        path.pop()
        inc index
  path.pop()

proc manifestResolveDuplicateIds*(manifest: PackManifest, path: var seq[string], report: PackReport, upgrade: bool) =
  path.add "header"
  path.add "uuid"
  var identity = manifest.getIdentity()
  for module in manifest.getModules():
    if module.uuid.hi == identity.id.hi and module.uuid.lo == identity.id.lo:
      if not upgrade:
        report.addError(0x11, @[McFile.stringizePath(path)])
      else:
        identity.id = MceUUID.seedFromString(identity.id.asString())
        manifest.setIdentity(identity)
        report.addWarning(0x10, @[McFile.stringizePath(path), identity.id.asString()])
  path.pop()
  path.pop()

type ManifestUpgradeNotify* = proc (manifest: PackManifest, report: PackReport) {.closure, raises: [].}

proc manifestLoad*(notifyUpgrade: ManifestUpgradeNotify, manifest: PackManifest, strategy: PackAccessStrategy, report: PackReport): PackManifest =
  result = manifest
  var text = ""
  if not strategy.getAsset(PackManifestFactory.MANIFEST_PATH, text) and
      not strategy.getAsset(PackManifestFactory.MANIFEST_PATH_OLD, text):
    report.addError(4, @[])
    return
  var root = jsonNull()
  var converted = ""
  let valid = Util.isValidUTF8(text)
  if not valid:
    converted = Util.cp1252ToUTF8(text)
  var reader = initJsonReader()
  if not reader.parse(if valid: text else: converted, root, true):
    report.addWarning(5, @[Util.stringTrim(reader.getFormattedErrorMessages())])
  let versionValue = root["format_version"]
  var formatVersion = 0'i32
  if not versionValue.isNull:
    formatVersion = root["format_version"].asInt(0)
  if not report.hasErrors(PackErrorType(2)):
    result.setFormatVersion(1)
    if formatVersion == 0:
      report.setAttemptedUpgrade()
      var path: seq[string]
      let header = manifestHeader(root, path, result, report, true, true, "packs_version", "pack_id")
      if not report.hasErrors(PackErrorType(2)):
        path = @[]
        manifestModules(header, path, result, report, true, true)
        path = @[]
        manifestMetadata(header, path, result, report)
        path = @[]
        manifestLegacyDependencies(header, path, result, report, true, "dependencies")
        path = @[]
        manifestResolveDuplicateIds(result, path, report, true)
      report.setPackType(result.getPackType())
      result.setOriginalFormatVersion(0)
      if strategy.isWritable():
        if not report.hasErrors(PackErrorType(2)):
          report.setUpgradeSuccess()
          var upgraded = jsonNull()
          result.serialize(1, upgraded)
          let upgradedText = jsonWriteStyled(upgraded)
          discard strategy.deleteAsset(PackManifestFactory.MANIFEST_PATH_OLD)
          discard strategy.writeAsset(PackManifestFactory.MANIFEST_PATH, upgradedText)
          discard strategy.writeAsset(PackManifestFactory.MANIFEST_PATH_OLD_BACKUP, text)
          notifyUpgrade(result, report)
        elif not strategy.hasAsset(PackManifestFactory.MANIFEST_LOG_PATH):
          notifyUpgrade(result, report)
      var log = jsonNull()
      report.serialize(log)
      discard strategy.writeAsset(PackManifestFactory.MANIFEST_LOG_PATH, jsonWriteStyled(log))
    elif formatVersion == 1:
      var path: seq[string]
      discard manifestHeader(root, path, result, report, false, false, "version", "uuid")
      if not report.hasErrors(PackErrorType(2)):
        path = @[]
        manifestModules(root, path, result, report, false, false)
        path = @[]
        manifestDependencies(root, path, result, report)
        path = @[]
        manifestMetadata(root, path, result, report)
        path = @[]
        manifestLegacyDependencies(root, path, result, report, false, "legacy_module_dependencies")
        path = @[]
        manifestResolveDuplicateIds(result, path, report, false)
      report.setPackType(result.getPackType())
      if not strategy.isWritable() or
          (not strategy.hasAsset(PackManifestFactory.MANIFEST_PATH_OLD_BACKUP) and
           not strategy.hasAsset(PackManifestFactory.MANIFEST_LOG_PATH)):
        result.setOriginalFormatVersion(1)
      else:
        result.setOriginalFormatVersion(0)
    else:
      report.addError(0x17, @[$formatVersion])
  if result != nil:
    var known = false
    var check = true
    if I18n.isPackKeyword(result.getNameRaw()):
      if not I18n.hasPackKeyEntry(result, result.getNameRaw()):
        check = false
    if check:
      if I18n.isPackKeyword(result.getDescriptionRaw()):
        known = I18n.hasPackKeyEntry(result, result.getDescriptionRaw())
      else:
        known = true
    if not known:
      I18n.loadLanguageKeywordsFromPack(result, strategy)
  if int8(result.getPackType()) == 3:
    let world = newWorldTemplatePackManifest(result)
    var data = ""
    if strategy.getAsset("level.dat", data):
      let levelData = newLevelData()
      if ExternalFileLevelStorage.readLevelDataFromData(data, levelData):
        world.setGameType(levelData.getGameType())
    result = world

{.pop.}
