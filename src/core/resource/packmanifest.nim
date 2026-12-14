import std/strutils
import api
import game/components/componentstypes

proc destruct(self: PackManifest) {.impl: "packmanifest_destruct".} =
  discard

proc assign(self: PackManifest, other: PackManifest): PackManifest {.impl: "packmanifest_assign".} =
  self[] = other[]
  self

proc construct(self: PackManifest, manifestType: ManifestType) {.impl: "packmanifest_construct".} =
  self.location.path = ""
  self.location.fileSystem = ResourceFileSystem(0)
  self.location.unk8 = ""
  construct(self.identity)
  self.name = ""
  self.description = ""
  self.packIconLocation.path = ""
  self.packIconLocation.fileSystem = ResourceFileSystem(0)
  self.packIconLocation.unk8 = ""
  construct(self.metadata)
  self.packType = PackType(0)
  self.packCategory = PackCategory(0)
  self.manifestOrigin = ManifestOrigin(4)
  self.manifestType = manifestType
  self.hidden = false
  self.packSize = 0
  self.lastModifiedDate = ""
  self.formatVersion = 0
  self.originalFormatVersion = 0

proc getLocation(self: PackManifest): ResourceLocation {.impl: "packmanifest_getLocation".} =
  self.location

proc setLocation(self: PackManifest, location: ResourceLocation) {.impl: "packmanifest_setLocation".} =
  self.location = location

proc getDescription(self: PackManifest): string {.impl: "packmanifest_getDescription".} =
  if I18n.isPackKeyword(self.description):
    I18n.getPackKeywordValue(self, self.description)
  else:
    self.description

proc getDescriptionRaw(self: PackManifest): string {.impl: "packmanifest_getDescriptionRaw".} =
  self.description

proc setDescription(self: PackManifest, description: string) {.impl: "packmanifest_setDescription".} =
  self.description = description

proc getName(self: PackManifest): string {.impl: "packmanifest_getName".} =
  if I18n.isPackKeyword(self.name):
    I18n.getPackKeywordValue(self, self.name)
  else:
    self.name

proc getNameRaw(self: PackManifest): string {.impl: "packmanifest_getNameRaw".} =
  self.name

proc setName(self: PackManifest, name: string) {.impl: "packmanifest_setName".} =
  self.name = name

proc getMetaData(self: PackManifest): ResourceMetadata {.impl: "packmanifest_getMetaData".} =
  self.metadata

proc setMetadata(self: PackManifest, metadata: ResourceMetadata) {.impl: "packmanifest_setMetadata".} =
  self.metadata = metadata

proc getPackType(self: PackManifest): PackType {.impl: "packmanifest_getPackType".} =
  self.packType

proc setPackType(self: PackManifest, packType: PackType) {.impl: "packmanifest_setPackType".} =
  self.packType = packType

proc getPackCategory(self: PackManifest): PackCategory {.impl: "packmanifest_getPackCategory".} =
  self.packCategory

proc setPackCategory(self: PackManifest, category: PackCategory) {.impl: "packmanifest_setPackCategory".} =
  self.packCategory = category

proc getPackOrigin(self: PackManifest): PackOrigin {.impl: "packmanifest_getPackOrigin".} =
  self.packOrigin

proc setPackOrigin(self: PackManifest, origin: PackOrigin) {.impl: "packmanifest_setPackOrigin".} =
  self.packOrigin = origin

proc getIdentity(self: PackManifest): PackIdVersion {.impl: "packmanifest_getIdentity".} =
  self.identity

proc setIdentity(self: PackManifest, identity: PackIdVersion) {.impl: "packmanifest_setIdentity".} =
  self.identity = identity

proc isHidden(self: PackManifest): bool {.impl: "packmanifest_isHidden".} =
  self.hidden

proc setHidden(self: PackManifest, hidden: bool) {.impl: "packmanifest_setHidden".} =
  self.hidden = hidden

proc isPremium(self: PackManifest): bool {.impl: "packmanifest_isPremium".} =
  int32(self.packOrigin) == 5 or int32(self.packCategory) == 2

proc getManifestOrigin(self: PackManifest): ManifestOrigin {.impl: "packmanifest_getManifestOrigin".} =
  self.manifestOrigin

proc setManifestOrigin(self: PackManifest, origin: ManifestOrigin) {.impl: "packmanifest_setManifestOrigin".} =
  self.manifestOrigin = origin

proc getManifestType(self: PackManifest): ManifestType {.impl: "packmanifest_getManifestType".} =
  self.manifestType

