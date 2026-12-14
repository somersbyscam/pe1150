import api

proc current(T: typedesc[GameVersion]): GameVersion {.impl: "gameversion_current".} =
  GameVersion(major: 1, minor: 1, patch: 5, revision: 0)

proc construct(self: var GameVersion, major: uint32, minor: uint32, patch: uint32, revision: uint32) {.impl: "gameversion_construct".} =
  self.major = major
  self.minor = minor
  self.patch = patch
  self.revision = revision

proc construct(self: var GameVersion, tag: ListTag) {.impl: "gameversion_constructV2".} =
  self.major = uint32(tag.getInt(0))
  self.minor = uint32(tag.getInt(1))
  self.patch = uint32(tag.getInt(2))
  self.revision = uint32(tag.getInt(3))

proc construct(self: var GameVersion) {.impl: "gameversion_constructV3".} =
  self = GameVersion()

proc serialize(self: GameVersion): ListTag {.impl: "gameversion_serialize".} =
  var adder = ListTagIntAdder()
  discard adder.call(int32(self.major))
  discard adder.call(int32(self.minor))
  discard adder.call(int32(self.patch))
  discard adder.call(int32(self.revision))
  adder.tag

proc `<`(self: GameVersion, other: GameVersion): bool {.impl: "gameversion_operator".} =
  if self.major != other.major: return self.major < other.major
  if self.minor != other.minor: return self.minor < other.minor
  if self.patch != other.patch: return self.patch < other.patch
  self.revision < other.revision
