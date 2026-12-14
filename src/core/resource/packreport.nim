import api
import game/components/componentstypes

proc destruct(self: PackReport) {.impl: "packreport_destruct".} =
  discard

proc construct(self: PackReport, other: PackReport) {.impl: "packreport_construct".} =
  self[] = other[]

proc construct2(self: PackReport, other: PackReport) {.impl: "packreport_construct2".} =
  self[] = other[]

proc construct(self: PackReport) {.impl: "packreport_constructV2".} =
  self.location.path = ""
  self.location.fileSystem = ResourceFileSystem(0)
  self.location.unk8 = ""
  self.upgraded = false
  self.attemptedUpgrade = false
  self.originalName = ""
  self.originalVersion = ""
  construct(self.identity)
  self.packType = PackType(0)

proc merge(self: PackReport, other: PackReport) {.impl: "packreport_merge".} =
  let wasUpgraded = self.upgraded
  self.upgraded = wasUpgraded or other.upgraded
  self.attemptedUpgrade = other.attemptedUpgrade or self.attemptedUpgrade
  if self.location.path.len == 0:
    self.location = other.location
  for e in other.errors:
    self.errors.add e
  for w in other.warnings:
    self.warnings.add w
  other.errors.setLen(0)
  other.warnings.setLen(0)

proc wasUpgraded(self: PackReport): bool {.impl: "packreport_wasUpgraded".} =
  self.upgraded

proc attemptedUpgrade(self: PackReport): bool {.impl: "packreport_attemptedUpgrade".} =
  self.attemptedUpgrade

proc hasErrors(self: PackReport): bool {.impl: "packreport_hasErrors".} =
  self.errors.len != 0

proc hasErrors(self: PackReport, errorType: PackErrorType): bool {.impl: "packreport_hasErrorsV2".} =
  for e in self.errors:
    if int32(e.packErrorType) == int32(errorType):
      return true
  false

proc hasWarnings(self: PackReport): bool {.impl: "packreport_hasWarnings".} =
  self.warnings.len != 0

proc setUpgraded(self: PackReport, upgraded: bool) {.impl: "packreport_setUpgraded".} =
  self.upgraded = upgraded

proc getLocation(self: PackReport): ResourceLocation {.impl: "packreport_getLocation".} =
  self.location

proc setLocation(self: PackReport, location: ResourceLocation) {.impl: "packreport_setLocation".} =
  self.location = location

proc getErrors(self: PackReport): seq[PackError] {.impl: "packreport_getErrors".} =
  self.errors

proc getWarnings(self: PackReport): seq[PackError] {.impl: "packreport_getWarnings".} =
  self.warnings

proc setUpgradeSuccess(self: PackReport) {.impl: "packreport_setUpgradeSuccess".} =
  self.upgraded = true

proc setAttemptedUpgrade(self: PackReport) {.impl: "packreport_setAttemptedUpgrade".} =
  self.attemptedUpgrade = true

proc getIdentity(self: PackReport): PackIdVersion {.impl: "packreport_getIdentity".} =
  self.identity

proc setIdentity(self: PackReport, identity: PackIdVersion) {.impl: "packreport_setIdentity".} =
  self.identity = identity

proc setOriginalIdentity(self: PackReport, name: string, version: string) {.impl: "packreport_setOriginalIdentity".} =
  self.originalName = name
  self.originalVersion = version

proc getOriginalName(self: PackReport): string {.impl: "packreport_getOriginalName".} =
  self.originalName

proc getOriginalVersion(self: PackReport): string {.impl: "packreport_getOriginalVersion".} =
  self.originalVersion

proc getPackType(self: PackReport): PackType {.impl: "packreport_getPackType".} =
  self.packType

proc setPackType(self: PackReport, packType: PackType) {.impl: "packreport_setPackType".} =
  self.packType = packType

proc serializeEventErrorMessages(self: PackReport): string {.impl: "packreport_serializeEventErrorMessages".} =
  result = ""
  for w in self.warnings:
    result.add w.getEventErrorMessage()
  for e in self.errors:
    result.add e.getEventErrorMessage()

proc serialize(self: PackReport, json: var JsonValue) {.impl: "packreport_serialize".} =
  var warnings = jsonNull()
  for w in self.warnings:
    var entry = jsonNull()
    w.serialize(entry)
    warnings.append(entry)
  var errors = jsonNull()
  for e in self.errors:
    var entry = jsonNull()
    e.serialize(entry)
    errors.append(entry)
  var location = jsonNull()
  self.location.serialize(location)
  json["location"] = location
  json["upgraded"] = toJson(self.upgraded)
  json["warnings"] = warnings
  json["errors"] = errors

proc deserialize(self: PackReport, json: JsonValue) {.impl: "packreport_deserialize".} =
  self.upgraded = json["upgraded"].asBool(false)
  self.location.deserialize(json["location"])
  for entry in json["warnings"]:
    let e = PackErrorFactory.createPackError(PackErrorType(entry["type"].asInt(0)))
    if e != nil:
      e.deserialize(entry)
      self.warnings.add e
  for entry in json["errors"]:
    let e = PackErrorFactory.createPackError(PackErrorType(entry["type"].asInt(0)))
    if e != nil:
      e.deserialize(entry)
      self.errors.add e

proc clear(self: PackReport) {.impl: "packreport_clear".} =
  self.errors.setLen(0)
  self.warnings.setLen(0)

proc assign(self: PackReport, other: PackReport): PackReport {.impl: "packreport_assign".} =
  self[] = other[]
  self
