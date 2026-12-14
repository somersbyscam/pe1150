import api
import game/components/componentstypes
import core/util/coreutiltext

proc construct(self: var SemVersion, other: SemVersion) {.impl: "semversion_construct".} =
  self = other

proc construct(self: var SemVersion) {.impl: "semversion_constructV2".} =
  self = SemVersion(anyVersion: true)
  self.parseVersionToString()

proc parseVersionToString(self: var SemVersion) {.impl: "semversion_parseVersionToString".} =
  var s = $self.major & "." & $self.minor & "." & $self.patch
  if self.preRelease.len != 0:
    s.add '-'
    s.add self.preRelease
  if self.buildMeta.len != 0:
    s.add '+'
    s.add self.buildMeta
  self.fullVersionString = s

proc construct(self: var SemVersion, major: uint16, minor: uint16, patch: uint16, preRelease: string, buildMeta: string, anyVersion: bool) {.impl: "semversion_constructV3".} =
  self = SemVersion(major: major, minor: minor, patch: patch, preRelease: preRelease,
                    buildMeta: buildMeta, anyVersion: anyVersion)
  self.parseVersionToString()

proc versionSplit(s: string, sep: char): seq[string] =
  var pos = 0
  while pos < s.len:
    var stop = pos
    while stop < s.len and s[stop] != sep:
      inc stop
    result.add s[pos ..< stop]
    pos = stop + 1

func scanNumber(s: string, start: int): int =
  if start >= s.len or s[start] notin {'0' .. '9'}:
    return -1
  result = start + 1
  if s[start] != '0':
    while result < s.len and s[result] in {'0' .. '9'}:
      inc result

func scanIdentifier(s: string, start: int): int =
  if start >= s.len or s[start] notin {'0' .. '9', 'A' .. 'Z', 'a' .. 'z', '-'}:
    return -1
  result = start + 1
  while result < s.len and s[result] in {'0' .. '9', 'A' .. 'Z', 'a' .. 'z', '-'}:
    inc result

  while result < s.len and s[result] in {'.', '0', '9', 'A' .. 'Z', 'a' .. 'z', '-'}:
    inc result
func allDigits(s: string): bool =
  for c in s:
    if c notin {'0' .. '9'}:
      return false
  true

proc fromString(T: typedesc[SemVersion], s: string, dest: var SemVersion): uint8 {.impl: "semversion_fromString".} =
  if s == "*":
    dest.unk16 = true
    return 0

  var minor = (-1, -1)
  var patch = (-1, -1)
  var pre = (-1, -1)
  var build = (-1, -1)
  let majorEnd = scanNumber(s, 0)
  var pos = majorEnd
  if majorEnd >= 0:
    if pos < s.len and s[pos] == '.':
      let minorEnd = scanNumber(s, pos + 1)
      if minorEnd >= 0:
        minor = (pos + 1, minorEnd)
        pos = minorEnd
        if pos < s.len and s[pos] == '.':
          let patchEnd = scanNumber(s, pos + 1)
          if patchEnd >= 0:
            patch = (pos + 1, patchEnd)
            pos = patchEnd
            if pos < s.len and s[pos] == '-':
              let preEnd = scanIdentifier(s, pos + 1)
              if preEnd >= 0:
                pre = (pos + 1, preEnd)
                pos = preEnd
            if pos < s.len and s[pos] == '+':
              let buildEnd = scanIdentifier(s, pos + 1)
              if buildEnd >= 0:
                build = (pos + 1, buildEnd)
                pos = buildEnd
  if majorEnd < 0 or pos != s.len:
    dest.fullVersionString = s
    return 2
  result = if minor[0] >= 0: (if patch[0] >= 0: 0'u8 else: 1'u8) else: 1'u8
  template part(r: (int, int)): string =
    if r[0] >= 0: s[r[0] ..< r[1]] else: ""
  dest.major = uint16(uint32(bionicAtoi(s[0 ..< majorEnd])) and 0xffff'u32)
  dest.minor = uint16(uint32(bionicAtoi(part(minor))) and 0xffff'u32)
  dest.patch = uint16(uint32(bionicAtoi(part(patch))) and 0xffff'u32)
  dest.preRelease = part(pre)
  dest.buildMeta = part(build)
  dest.parseVersionToString()
  dest.validVersion = true

proc fromJsonArray(T: typedesc[SemVersion], json: JsonValue, dest: var SemVersion): int32 {.impl: "semversion_fromJsonArray".} =
  if json.isArray() and json.size() == 3:
    dest.major = uint16(json[0].asUInt(0))
    dest.minor = uint16(json[1].asUInt(0))
    dest.patch = uint16(json[2].asUInt(0))
    dest.parseVersionToString()
    dest.validVersion = true
    return 0
  2

proc `<`(self: SemVersion, other: SemVersion): bool {.impl: "semversion_operator".} =
  if self.patch != other.patch or self.minor != other.minor or self.major != other.major:
    if self.major < other.major:
      return true
    if other.major < self.major:
      return false
    if self.minor < other.minor:
      return true
    return self.minor <= other.minor and self.patch < other.patch
  if (self.preRelease.len == 0) != (other.preRelease.len == 0):
    return self.preRelease.len != 0
  let a = versionSplit(self.preRelease, '.')
  let b = versionSplit(other.preRelease, '.')
  if a.len != 0:
    var i = 0
    while i < b.len:
      let x = a[i]
      let y = b[i]
      if x != y:
        let xNumeric = allDigits(x)
        let yNumeric = allDigits(y)
        if xNumeric and yNumeric:
          return bionicAtoi(x) < bionicAtoi(y)
        if xNumeric == yNumeric:
          return cmp(x, y) < 0
        return xNumeric
      inc i
      if i >= a.len:
        break
  a.len < b.len

proc `>`(self: SemVersion, other: SemVersion): bool {.impl: "semversion_operatorV2".} =
  if self == other: false else: not (self < other)

proc `==`(self: SemVersion, other: SemVersion): bool {.impl: "semversion_operatorV3".} =
  if self.major == other.major and self.minor == other.minor and self.patch == other.patch and
      self.preRelease == other.preRelease:
    return true

  self.unk16 or other.unk16

proc isValid(self: SemVersion): bool {.impl: "semversion_isValid".} =
  self.validVersion

proc `!=`(self: SemVersion, other: SemVersion): bool {.impl: "semversion_operatorV4".} =
  not (self == other)

proc asString(self: SemVersion): string {.impl: "semversion_asString".} =
  self.fullVersionString

proc getMajor(self: SemVersion): uint16 {.impl: "semversion_getMajor".} =
  self.major

proc getMinor(self: SemVersion): uint16 {.impl: "semversion_getMinor".} =
  self.minor

proc getPatch(self: SemVersion): uint16 {.impl: "semversion_getPatch".} =
  self.patch

proc getPreRelease(self: SemVersion): string {.impl: "semversion_getPreRelease".} =
  self.preRelease

proc getBuildMeta(self: SemVersion): string {.impl: "semversion_getBuildMeta".} =
  self.buildMeta

proc satisfies(T: typedesc[SemVersion], version: SemVersion, required: SemVersion): bool {.impl: "semversion_satisfies".} =
  version.satisfies(required)

proc satisfies(self: SemVersion, other: SemVersion): bool {.impl: "semversion_satisfiesV2".} =
  if not self.anyVersion:
    return self.major == other.major and other.minor <= self.minor
  self.major == other.major and self.minor == other.minor and self.patch == other.patch and
    self.preRelease == other.preRelease
