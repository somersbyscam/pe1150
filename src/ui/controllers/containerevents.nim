import std/parseutils
import api
import game/components/componentstypes

template lookupContainerName*(e: ContainerEnumName): string = ContainerModel.ContainerEnumNameMap[e]

proc makeAutoPlaceItem*(itemName: string): AutoPlaceItem {.raises: [].} = AutoPlaceItem(name: itemName, unk4: false)

proc toggleFlag9*(data: ToggleChangeEventData): bool {.raises: [].} =
  data.unk9

proc toggleBag*(data: ToggleChangeEventData): UIPropertyBag {.raises: [].} =
  cast[UIPropertyBag](data.properties)

proc always*(): bool {.raises: [].} = true

proc alwaysAt*(index: int32): bool {.raises: [].} = true

proc bagString*(bag: UIPropertyBag, name: string, default: string = ""): string {.raises: [].} =
  result = default
  if not bag.bag.json.isNull():
    if bag.bag.json.isObject():
      if bag.bag.json.cget(name).isString():
        result = bag.bag.json.cget(name).asString("")

proc bagInt*(bag: UIPropertyBag, name: string, default: int32): int32 {.raises: [].} =
  result = default
  if not bag.bag.json.isNull():
    if bag.bag.json.isObject():
      if bag.bag.json.cget(name).isInt() or bag.bag.json.cget(name).isUInt():
        result = bag.bag.json.cget(name).asInt(0)

proc bagBool*(bag: UIPropertyBag, name: string, default: bool): bool {.raises: [].} =
  result = default
  if not bag.bag.json.isNull():
    if bag.bag.json.isObject():
      if bag.bag.json.cget(name).isBool():
        result = bag.bag.json.cget(name).asBool(false)

proc bagTextEditValue*(bag: UIPropertyBag): string {.raises: [].} =
  bagString(bag, bagString(bag, "#property_field", ""), "")

func cStrtol0*(s: string): int32 =
  var i = 0
  while i < s.len and s[i] in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i
  var neg = false
  if i < s.len and s[i] in {'+', '-'}:
    neg = s[i] == '-'
    inc i
  var base = 10'i64
  if i + 1 < s.len and s[i] == '0' and s[i + 1] in {'x', 'X'}:
    base = 16
    i += 2
  elif i < s.len and s[i] == '0':
    base = 8
  let limit = if neg: 2147483648'i64 else: 2147483647'i64
  var acc = 0'i64
  var over = false
  while i < s.len:
    let c = s[i]
    var digit: int64
    if c in {'0' .. '9'}: digit = int64(ord(c) - ord('0'))
    elif c in {'a' .. 'z'}: digit = int64(ord(c) - ord('a') + 10)
    elif c in {'A' .. 'Z'}: digit = int64(ord(c) - ord('A') + 10)
    else: break
    if digit >= base:
      break
    if not over:
      acc = acc * base + digit
      if acc > limit:
        over = true
    inc i
  if over:
    acc = limit
  if neg:
    acc = -acc
  int32(acc)

func ucomEq*(a, b: float32): bool =
  not (a < b or a > b)

func stepIndexOf*(values: seq[int32], value: int32): int32 =
  for i in 0 ..< values.len:
    if values[i] == value:
      return int32(i)
  -1

proc axisText*(pos: BlockPos, axis: int32): string {.raises: [].} =
  if axis == 2: $pos.z elif axis == 1: $pos.y else: $pos.x

proc withAxis*(pos: BlockPos, axis: int32, value: int32): BlockPos {.raises: [].} =
  result = pos
  if axis == 2: result.z = value
  elif axis == 1: result.y = value
  else: result.x = value
