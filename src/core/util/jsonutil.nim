import api
import game/components/componentstypes
from std/strutils import find, rfind, startsWith
import core/util/coreutiltext
import core/util/coreutiljson

var handler: JsonUtilParseHandler

proc parseRange(T: typedesc[JsonUtil], json: JsonValue, lo: var float32, hi: var float32): bool {.impl: "jsonutil_parseRange".} =
  if json.isNull():
    return false
  if json.isString():
    return parseRangeText(json.asString(""), lo, hi)
  if json.isNumeric():
    let v = json.asFloat(0.0)
    lo = v
    hi = v
  elif json.isObject():
    lo = json["min"].asFloat(lo)
    let top = json["outMax"].asFloat(hi)
    hi = if lo <= top: top else: lo
  elif json.isArray():
    if json.size() != 2:
      return false
    let a = json[0].asFloat(0.0)
    lo = a
    if hi <= a:
      hi = lo
    let b = json[1].asFloat(0.0)
    hi = if lo <= b: b else: lo
  else:
    return false
  true

proc parseRange(T: typedesc[JsonUtil], json: JsonValue, lo: var int32, hi: var int32): bool {.impl: "jsonutil_parseRangeV2".} =
  if json.isNull():
    return false
  if json.isString():
    return parseRangeText(json.asString(""), lo, hi)
  if json.isNumeric():
    let v = json.asInt(0)
    lo = v
    hi = v
  elif json.isObject():
    lo = json["min"].asInt(lo)
    let top = json["max"].asInt(hi)
    hi = if top < lo: lo else: top
  elif json.isArray():
    let a = json[0].asInt(0)
    lo = a
    hi = if a < hi: hi else: a
    if json.size() > 1:
      let b = json[1].asInt(0)
      hi = if b < lo: lo else: b
  else:
    return false
  true

proc parseVec3(T: typedesc[JsonUtil], dest: var Vec3, json: JsonValue) {.impl: "jsonutil_parseVec3".} =
  if json.isNull():
    return
  if not json.isObject():
    if json.isArray() and json.size() > 0:
      var i = 0'i32
      while true:
        let item = json[int(i)]
        case i
        of 0: dest.x = item.asFloat(dest.x)
        of 1: dest.y = item.asFloat(dest.y)
        of 2: dest.z = item.asFloat(dest.z)
        else: dest.x = item.asFloat(dest.x)
        inc i
        if not (i < 3 and i < json.size()):
          break
    return
  dest.x = json["x"].asFloat(dest.x)
  dest.y = json["y"].asFloat(dest.y)
  dest.z = json["z"].asFloat(dest.z)

proc parseStringVector(T: typedesc[JsonUtil], dest: var seq[string], json: JsonValue): bool {.impl: "jsonutil_parseStringVector".} =
  if json.isNull():
    return false
  if not json.isArray():
    if json.isString():
      dest.add json.asString("")
  else:
    for item in json:
      if item.isString():
        dest.add item.asString("")
  dest.len != 0

proc parseStringSet(T: typedesc[JsonUtil], dest: var SortedSet[string], json: JsonValue) {.impl: "jsonutil_parseStringSet".} =
  if json.isNull():
    return
  if not json.isString():
    if json.isArray():
      for item in json:
        if item.isString():
          let s = item.asString("")
          if s.len != 0:
            dest.incl s
  else:
    let s = json.asString("")
    if s.len != 0:
      dest.incl s

proc parseItem(T: typedesc[JsonUtil], id: var int32, aux: var int32, name: string, defaultAux: int32): bool {.impl: "jsonutil_parseItem".} =
  if name.len == 0:
    return false
  var text = name
  if name.startsWith("minecraft:"):
    text = name[10 .. ^1]
  id = 0
  aux = 0
  var itemName = text
  let colon = text.rfind(':')
  if colon < 0:
    aux = defaultAux
  else:
    itemName = text[0 ..< colon]
    discard Util.toInt(text[colon + 1 .. ^1], aux, 0, 0xff)
  let item = Item.lookupByName(itemName, true)
  if item == nil:
    let blk = Block.lookupByName(itemName, true)
    if blk == nil:
      return false
    id = int32(blk.blockId.value)
  else:
    id = int32(item.id)
  true

proc parseItem(T: typedesc[JsonUtil], id: var int32, aux: var int32, json: JsonValue, defaultAux: int32): bool {.impl: "jsonutil_parseItemV2".} =
  if not json.isString():
    return false
  JsonUtil.parseItem(id, aux, json.asString(""), defaultAux)

proc parseItems(T: typedesc[JsonUtil], dest: var seq[(int32, int32)], json: JsonValue, defaultAux: int32): bool {.impl: "jsonutil_parseItems".} =
  if json.isNull():
    return false
  var id = 0'i32
  var aux = 0'i32
  if not json.isArray():
    if JsonUtil.parseItem(id, aux, json, defaultAux):
      dest.add (id, aux)
  else:
    for item in json:
      if JsonUtil.parseItem(id, aux, item, defaultAux):
        dest.add (id, aux)
  dest.len != 0

