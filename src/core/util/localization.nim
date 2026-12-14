import std/strutils
import api

func languagePart(code: string): string =
  let i = code.find('_')
  if i < 0: code else: code[0 ..< i]

func regionPart(code: string): string =
  code[code.find('_') + 1 .. ^1]

proc getLanguageCode(T: typedesc[Localization], code: string): string {.impl: "localization_getLanguageCode".} =
  languagePart(code)

proc getRegionCode(T: typedesc[Localization], code: string): string {.impl: "localization_getRegionCode".} =
  regionPart(code)

proc getStringIdExists(self: Localization, id: string): bool {.impl: "localization_getStringIdExists".} =
  id in self.strings

proc getCommaSeperator(self: Localization): bool {.impl: "localization_getCommaSeperator".} =
  self.commaSeparator

proc getFullLanguageCode(self: Localization): string {.impl: "localization_getFullLanguageCode".} =
  self.code

proc getLanguageCode(self: Localization): string {.impl: "localization_getLanguageCodeV2".} =
  languagePart(self.code)

proc getRegionCode(self: Localization): string {.impl: "localization_getRegionCodeV2".} =
  regionPart(self.code)

proc getStrings(self: Localization): SortedMap[string, string] {.impl: "localization_getStrings".} =
  self.strings

proc loadFromResourcePackManager(self: Localization, packs: ResourcePackManager, codes: seq[string]) {.impl: "localization_loadFromResourcePackManager".} =
  let location = ResourceLocation(path: self.getLangFilePath(self.code), fileSystem: ResourceFileSystem(0), unk8: "")
  for version in packs.loadAllVersionsOf(location):
    self.appendTranslations(version, codes, @[], "")

proc getLangFilePath(self: Localization, code: string): string {.impl: "localization_getLangFilePath".} =
  "texts/" & code & ".lang"

proc appendTranslations(self: Localization, data: string, a1: seq[string], a2: seq[string], prefix: string) {.impl: "localization_appendTranslations".} =
  var start = 0
  if data.len >= 3 and data[0] == '\xef' and data[1] == '\xbb' and data[2] == '\xbf':
    start = 3
  var i = start
  var state = 0
  var key = ""
  var value = ""
  while i <= data.len:
    let c = if i < data.len: data[i] else: '\0'
    if c == '\0' or c == '\n':
      if key.len != 0 and value.len != 0:
        var ok = true
        if a1.len != 0:
          ok = key notin a1
        if a2.len != 0 and key notin a2:
          ok = false
        if ok:
          self.strings[prefix & key] = value
      key.setLen(0)
      value.setLen(0)
      state = 0
    elif c != '\r':
      let commentNext = c == '#' and i + 1 < data.len and data[i + 1] == '#'
      if state == 2:
        state = 3
        if c != '\t':
          if not commentNext:
            value.add c
            state = 2
      elif state == 1:
        state = 2
        if c != '=':
          key.add c
          state = 1
      elif state == 0 and c != '\t' and c != ' ':
        if not commentNext:
          key.add c
          state = 1
        else:
          state = 3
    inc i

proc loadFromPack(self: Localization, prefix: string, access: PackAccessStrategy, codes: seq[string]) {.impl: "localization_loadFromPack".} =
  var data = ""
  if access.getAsset(self.getLangFilePath(self.code), data):
    self.appendTranslations(data, @[], codes, prefix)

proc construct(self: Localization, code: string, fallback: Localization) {.impl: "localization_construct".} =
  self.commaSeparator = false
  self.code = code
  self.strings = SortedMap[string, string]()
  if fallback != nil and fallback != self:
    self.strings = fallback.strings
  self.commaSeparator = Localization.isCommaSeperatedLanguage(code)

proc isCommaSeperatedLanguage(T: typedesc[Localization], code: string): bool {.impl: "localization_isCommaSeperatedLanguage".} =
  code in ["de_DE", "es_ES", "fr_CA", "fr_FR", "it_IT", "pt_BR", "pt_PT", "ru_RU"]

proc construct(self: Localization, code: string) {.impl: "localization_constructV2".} =
  self.code = code
  self.strings = SortedMap[string, string]()
  self.commaSeparator = Localization.isCommaSeperatedLanguage(code)

proc getSimple(self: Localization, key: string): tuple[found: bool, value: string] {.impl: "localization_getSimple".} =
  let p = self.strings.getPtr(key)
  if p == nil:
    (false, "")
  else:
    (true, p[])

proc isFormattedString(T: typedesc[Localization], s: string): bool {.impl: "localization_isFormattedString".} =
  s.find('%') >= 0

proc parseFormattedString(self: Localization, s: string): tuple[found: bool, value: string] {.impl: "localization_parseFormattedString".} =
  var inKey = false
  var key = ""
  for i in 0 .. s.len:
    let c = if i < s.len: s[i] else: '\0'
    if inKey:
      if c in {'0' .. '9', 'a' .. 'z', 'A' .. 'Z', '-', '.', '_'}:
        key.add c
      else:
        let r = self.getSimple(key)

        result.value.add(if r.found: r.value else: key)
        if c != '\0':
          result.value.add c
        inKey = false
    elif c != '\0':
      if c == '%':
        inKey = true
        key.setLen(0)
      else:
        result.value.add c
  result.found = true

proc get(self: Localization, key: string, params: seq[string]): tuple[found: bool, value: string] {.impl: "localization_get".} =
  result = if key.find('%') < 0: self.getSimple(key) else: self.parseFormattedString(key)
  if result.found and params.len != 0:
    var resolved: seq[string]
    for p in params:
      if p.len != 0 and p[0] == '%':
        let r = self.getSimple(p[1 .. ^1])
        resolved.add(if r.found: r.value else: p)
      else:
        resolved.add p
    self.replaceTokens(result.value, resolved)

proc replaceTokens(self: Localization, s: var string, params: seq[string]) {.impl: "localization_replaceTokens".} =
  proc firstOf(s: string, a, b: string): int =
    let x = s.find(a)
    let y = s.find(b)
    if x < 0: y elif y < 0: x else: min(x, y)
  var pos = firstOf(s, "$s", "$d")
  while pos >= 0:
    s.delete(pos ..< pos + 2)
    pos = firstOf(s, "$s", "$d")
  var offset = -0x31
  pos = firstOf(s, "%s", "%d")
  if pos >= 0:
    var idx = 0
    while true:
      s.delete(pos ..< min(pos + 2, s.len))
      if idx < params.len:
        s.insert(params[idx], pos)
      pos = firstOf(s, "%s", "%d")
      if pos < 0:
        break
      inc idx
    offset = idx - 0x30
  while true:
    let p = s.find('%')
    if p < 0:
      return
    let c = if p + 1 < s.len: s[p + 1] else: '\0'
    let ix = int32(cast[int8](c)) + int32(offset)
    s.delete(p ..< min(p + 2, s.len))
    if cast[uint32](ix) < uint32(params.len):
      s.insert(params[ix], p)

proc get(self: Localization, key: string, dest: var string, params: seq[string]): bool {.impl: "localization_getV2".} =
  let r = self.get(key, params)
  dest = if r.found: r.value else: key
  r.found

proc appendTranslations(self: Localization, other: Localization) {.impl: "localization_appendTranslationsV2".} =
  for k, v in other.strings.pairs:
    self.strings[k] = v
