import api
import game/components/componentstypes

proc bagBool*(bag: UIPropertyBag, name: string): bool =
  if isNull(bag.bag.json) or not isObject(bag.bag.json):
    return false
  let item = bag.bag.json.cget(name)
  if not isBool(item):
    return false
  asBool(item, false)

proc bagInt*(bag: UIPropertyBag, name: string, default: int32 = 0'i32): int32 =
  if isNull(bag.bag.json) or not isObject(bag.bag.json):
    return default
  let item = bag.bag.json.cget(name)
  if not isInt(item) and not isUInt(item):
    return default
  asInt(item, 0'i32)

proc bagFloat*(bag: UIPropertyBag, name: string, default: float32 = 0'f32): float32 =
  if isNull(bag.bag.json) or not isObject(bag.bag.json):
    return default
  let item = bag.bag.json.cget(name)
  if not isNumeric(item):
    return default
  asFloat(item, 0'f32)

proc bagString*(bag: UIPropertyBag, name: string): string =
  if isNull(bag.bag.json) or not isObject(bag.bag.json):
    return Util.EMPTY_STRING
  let item = bag.bag.json.cget(name)
  if not isString(item):
    return Util.EMPTY_STRING
  asString(item, "")
