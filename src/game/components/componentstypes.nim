import api
import std/strutils

{.push raises: [].}

let jsonNullValue = JsonValue(kind: jvNull)

func jsonCStr*(s: string): string =
  let i = s.find('\0')
  if i < 0: s else: s[0 ..< i]

func jsonNull*(): JsonValue = JsonValue(kind: jvNull)
func toJson*(v: bool): JsonValue = JsonValue(kind: jvBool, boolVal: v)
func toJson*(v: int32): JsonValue = JsonValue(kind: jvInt, intVal: int64(v))
func toJson*(v: int64): JsonValue = JsonValue(kind: jvInt, intVal: v)
func toJson*(v: int): JsonValue = JsonValue(kind: jvInt, intVal: int64(v))
func toJson*(v: uint32): JsonValue = JsonValue(kind: jvUInt, uintVal: uint64(v))
func toJson*(v: uint64): JsonValue = JsonValue(kind: jvUInt, uintVal: v)
func toJson*(v: float64): JsonValue = JsonValue(kind: jvReal, realVal: v)
func toJson*(v: float32): JsonValue = JsonValue(kind: jvReal, realVal: float64(v))
func toJson*(v: string): JsonValue = JsonValue(kind: jvString, strVal: jsonCStr(v))
func newJsonArray*(): JsonValue = JsonValue(kind: jvArray)
func newJsonObject*(): JsonValue = JsonValue(kind: jvObject)
func newJsonValue*(kind: JsonValueType): JsonValue =
  case kind
  of jvNull: JsonValue(kind: jvNull)
  of jvInt: JsonValue(kind: jvInt)
  of jvUInt: JsonValue(kind: jvUInt)
  of jvReal: JsonValue(kind: jvReal)
  of jvString: JsonValue(kind: jvString, strNull: true)
  of jvBool: JsonValue(kind: jvBool)
  of jvArray: JsonValue(kind: jvArray)
  of jvObject: JsonValue(kind: jvObject)

func hasComment*(v: JsonValue, placement: JsonCommentPlacement): bool =
  v.comments != nil and v.comments.has[placement]

func getComment*(v: JsonValue, placement: JsonCommentPlacement): string =
  if v.comments != nil and v.comments.has[placement]: v.comments.text[placement] else: ""

proc setComment*(v: var JsonValue, comment: string, placement: JsonCommentPlacement) =
  let c = (ref JsonComments)()
  if v.comments != nil:
    c[] = v.comments[]
  c.has[placement] = true
  c.text[placement] = jsonCStr(comment)
  v.comments = c

proc assign*(dst: var JsonValue, src: JsonValue) =
  var tmp = src
  tmp.comments = dst.comments
  dst = move(tmp)

proc jsonReset(v: var JsonValue, kind: JsonValueType) =
  if kind == jvArray:
    assign(v, JsonValue(kind: jvArray))
  else:
    assign(v, JsonValue(kind: jvObject))

func jsonAbsent(v: JsonValue): bool {.inline.} = v.kind == jvNull and v.absent

func isNull*(v: JsonValue): bool = v.kind == jvNull
func isBool*(v: JsonValue): bool = v.kind == jvBool
func isInt*(v: JsonValue): bool = v.kind == jvInt
func isUInt*(v: JsonValue): bool = v.kind == jvUInt
func isDouble*(v: JsonValue): bool = v.kind == jvReal
func isString*(v: JsonValue): bool = v.kind == jvString
func isArray*(v: JsonValue): bool = v.kind in {jvNull, jvArray}
func isObject*(v: JsonValue): bool = v.kind in {jvNull, jvObject}
func isIntegral*(v: JsonValue): bool = v.kind in {jvInt, jvUInt, jvBool}
func isNumeric*(v: JsonValue): bool = v.kind in {jvInt, jvUInt, jvBool, jvReal}

func jsonTruncInt32(d: float64): int32 =
  if d != d or d >= 2147483648.0 or d <= -2147483649.0: low(int32) else: int32(d)

func jsonTruncInt64(d: float64): int64 =
  if d != d or d >= 9223372036854775808.0 or d < -9223372036854775808.0: low(int64) else: ftoi64(d)

