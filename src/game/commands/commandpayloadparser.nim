import api
import game/commands/commandstypes
import game/components/componentstypes
import core/util/jsontext

proc parseHeader(T: typedesc[CommandPayloadParser], json: JsonValue, name: var string, version: var uint8, overloadName: var string): MCRESULT {.impl: "commandpayloadparser_parseHeader".} =
  name = json[CommandPayloadParser.CommandNameKey].asString("")
  if name.len != 0:
    version = uint8(json[CommandPayloadParser.CommandVersionKey].asUInt(0) and 0xff)
    if version == 0:
      return mcMustSpecifyVersion
    overloadName = json[CommandPayloadParser.CommandOverloadKey].asString("")
    if overloadName.len != 0:
      return mcSuccess
  mcFailedToParseCommand

proc parseParameters(T: typedesc[CommandPayloadParser], origin: CommandOrigin, json: JsonValue, parameters: seq[CommandParameter], bag: CommandPropertyBag): MCRESULT {.impl: "commandpayloadparser_parseParameters".} =
  let input = json[CommandPayloadParser.CommandParametersKey]
  var count = 0'i32
  for param in parameters:
    let name = param.name
    if not input.isMember(name):
      if not param.optional:
        return mcFailedToParseCommand
      continue
    let value = input[name]
    var ok = false
    var target = false
    case uint32(param.kind)
    of 0:
      if not value.isDouble():
        return mcFailedToParseCommand
      bag.bag.json.mget(name) = toJson(float64(value.asFloat(0'f32)))
      ok = true
    of 1:
      if not value.isIntegral():
        return mcFailedToParseCommand
      bag.bag.json.mget(name) = toJson(value.asInt(0))
      ok = true
    of 2, 3, 4:
      if not value.isString():
        return mcFailedToParseCommand
      bag.bag.json.mget(name) = toJson(value.asString(""))
      ok = true
    of 5:
      if not value.isObject():
        return mcFailedToParseCommand
      var pos = initRelativeBlockPos()
      if CommandPayloadParser.parseBlockPos(value, pos).isSuccess():
        ok = true
        bag.set(name, pos)
    of 6:
      target = true
    of 7:
      if not value.isBool():
        return mcFailedToParseCommand
      bag.bag.json.mget(name) = toJson(value.asBool(false))
      ok = true
    of 8:
      if not value.isObject():
        return mcFailedToParseCommand
      var rotation = RelativeRotation(rotation: 0'f32, relative: false)
      if CommandPayloadParser.parseRotation(value, rotation).isSuccess():
        ok = true
        bag.set(name, rotation)
    of 10:
      if value.isObject():
        var vec = Vec3()
        if CommandPayloadParser.parseVec3(value, vec).isSuccess():
          ok = true
          bag.set(name, vec)

      target = true
    of 11:
      if not value.isString():
        return mcFailedToParseCommand
      var parsed = jsonNull()
      var reader = initJsonReader(jsonFeaturesStrictMode())
      ok = reader.parse(value.asString(""), parsed, false)
      if ok:
        bag.set(name, parsed)
    else:
      return mcFailedToParseCommand
    if target and value.isObject():
      var selector = jsonNull()
      if CommandTarget.parse(origin.getLevel(), param.targetData.unk1 != 0, value, selector).isSuccess():
        bag.set(name, selector)
        ok = true
    if not ok:
      return mcFailedToParseCommand
    inc count
  if count < input.size():
    return mcFailedToParseCommand
  mcSuccess

proc parseBlockPos(T: typedesc[CommandPayloadParser], json: JsonValue, pos: var RelativeBlockPos): MCRESULT {.impl: "commandpayloadparser_parseBlockPos".} =
  if json.isMember("x") and json.isMember("y") and json.isMember("z"):
    var value = initRelativeBlockPos()
    if json["x"].isNumeric() and json["y"].isNumeric() and json["z"].isNumeric():
      value = jsonToRelativeBlockPos(json)
    pos = value
    return mcSuccess
  mcFailedToParseCommand

proc parseVec3(T: typedesc[CommandPayloadParser], json: JsonValue, pos: var Vec3): MCRESULT {.impl: "commandpayloadparser_parseVec3".} =
  if json.isMember("x") and json.isMember("y") and json.isMember("z"):
    var x, y, z = 0'f32
    if json["x"].isNumeric() and json["y"].isNumeric() and json["z"].isNumeric():
      x = json["x"].asFloat(0)
      y = json["y"].asFloat(0)
      z = json["z"].asFloat(0)
    pos.x = x
    pos.y = y
    pos.z = z
    return mcSuccess
  mcFailedToParseCommand

proc parseRotation(T: typedesc[CommandPayloadParser], json: JsonValue, rotation: var RelativeRotation): MCRESULT {.impl: "commandpayloadparser_parseRotation".} =
  if json.isMember("rotation"):
    rotation = jsonToRelativeRotation(json)
    return mcSuccess
  mcFailedToParseCommand

proc validateParameters(T: typedesc[CommandPayloadParser], bag: CommandPropertyBag, overload: CommandOverload, validator: proc (a0: string, a1: string): bool {.closure, raises: [].}): MCRESULT {.impl: "commandpayloadparser_validateParameters".} =
  let json = bag.bag.json
  var count = 0'u32
  for param in overload.getInputParameters():
    if not bag.bag.has(param.name):
      if not param.optional:
        return mcInvalidCommandCall
      continue
    if json.isNull() or not json.isObject():
      return mcInvalidCommandCall
    let value = json[param.name]
    case uint32(param.kind)
    of 0:
      if not value.isNumeric():
        return mcInvalidCommandCall
    of 1:
      if not (value.isInt() or value.isUInt()):
        return mcInvalidCommandCall
    of 2, 4:
      if not value.isString():
        return mcInvalidCommandCall
    of 3:
      if not value.isString():
        return mcInvalidCommandCall
      if validator == nil:
        raiseAssert "bad function call"
      if not validator(param.unkc, value.asString("")):
        return mcInvalidCommandCall
    of 5, 10:
      if not (value.isObject() and value["x"].isNumeric() and value["y"].isNumeric() and value["z"].isNumeric()):
        return mcInvalidCommandCall
    of 6, 11:
      discard
    of 7:
      if not value.isBool():
        return mcInvalidCommandCall
    of 8:
      if not (value.isObject() and value["rotation"].isNumeric()):
        return mcInvalidCommandCall
    else:
      return mcInvalidCommandCall
    inc count
  if count < uint32(bag.bag.memberCount()):
    return mcInvalidCommandCall
  mcSuccess