proc parseSoundEvents(T: typedesc[JsonUtil], dest: var seq[LevelSoundEvent], json: JsonValue): bool {.impl: "jsonutil_parseSoundEvents".} =
  if json.isNull():
    return false
  if json.isArray():
    for item in json:
      if item.isString():
        dest.add GlobalScope.soundEventFromString(item.asString(""))
  elif json.isString():
    dest.add GlobalScope.soundEventFromString(json.asString(""))
  dest.len != 0

proc destruct(self: var JsonUtilParseHandler) {.impl: "jsonutil_destruct".} =
  discard

proc get(T: typedesc[JsonUtilParseHandler]): ptr JsonUtilParseHandler {.impl: "jsonutil_get".} =
  addr handler

proc pushScope(self: var JsonUtilParseHandler, name: string) {.impl: "jsonutil_pushScope".} =
  self.scopes.add name

proc popScope(self: var JsonUtilParseHandler) {.impl: "jsonutil_popScope".} =
  if self.scopes.len > 0:
    self.scopes.setLen(self.scopes.len - 1)

proc postMessage(self: var JsonUtilParseHandler, text: string, severity: JsonUtilMessageSeverity) {.impl: "jsonutil_postMessage".} =
  var scope = ""
  for i in 0 ..< self.scopes.len:
    for j in 0 ..< i:
      scope.add "  "
    scope.add self.scopes[i]
    scope.add Util.NEW_LINE
  self.messages.add JsonUtilMessage(scope: scope, text: text, severity: severity)

proc isParsing(self: JsonUtilParseHandler): bool {.impl: "jsonutil_isParsing".} =
  self.scopes.len != 0

proc hasMessages(self: JsonUtilParseHandler): bool {.impl: "jsonutil_hasMessages".} =
  self.messages.len != 0

proc getMessages(self: JsonUtilParseHandler): seq[JsonUtilMessage] {.impl: "jsonutil_getMessages".} =
  self.messages

proc clear(self: var JsonUtilParseHandler) {.impl: "jsonutil_clear".} =
  self.messages.setLen(0)

proc construct(self: var JsonUtilScopeMarker, name: string) {.impl: "jsonutil_construct".} =
  self.active = true
  handler.scopes.add name

proc construct(self: var JsonUtilScopeMarker, other: var JsonUtilScopeMarker) {.impl: "jsonutil_constructV2".} =
  self.active = other.active
  other.active = false

proc destruct(self: var JsonUtilScopeMarker) {.impl: "jsonutil_destructV2".} =
  if self.active and handler.scopes.len > 0:
    handler.scopes.setLen(handler.scopes.len - 1)

proc debugMessage(T: typedesc[JsonUtil], text: string) {.impl: "jsonutil_debugMessage".} =
  handler.postMessage(text, jmsDebug)

proc logMessage(T: typedesc[JsonUtil], text: string) {.impl: "jsonutil_logMessage".} =
  handler.postMessage(text, jmsLog)

proc warningMessage(T: typedesc[JsonUtil], text: string) {.impl: "jsonutil_warningMessage".} =
  handler.postMessage(text, jmsWarning)

proc errorMessage(T: typedesc[JsonUtil], text: string) {.impl: "jsonutil_errorMessage".} =
  handler.postMessage(text, jmsError)

proc patchJson(T: typedesc[JsonUtil], base: JsonValue, patch: JsonValue, separator: char): JsonValue {.impl: "jsonutil_patchJson".} =
  if base.isObject and patch.isObject:
    result = patch
    for name in base.getMemberNames():
      if separator == ' ':
        if not result.isMember(name):
          assign(mget(result, name), base[name])
        else:
          let merged = JsonUtil.patchJson(base[name], patch[name], ' ')
          assign(mget(result, name), merged)
      else:
        var key = name
        let cut = key.find(separator)
        if cut != -1:
          key = key[0 ..< cut]
        var found = false
        for other in result.getMemberNames():
          var otherKey = other
          let otherCut = otherKey.find(':')
          if otherCut != -1:
            otherKey = otherKey[0 ..< otherCut]
          if otherKey == key:
            let merged = JsonUtil.patchJson(base[name], patch[other], separator)
            assign(mget(result, other), merged)
            found = true
            break
        if not found:
          assign(mget(result, name), base[name])
  elif base.isArray and patch.isArray:
    result = patch
    while result.size < base.size:
      result.append(base[int(result.size)])
  else:
    result = if patch.isNull: base else: patch

proc mergeRecursive(T: typedesc[JsonUtil], dest: var JsonValue, src: JsonValue) {.impl: "jsonutil_mergeRecursive".} =
  for name, value in jsonMembers(src):
    if not value.isObject or not mget(dest, name).isObject:
      assign(mget(dest, name), value)
    else:
      JsonUtil.mergeRecursive(mget(dest, name), value)

proc getColorFromString(T: typedesc[JsonUtil], name: string): uint8 {.impl: "jsonutil_getColorFromString".} =
  case Util.toLower(name)
  of "white": 0
  of "orange": 1
  of "magenta": 2
  of "light_blue": 3
  of "yellow": 4
  of "lime": 5
  of "pink": 6
  of "gray": 7
  of "silver": 8
  of "purple": 10
  of "blue": 11
  of "brown": 12
  of "green": 13
  of "red": 14
  of "black": 15
  else: 0