func asInt*(v: JsonValue, default: int32 = 0): int32 =
  case v.kind
  of jvNull: default
  of jvInt: cast[int32](uint32(cast[uint64](v.intVal) and 0xffffffff'u64))
  of jvUInt: cast[int32](uint32(v.uintVal and 0xffffffff'u64))
  of jvReal: jsonTruncInt32(v.realVal)
  of jvBool: int32(ord(v.boolVal))
  else: 0

func asUInt*(v: JsonValue, default: uint32 = 0): uint32 =
  case v.kind
  of jvNull: default
  of jvInt: uint32(cast[uint64](v.intVal) and 0xffffffff'u64)
  of jvUInt: uint32(v.uintVal and 0xffffffff'u64)
  of jvReal: uint32(cast[uint64](jsonTruncInt64(v.realVal)) and 0xffffffff'u64)
  of jvBool: uint32(ord(v.boolVal))
  else: 0

func asInt64*(v: JsonValue, default: int64 = 0): int64 =
  case v.kind
  of jvNull: default
  of jvInt: v.intVal
  of jvUInt: cast[int64](v.uintVal)
  of jvReal: int64(jsonTruncInt32(v.realVal))
  of jvBool: int64(ord(v.boolVal))
  else: 0

func asUInt64*(v: JsonValue, default: uint64 = 0): uint64 =
  case v.kind
  of jvNull: default
  of jvInt: cast[uint64](v.intVal)
  of jvUInt: v.uintVal
  of jvReal: cast[uint64](jsonTruncInt64(v.realVal)) and 0xffffffff'u64
  of jvBool: uint64(ord(v.boolVal))
  else: 0

func asLargestInt*(v: JsonValue): int64 = asInt64(v, 0)
func asLargestUInt*(v: JsonValue): uint64 = asUInt64(v, 0)

func asDouble*(v: JsonValue, default: float64 = 0): float64 =
  case v.kind
  of jvNull: default
  of jvInt: float64(v.intVal)
  of jvUInt: float64(v.uintVal)
  of jvReal: v.realVal
  of jvBool: (if v.boolVal: 1.0 else: 0.0)
  else: 0.0

func asFloat*(v: JsonValue, default: float32 = 0): float32 =
  case v.kind
  of jvNull: default
  of jvInt: float32(v.intVal)
  of jvUInt: float32(v.uintVal)
  of jvReal: float32(v.realVal)
  of jvBool: (if v.boolVal: 1'f32 else: 0'f32)
  else: 0'f32

func asBool*(v: JsonValue, default: bool = false): bool =
  case v.kind
  of jvNull: default
  of jvInt: v.intVal != 0
  of jvUInt: v.uintVal != 0
  of jvReal: zfNe(v.realVal, 0.0)
  of jvString: v.strVal.len != 0
  of jvBool: v.boolVal
  of jvArray: v.elems.len != 0
  of jvObject: v.keys.len != 0

func asString*(v: JsonValue, default: string = ""): string =
  case v.kind
  of jvNull: default
  of jvString: v.strVal
  of jvBool: (if v.boolVal: "true" else: "false")
  else: ""

func asCString*(v: JsonValue): string =
  if v.kind == jvString: v.strVal else: ""

func isConvertibleTo*(v: JsonValue, other: JsonValueType): bool =
  case v.kind
  of jvNull: true
  of jvInt:
    case other
    of jvNull: v.intVal == 0
    of jvUInt: v.intVal >= 0
    of jvInt, jvReal, jvString, jvBool: true
    else: false
  of jvUInt:
    case other
    of jvNull: v.uintVal == 0
    of jvInt: v.uintVal <= 0x7fffffff'u64
    of jvUInt, jvReal, jvString, jvBool: true
    else: false
  of jvReal:
    case other
    of jvNull: v.realVal == 0.0
    of jvInt: v.realVal >= -2147483648.0 and v.realVal <= 2147483647.0
    of jvUInt: v.realVal >= 0.0 and v.realVal <= 4294967295.0
    of jvReal, jvString, jvBool: true
    else: false
  of jvString: other == jvString or (other == jvNull and v.strVal.len == 0)
  of jvBool:
    case other
    of jvNull: not v.boolVal
    of jvInt, jvUInt, jvReal, jvString, jvBool: true
    else: false
  of jvArray: other == jvArray or (other == jvNull and v.elems.len == 0)
  of jvObject: other == jvObject or (other == jvNull and v.keys.len == 0)

func size*(v: JsonValue): int32 =
  case v.kind
  of jvArray: int32(v.elems.len)
  of jvObject: int32(v.keys.len)
  else: 0

func empty*(v: JsonValue): bool =
  v.kind in {jvNull, jvArray, jvObject} and v.size == 0

func jsonFindKey(v: JsonValue, key: string): (bool, int) =
  if '\0' in key:
    return jsonFindKey(v, jsonCStr(key))
  var lo = 0
  var hi = v.keys.len
  while lo < hi:
    let mid = (lo + hi) shr 1
    if v.keys[mid] < key: lo = mid + 1 else: hi = mid
  (lo < v.keys.len and v.keys[lo] == key, lo)

func isMember*(v: JsonValue, key: string): bool =
  v.kind == jvObject and jsonFindKey(v, key)[0]

proc `[]`*(v: JsonValue, key: string): lent JsonValue =
  if v.kind == jvObject:
    let (found, i) = jsonFindKey(v, key)
    if found:
      return v.vals[i]
  jsonNullValue

proc `[]`*(v: JsonValue, index: int): lent JsonValue =
  if v.kind == jvArray and index >= 0 and index < v.elems.len and not jsonAbsent(v.elems[index]):
    return v.elems[index]
  jsonNullValue

proc cget*(v: JsonValue, key: string): lent JsonValue = v[key]

proc cget*(v: JsonValue, index: int): lent JsonValue = v[index]

proc mget*(v: var JsonValue, key: string): var JsonValue =
  if v.kind != jvObject:
    jsonReset(v, jvObject)
  let (found, i) = jsonFindKey(v, key)
  if not found:
    v.keys.insert(jsonCStr(key), i)
    v.vals.insert(JsonValue(kind: jvNull), i)
  v.vals[i]

proc mget*(v: var JsonValue, index: int): var JsonValue =
  if v.kind != jvArray:
    jsonReset(v, jvArray)
  let old = v.elems.len
  if index >= old:
    v.elems.setLen(index + 1)
    for i in old ..< index:
      v.elems[i] = JsonValue(kind: jvNull, absent: true)
  elif jsonAbsent(v.elems[index]):
    v.elems[index] = JsonValue(kind: jvNull)
  v.elems[index]

proc `[]`*(v: var JsonValue, key: string): var JsonValue = mget(v, key)
proc `[]`*(v: var JsonValue, index: int): var JsonValue = mget(v, index)

proc `[]=`*(v: var JsonValue, key: string, x: JsonValue) = assign(mget(v, key), x)
proc `[]=`*(v: var JsonValue, index: int, x: JsonValue) = assign(mget(v, index), x)

func isValidIndex*(v: JsonValue, index: int): bool = index >= 0 and index < int(v.size)

func get*(v: JsonValue, key: string, default: JsonValue): JsonValue =
  if v.kind == jvObject:
    let (found, i) = jsonFindKey(v, key)
    if found:
      return v.vals[i]
  default

func get*(v: JsonValue, index: int, default: JsonValue): JsonValue =
  if v.kind == jvArray and index >= 0 and index < v.elems.len and not jsonAbsent(v.elems[index]):
    return v.elems[index]
  default

proc removeMember*(v: var JsonValue, key: string): JsonValue {.discardable.} =
  if v.kind == jvObject:
    let (found, i) = jsonFindKey(v, key)
    if found:
      result = v.vals[i]
      v.keys.delete(i)
      v.vals.delete(i)

proc append*(v: var JsonValue, x: JsonValue) =
  let n = if v.kind == jvArray: v.elems.len else: 0
  assign(mget(v, n), x)

proc clear*(v: var JsonValue) =
  case v.kind
  of jvArray: v.elems.setLen(0)
  of jvObject:
    v.keys.setLen(0)
    v.vals.setLen(0)
  else: discard

proc resize*(v: var JsonValue, newSize: int) =
  if v.kind == jvNull:
    jsonReset(v, jvArray)
  if newSize == 0:
    clear(v)
  elif v.kind == jvArray:
    let old = v.elems.len
    if newSize > old:
      discard mget(v, newSize - 1)
    elif newSize < old:
      v.elems.setLen(newSize)
      while v.elems.len > 0 and jsonAbsent(v.elems[^1]):
        v.elems.setLen(v.elems.len - 1)

func getMemberNames*(v: JsonValue): seq[string] =
  if v.kind == jvObject: v.keys else: @[]

iterator items*(v: JsonValue): lent JsonValue =
  case v.kind
  of jvArray:
    for i in 0 ..< v.elems.len:
      if not jsonAbsent(v.elems[i]):
        yield v.elems[i]
  of jvObject:
    for i in 0 ..< v.vals.len:
      yield v.vals[i]
  else: discard

iterator mitems*(v: var JsonValue): var JsonValue =
  case v.kind
  of jvArray:
    for i in 0 ..< v.elems.len:
      if not jsonAbsent(v.elems[i]):
        yield v.elems[i]
  of jvObject:
    for i in 0 ..< v.vals.len:
      yield v.vals[i]
  else: discard

iterator pairs*(v: JsonValue): (string, JsonValue) =
  if v.kind == jvObject:
    for i in 0 ..< v.keys.len:
      yield (v.keys[i], v.vals[i])

iterator jsonMembers*(v: JsonValue): (string, JsonValue) =
  case v.kind
  of jvArray:
    for i in 0 ..< v.elems.len:
      if not jsonAbsent(v.elems[i]):
        yield ("", v.elems[i])
  of jvObject:
    for i in 0 ..< v.keys.len:
      yield (v.keys[i], v.vals[i])
  else: discard

func jsonNodeIndices(v: JsonValue): seq[int] =
  for i in 0 ..< v.elems.len:
    if not jsonAbsent(v.elems[i]):
      result.add i

func `==`*(a, b: JsonValue): bool =
  if a.kind != b.kind:
    return false
  case a.kind
  of jvNull: true
  of jvInt: a.intVal == b.intVal
  of jvUInt: a.uintVal == b.uintVal
  of jvReal: a.realVal == b.realVal
  of jvString: a.strNull == b.strNull and a.strVal == b.strVal
  of jvBool: a.boolVal == b.boolVal
  of jvArray:
    let ia = jsonNodeIndices(a)
    let ib = jsonNodeIndices(b)
    if ia != ib:
      return false
    for i in ia:
      if not (a.elems[i] == b.elems[i]):
        return false
    true
  of jvObject:
    if a.keys != b.keys:
      return false
    for i in 0 ..< a.vals.len:
      if not (a.vals[i] == b.vals[i]):
        return false
    true

func `<`*(a, b: JsonValue): bool =
  if a.kind != b.kind:
    return ord(a.kind) < ord(b.kind)
  case a.kind
  of jvNull: false
  of jvInt: a.intVal < b.intVal
  of jvUInt: a.uintVal < b.uintVal
  of jvReal: a.realVal < b.realVal
  of jvString:
    if a.strNull: not b.strNull
    elif b.strNull: false
    else: a.strVal < b.strVal
  of jvBool: a.boolVal < b.boolVal
  of jvArray:

    let ia = jsonNodeIndices(a)
    let ib = jsonNodeIndices(b)
    if ia.len != ib.len:
      return ia.len < ib.len
    for n in 0 ..< ia.len:
      let (x, y) = (ia[n], ib[n])
      if x < y or (x == y and a.elems[x] < b.elems[y]):
        return true
      if y < x or b.elems[y] < a.elems[x]:
        return false
    false
  of jvObject:
    if a.keys.len != b.keys.len:
      return a.keys.len < b.keys.len
    for n in 0 ..< a.keys.len:
      if a.keys[n] < b.keys[n] or (a.keys[n] == b.keys[n] and a.vals[n] < b.vals[n]):
        return true
      if b.keys[n] < a.keys[n] or b.vals[n] < a.vals[n]:
        return false
    false

func `<=`*(a, b: JsonValue): bool = not (b < a)

func compare*(a, b: JsonValue): int32 =
  if a < b: -1
  elif b < a: 1
  else: 0

{.pop.}

{.push raises: [].}

var removedComponents*: seq[string]

proc jsonParseInt*(json: JsonValue, dest: var int32): bool =
  if not json.isNull:
    if json.isIntegral:
      dest = json.asInt(0)
      return true
    JsonUtilParseHandler.get()[].postMessage("Expected Integral Number.", jmsWarning)
  false

proc jsonParseFloat*(json: JsonValue, dest: var float32): bool =
  if not json.isNull:
    if json.isNumeric:
      dest = json.asFloat(0'f32)
      return true
    JsonUtilParseHandler.get()[].postMessage("Expected Number.", jmsWarning)
  false

proc jsonParseBool*(json: JsonValue, dest: var bool): bool =
  if not json.isNull:
    if json.isBool:
      dest = json.asBool(false)
      return true
    JsonUtilParseHandler.get()[].postMessage("Expected Boolean.", jmsWarning)
  false

proc jsonParseString*(json: JsonValue, dest: var string): bool =
  if not json.isNull:
    if json.isString:
      dest = json.asString("")
      return true
    JsonUtilParseHandler.get()[].postMessage("Expected String.", jmsWarning)
  false

proc jsonParseScoped(json: JsonValue, scope: string, dest: var int32) =
  JsonUtilParseHandler.get()[].pushScope(scope)
  discard jsonParseInt(json, dest)
  JsonUtilParseHandler.get()[].popScope()

proc jsonParseScoped(json: JsonValue, scope: string, dest: var float32) =
  JsonUtilParseHandler.get()[].pushScope(scope)
  discard jsonParseFloat(json, dest)
  JsonUtilParseHandler.get()[].popScope()

proc jsonParseBlockPos*(json: JsonValue, dest: var BlockPos): bool =
  if not json.isArray or json.size != 3:
    JsonUtilParseHandler.get()[].postMessage("Expected [ x, y, z ].", jmsWarning)
    return false
  jsonParseScoped(json[0], "x", dest.x)
  jsonParseScoped(json[1], "y", dest.y)
  jsonParseScoped(json[2], "z", dest.z)
  true

proc jsonParseVec3*(json: JsonValue, dest: var Vec3): bool =
  if not json.isNull:
    if json.isArray and json.size == 3:
      jsonParseScoped(json[0], "x", dest.x)
      jsonParseScoped(json[1], "y", dest.y)
      jsonParseScoped(json[2], "z", dest.z)
      return true
    JsonUtilParseHandler.get()[].postMessage("Expected [ x, y, z ].", jmsWarning)
  false

proc jsonObjectKeyCheck(json: JsonValue, key: string, required: bool): bool =
  if json.isNull:
    return false
  if not json.isObject:
    if required:
      JsonUtil.errorMessage("Trying to access member " & key & " of a non-Object.")
    else:
      JsonUtil.debugMessage("Trying to access optional member " & key & " of a non-Object.")
    return false
  if json.isMember(key):
    return true
  if required:
    JsonUtil.errorMessage("Object does not have member " & key & ".")
  else:
    JsonUtil.debugMessage("Object does not have optional member " & key & ".")
  false

proc jsonParseObjectKey*(json: JsonValue, key: string, dest: var float32, required: bool): bool =
  if not jsonObjectKeyCheck(json, key, required):
    return false
  JsonUtilParseHandler.get()[].pushScope(key)
  discard jsonParseFloat(json[key], dest)
  JsonUtilParseHandler.get()[].popScope()
  true

proc jsonParseObjectKey*(json: JsonValue, key: string, dest: var bool, required: bool): bool =
  if not jsonObjectKeyCheck(json, key, required):
    return false
  JsonUtilParseHandler.get()[].pushScope(key)
  discard jsonParseBool(json[key], dest)
  JsonUtilParseHandler.get()[].popScope()
  true

func jsonHexToUInt(s: string): uint32 =
  var i = 0
  while i < s.len and s[i] in {' ', '\t', '\n', '\r', '\v', '\f'}: inc i
  var neg = false
  if i < s.len and s[i] in {'+', '-'}:
    neg = s[i] == '-'
    inc i
  if i + 1 < s.len and s[i] == '0' and s[i + 1] in {'x', 'X'}: i += 2
  var v = 0'u32
  while i < s.len:
    let c = s[i]
    var d: uint32
    if c in {'0' .. '9'}: d = uint32(ord(c) - ord('0'))
    elif c in {'a' .. 'f'}: d = uint32(ord(c) - ord('a') + 10)
    elif c in {'A' .. 'F'}: d = uint32(ord(c) - ord('A') + 10)
    else: break
    v = v * 16 + d
    inc i
  if neg: 0'u32 - v else: v

proc jsonParseColor*(json: JsonValue, dest: var Color): bool =
  if json.isNull:
    return false
  const inv255 = 0.003921568859368563'f32
  if json.isArray and json.size > 2:
    var c = [255'i32, 255, 255, 255]
    let h = JsonUtilParseHandler.get()
    h[].pushScope("r")
    discard jsonParseInt(json[0], c[0])
    h[].popScope()
    h[].pushScope("g")
    discard jsonParseInt(json[1], c[1])
    h[].popScope()
    h[].pushScope("b")
    discard jsonParseInt(json[2], c[2])
    h[].popScope()
    if json.size > 3:
      h[].pushScope("a")
      discard jsonParseInt(json[3], c[3])
      h[].popScope()
    var f: array[4, float32]
    for i in 0 .. 3:
      f[i] = 1'f32
      if c[i] < 0x100:
        f[i] = float32(max(c[i], 0)) * inv255
    dest.r = f[0]
    dest.g = f[1]
    dest.b = f[2]
    dest.a = f[3]
    return true
  if json.isString:
    let s = json.asString("")
    let v = jsonHexToUInt(if s.len > 0: s[1 .. ^1] else: "")
    dest.r = float32((v shr 16) and 0xff) * inv255
    dest.g = float32((v shr 8) and 0xff) * inv255
    dest.b = float32(v and 0xff) * inv255
    dest.a = float32(v shr 24) * inv255
    return true
  JsonUtilParseHandler.get()[].postMessage("Expected [ r, g, b ] or [r, g, b, a] or \"#RRGGBB\".", jmsWarning)
  false

var definitionFilterPredicates*: HashMap[string, (string, pointer)]

type DefinitionFilterPredicate* = proc(filter: DefinitionFilter, self: Entity, other: Entity,
    params: VariantParameterList): bool {.nimcall, raises: [].}

proc setFloatData*(d: var SynchedEntityData, id: uint16, v: float32) =
  let item = d.get(id)
  if item.kind == DataItemType.Float and zfNe(DataItemFloat(item).data, v):
    DataItemFloat(item).data = v
    item.dirty = true
    if item.id < d.minDirty:
      d.minDirty = item.id
    if d.maxDirty <= item.id:
      d.maxDirty = item.id

proc markDataDirty(d: var SynchedEntityData, item: DataItem) =
  if item.id < d.minDirty:
    d.minDirty = item.id
  if d.maxDirty <= item.id:
    d.maxDirty = item.id

proc defineIntData*(d: var SynchedEntityData, id: uint16, v: int32) =
  if not d.hasData(id):
    if d.find(id) == nil:
      d.resizeToContain(id)
      let item = DataItemInt(kind: DataItemType.Int, id: id, dirty: true, data: v)
      d.items[int(id)] = item
      markDataDirty(d, item)

proc setIntData*(d: var SynchedEntityData, id: uint16, v: int32) =
  let item = d.get(id)
  if item.kind == DataItemType.Int and DataItemInt(item).data != v:
    DataItemInt(item).data = v
    item.dirty = true
    markDataDirty(d, item)

func truncInt32*(f: float32): int32 =
  if f != f or f >= 2147483648.0'f32 or f < -2147483648.0'f32: low(int32) else: ftoi(f)

proc defineInt64Data*(d: var SynchedEntityData, id: uint16, v: int64) =
  if not d.hasData(id):
    if d.find(id) == nil:
      d.resizeToContain(id)
      let item = DataItemInt64(kind: DataItemType.Int64, id: id, dirty: true, data: v)
      d.items[int(id)] = item
      markDataDirty(d, item)

proc setShortData*(d: var SynchedEntityData, id: uint16, v: int16) =
  let item = d.get(id)
  if item.kind == DataItemType.Short and DataItemShort(item).data != v:
    DataItemShort(item).data = v
    item.dirty = true
    markDataDirty(d, item)

{.pop.}