proc setManifestType(self: PackManifest, manifestType: ManifestType) {.impl: "packmanifest_setManifestType".} =
  self.manifestType = manifestType

proc getPackIconLocation(self: PackManifest): ResourceLocation {.impl: "packmanifest_getPackIconLocation".} =
  self.packIconLocation

proc setPackIconLocation(self: PackManifest, location: ResourceLocation) {.impl: "packmanifest_setPackIconLocation".} =
  self.packIconLocation = location

proc hasModule(self: PackManifest, identity: PackIdVersion): bool {.impl: "packmanifest_hasModule".} =
  for module in self.modules:
    if module.satisfies(identity):
      return true
  false

proc hasModuleType(self: PackManifest, resourceType: ResourceInformationResourceType): bool {.impl: "packmanifest_hasModuleType".} =
  for module in self.modules:
    if int32(module.resourceType) == int32(resourceType):
      return true
  false

proc addModule(self: PackManifest, module: ResourceInformation) {.impl: "packmanifest_addModule".} =
  self.modules.add module

proc getModules(self: PackManifest): seq[ResourceInformation] {.impl: "packmanifest_getModules".} =
  self.modules

proc clearModules(self: PackManifest) {.impl: "packmanifest_clearModules".} =
  self.modules.setLen(0)

proc getDependentPackIdentities(self: PackManifest): seq[PackIdVersion] {.impl: "packmanifest_getDependentPackIdentities".} =
  self.dependentPackIdentities

proc addPackDependency(self: PackManifest, identity: PackIdVersion) {.impl: "packmanifest_addPackDependency".} =
  self.dependentPackIdentities.add identity

proc clearPackDependencies(self: PackManifest) {.impl: "packmanifest_clearPackDependencies".} =
  self.dependentPackIdentities.setLen(0)

proc addLegacyModuleDependency(self: PackManifest, identity: LegacyPackIdVersion) {.impl: "packmanifest_addLegacyModuleDependency".} =
  self.legacyModuleDependencies.add identity

proc getLegacyModuleDependencies(self: PackManifest): seq[LegacyPackIdVersion] {.impl: "packmanifest_getLegacyModuleDependencies".} =
  self.legacyModuleDependencies

proc hasLegacyModuleDependencies(self: PackManifest): bool {.impl: "packmanifest_hasLegacyModuleDependencies".} =
  self.legacyModuleDependencies.len != 0

proc clearLegacyModuleDependencies(self: PackManifest) {.impl: "packmanifest_clearLegacyModuleDependencies".} =
  self.legacyModuleDependencies.setLen(0)

proc getPackSize(self: PackManifest): uint64 {.impl: "packmanifest_getPackSize".} =
  self.packSize

proc setPackSize(self: PackManifest, size: uint64) {.impl: "packmanifest_setPackSize".} =
  self.packSize = size

proc serialize(self: PackManifest, formatVersion: int32, json: var JsonValue) {.impl: "packmanifest_serialize".} =
  json["format_version"] = toJson(formatVersion)
  self.serializeHeader(json)
  self.serializeModules(json)
  self.serializeDependencies(json)
  self.serializeMeta(json)
  self.serailizeLegacyModuleDependencies(json)

proc serializeHeader(self: PackManifest, json: var JsonValue) {.impl: "packmanifest_serializeHeader".} =
  var header = jsonNull()
  header["name"] = toJson(self.name)
  header["description"] = toJson(self.description)
  header["uuid"] = toJson(self.identity.id.asString())
  var version = jsonNull()
  self.serializeVersion(version, self.identity.version)
  header["version"] = version
  json["header"] = header

proc serializeModules(self: PackManifest, json: var JsonValue) {.impl: "packmanifest_serializeModules".} =
  var modules = jsonNull()
  for module in self.modules:
    var entry = jsonNull()
    entry["uuid"] = toJson(module.uuid.asString())
    entry["description"] = toJson(module.description)
    var version = jsonNull()
    self.serializeVersion(version, module.version)
    entry["version"] = version
    entry["type"] = toJson(ResourceInformation.StringFromResourceType(module.resourceType))
    modules.append(entry)
  if not modules.isNull:
    json["modules"] = modules

proc serializeDependencies(self: PackManifest, json: var JsonValue) {.impl: "packmanifest_serializeDependencies".} =
  var deps = jsonNull()
  for dep in self.dependentPackIdentities:
    var entry = jsonNull()
    entry["uuid"] = toJson(dep.id.asString())
    var version = jsonNull()
    self.serializeVersion(version, dep.version)
    entry["version"] = version
    deps.append(entry)
  if not deps.isNull:
    json["dependencies"] = deps

