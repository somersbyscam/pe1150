import api
import game/components/componentstypes

proc construct(self: CommandPropertyBag) {.impl: "commandpropertybag_construct".} =
  self.bag.construct()

proc construct(self: CommandPropertyBag, json: JsonValue) {.impl: "commandpropertybag_constructV2".} =
  self.bag.construct(json)

proc clone(self: CommandPropertyBag): CommandPropertyBag {.impl: "commandpropertybag_clone".} =
  result = CommandPropertyBag()
  result.bag.construct(self.bag.json)

proc set(self: CommandPropertyBag, name: string, value: JsonValue) {.impl: "commandpropertybag_set".} =
  self.bag.json.mget(name) = value

proc set(self: CommandPropertyBag, name: string, pos: BlockPos) {.impl: "commandpropertybag_setV2".} =
  template slot: untyped = self.bag.json.mget(name)
  slot().mget("x") = toJson(pos.x)
  slot().mget("y") = toJson(pos.y)
  slot().mget("z") = toJson(pos.z)

proc set(self: CommandPropertyBag, name: string, pos: RelativeBlockPos) {.impl: "commandpropertybag_setV3".} =
  template slot: untyped = self.bag.json.mget(name)
  let raw = pos.getRawBlockPos()
  slot().mget("x") = toJson(raw.x)
  slot().mget("y") = toJson(raw.y)
  slot().mget("z") = toJson(raw.z)
  slot().mget("xrelative") = toJson(pos.relativeX)
  slot().mget("yrelative") = toJson(pos.relativeY)
  slot().mget("zrelative") = toJson(pos.relativeZ)

proc set(self: CommandPropertyBag, name: string, rotation: RelativeRotation) {.impl: "commandpropertybag_setV4".} =
  template slot: untyped = self.bag.json.mget(name)
  slot().mget("rotation") = toJson(rotation.rotation)
  slot().mget("relative") = toJson(rotation.relative)

proc set(self: CommandPropertyBag, name: string, value: Vec3) {.impl: "commandpropertybag_setV5".} =
  template slot: untyped = self.bag.json.mget(name)
  slot().mget("x") = toJson(value.x)
  slot().mget("y") = toJson(value.y)
  slot().mget("z") = toJson(value.z)

proc addToResultList(self: CommandPropertyBag, name: string, value: string) {.impl: "commandpropertybag_addToResultList".} =
  if self.bag.json.mget(name).isArray():
    self.bag.json.mget(name).append(toJson(value))

proc destruct(self: CommandPropertyBag) {.impl: "commandpropertybag_destruct".} =
  discard
