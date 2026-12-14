import std/strutils
import api
import game/components/componentstypes

proc bagMember(bag: CommandPropertyBag, name: string, found: var bool): JsonValue =
  let json = bag.bag.json
  found = not json.isNull() and json.isObject()
  if found:
    result = json[name]

proc bagBlockPos(bag: CommandPropertyBag, name: string): (int32, int32, int32) =
  var found = false
  let value = bagMember(bag, name, found)
  if found and value.isObject() and value["x"].isNumeric() and value["y"].isNumeric() and value["z"].isNumeric():
    result = (value["x"].asInt(0), value["y"].asInt(0), value["z"].asInt(0))

proc bagVec3(bag: CommandPropertyBag, name: string): (float32, float32, float32) =
  var found = false
  let value = bagMember(bag, name, found)
  if found and value.isObject() and value["x"].isNumeric() and value["y"].isNumeric() and value["z"].isNumeric():
    result = (value["x"].asFloat(0), value["y"].asFloat(0), value["z"].asFloat(0))

proc construct(self: CommandResultFormatter, overload: CommandOverload) {.impl: "commandresultformatter_construct".} =
  self.overload = overload

proc getBagValueString(self: CommandResultFormatter, bag: CommandPropertyBag, param: CommandParameter): string {.impl: "commandresultformatter_getBagValueString".} =
  var found = false
  case param.kind
  of cptFloat, cptRotation:
    var value = 0'f32
    let member = bagMember(bag, param.name, found)
    if found and member.isNumeric():
      value = member.asFloat(0)
    result = Util.format("%.5f", [fmtArg(float64(value))])
  of cptInt:
    var value = 0'i32
    let member = bagMember(bag, param.name, found)
    if found and (member.isInt() or member.isUInt()):
      value = member.asInt(0)
    result = Util.format("%d", [fmtArg(value)])
  of cptString:
    let member = bagMember(bag, param.name, found)
    if found and member.isString():
      result = member.asString("")
  of cptBlockPos:
    let (x, y, z) = bagBlockPos(bag, param.name)
    result = Util.format("%d, %d, %d", [fmtArg(x), fmtArg(y), fmtArg(z)])
  of cptTarget:
    result = "Target - NOT IMPLEMENTED"
  of cptBool:
    result = "false"
    let member = bagMember(bag, param.name, found)
    if found and member.isBool() and member.asBool(false):
      result = "true"
  of cptResultList:
    let member = bagMember(bag, param.name, found)
    if found and member.isArray():
      for item in member:
        if result.len != 0:
          result.add(", ")
        result.add(item.asString(""))
  of cptVec3:

    let (x, y, _) = bagVec3(bag, param.name)
    let xb = cast[uint64](float64(x))
    let yb = cast[uint64](float64(y))
    result = Util.format("%d, %d, %d", [fmtArg(cast[int32](uint32(xb and 0xffffffff'u64))), fmtArg(cast[int32](uint32(xb shr 32))), fmtArg(cast[int32](uint32(yb and 0xffffffff'u64)))])
  of cptComponents:
    result = "Components - NOT IMPLEMENTED"
  else:
    result = "Unknown Value"

proc getLocStringParameters(self: CommandResultFormatter, bag: CommandPropertyBag, param: CommandParameter): seq[string] {.impl: "commandresultformatter_getLocStringParameters".} =
  if param.kind == cptVec3:
    let (x, y, z) = bagVec3(bag, param.name)
    result = @[Util.toString(x), Util.toString(y), Util.toString(z)]
  elif param.kind == cptBlockPos:
    let (x, y, z) = bagBlockPos(bag, param.name)
    result = @[$x, $y, $z]
  else:
    result = @[self.getBagValueString(bag, param)]

proc destruct(self: CommandResultFormatter) {.impl: "commandresultformatter_destruct".} =
  discard