proc serializeMeta(self: PackManifest, json: var JsonValue) {.impl: "packmanifest_serializeMeta".} =
  var meta = jsonNull()
  if self.metadata.authors.len != 0:
    var authors = jsonNull()
    for author in self.metadata.authors:
      authors.append(toJson(author))
    meta["authors"] = authors
  if self.metadata.license.len != 0:
    meta["license"] = toJson(self.metadata.license)
  if self.metadata.url.len != 0:
    meta["url"] = toJson(self.metadata.url)
  if not meta.isNull:
    json["metadata"] = meta

proc serailizeLegacyModuleDependencies(self: PackManifest, json: var JsonValue) {.impl: "packmanifest_serailizeLegacyModuleDependencies".} =
  var deps = jsonNull()
  for dep in self.legacyModuleDependencies:
    var entry = jsonNull()
    entry["uuid"] = toJson(dep.id)
    entry["version"] = toJson(dep.version)
    deps.append(entry)
  if not deps.isNull:
    json["legacy_module_dependencies"] = deps

proc serializeVersion(self: PackManifest, json: var JsonValue, version: SemVersion) {.impl: "packmanifest_serializeVersion".} =
  json.append(toJson(int32(version.getMajor())))
  json.append(toJson(int32(version.getMinor())))
  json.append(toJson(int32(version.getPatch())))

proc getLastModifiedDate(self: PackManifest): string {.impl: "packmanifest_getLastModifiedDate".} =
  self.lastModifiedDate

proc setLastModifiedDate(self: PackManifest, time: int32) {.impl: "packmanifest_setLastModifiedDate".} =
  var local = LibcTm()
  if libcGmtime(time, local):
    self.lastModifiedDate = libcStrftime("%FT%TZ", 0x40, local)

proc setLastModifiedDate(self: PackManifest, date: string) {.impl: "packmanifest_setLastModifiedDateV2".} =
  self.lastModifiedDate = date

proc getFormatVersion(self: PackManifest): int32 {.impl: "packmanifest_getFormatVersion".} =
  self.formatVersion

proc setFormatVersion(self: PackManifest, version: int32) {.impl: "packmanifest_setFormatVersion".} =
  self.formatVersion = version

proc getOriginalFormatVersion(self: PackManifest): int32 {.impl: "packmanifest_getOriginalFormatVersion".} =
  self.originalFormatVersion

proc setOriginalFormatVersion(self: PackManifest, version: int32) {.impl: "packmanifest_setOriginalFormatVersion".} =
  self.originalFormatVersion = version

proc generateBaseIconPath(self: PackManifest): string {.impl: "packmanifest_generateBaseIconPath".} =
  var path = self.location.getFullPath()
  if int8(self.manifestOrigin) != 3 and (int8(self.manifestOrigin) == 2 or int32(self.packOrigin) == 1):
    if McFile.exists(path):
      let i = path.find("data/")
      if i != -1:
        path = path.substr(i + 5)
  McFile.cleanPath(path)

proc getFileSystemFromOrigin(self: PackManifest): ResourceFileSystem {.impl: "packmanifest_getFileSystemFromOrigin".} =
  if int8(self.manifestOrigin) == 3: ResourceFileSystem(2)
  elif int32(self.packOrigin) == 1: ResourceFileSystem(1)
  elif int8(self.manifestOrigin) == 2: ResourceFileSystem(9)
  else: ResourceFileSystem(2)

proc getZipFolderPath(self: PackManifest): string {.impl: "packmanifest_getZipFolderPath".} =
  if int8(self.manifestOrigin) == 1:
    self.generateBaseIconPath()
  else:
    ""

proc generateIconPath(self: PackManifest): string {.impl: "packmanifest_generateIconPath".} =
  if int8(self.manifestOrigin) == 3:
    return self.packIconLocation.getFullPath()
  let icon = "pack_icon.png"
  let base = self.generateBaseIconPath()
  if int32(self.packOrigin) == 5:
    self.location.getFullPath() & "/" & icon
  elif int8(self.manifestOrigin) == 1:
    Util.getFileName(base) & "/" & icon
  else:
    base & "/" & icon

proc construct(self: PackManifest, other: PackManifest) {.impl: "packmanifest_constructV2".} =
  self[] = other[]
