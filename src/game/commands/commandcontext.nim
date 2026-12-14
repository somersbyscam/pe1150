import api
import game/commands/commandstypes
import game/components/componentstypes

proc construct(self: CommandContext, commandName: string, overloadName: string, version: uint8, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag) {.impl: "commandcontext_construct".} =
  self.commandName = commandName
  self.overloadName = overloadName
  self.version = version
  self.step = 0
  self.isDone = false
  self.kind = CommandContextType(0)
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.unk9c = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.origin = origin
  self.input = input.clone()
  self.output = output.clone()
  self.kind = CommandContextType(uint8(self.origin.getOriginType() == cotClientAutomation))

proc construct(self: CommandContext, commandName: string, overloadName: string, version: uint8, step: int32, isDone: bool, kind: CommandContextType, sourceId: NetworkIdentifier, origin: CommandOrigin, input: JsonValue, output: JsonValue) {.impl: "commandcontext_constructV2".} =
  self.commandName = commandName
  self.overloadName = overloadName
  self.version = version
  self.step = uint8(step and 0xff)
  self.isDone = isDone
  self.kind = kind
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.unk9c = sourceId
  self.origin = origin
  self.input = newCommandPropertyBag(input)
  self.output = newCommandPropertyBag(output)

proc setSourceId(self: CommandContext, id: NetworkIdentifier) {.impl: "commandcontext_setSourceId".} =
  self.sourceId = id
  self.origin.setSourceId(id)

proc asyncCommandStarted(self: CommandContext): bool {.impl: "commandcontext_asyncCommandStarted".} =
  var code = -1'i32
  let json = addr self.output.bag.json
  if not json[].isNull() and json[].isObject():
    let status = json[].cget("statusCode")
    if status.isInt() or status.isUInt():
      code = status.asInt(0)
  code == mcCommandRequestInitiated.getFullCode()

proc getCommandOrigin(self: CommandContext): CommandOrigin {.impl: "commandcontext_getCommandOrigin".} =
  self.origin

proc setInputTarget(self: CommandContext, name: string, id: EntityUniqueID) {.impl: "commandcontext_setInputTarget".} =
  if self.input.bag.has(name):
    self.input.bag.json.mget(name) = toJson(id.id)

proc nextStep(self: CommandContext) {.impl: "commandcontext_nextStep".} =
  self.step = self.step + 1

proc done(self: CommandContext) {.impl: "commandcontext_done".} =
  self.isDone = true
