import api

proc assign(self: var CommandOriginData, other: CommandOriginData): CommandOriginData {.impl: "commandorigindata_assign".} =
  if other.origin != nil:
    self.origin = new CommandOriginData
    self.origin[] = initCommandOriginData(other.origin[])
  if other.outputReceiver != nil:
    self.outputReceiver = new CommandOriginData
    self.outputReceiver[] = initCommandOriginData(other.outputReceiver[])
  self.kind = other.kind
  self.requestId = other.requestId
  self.unk18 = other.unk18
  self.entityId = other.entityId
  self

proc construct(self: var CommandOriginData) {.impl: "commandorigindata_construct".} =
  self.requestId = ""
  self.origin = nil
  self.outputReceiver = nil

proc construct(self: var CommandOriginData, other: CommandOriginData) {.impl: "commandorigindata_constructV2".} =
  self.requestId = ""
  self.origin = nil
  self.outputReceiver = nil
  self.kind = other.kind
  self.requestId = other.requestId
  case self.kind
  of cotPlayer, cotDevConsole, cotAutomationPlayer, cotEntity:
    self.entityId = other.entityId
  of cotVirtual:
    self.origin = new CommandOriginData
    self.origin[] = initCommandOriginData(other.origin[])
    self.outputReceiver = new CommandOriginData
    self.outputReceiver[] = initCommandOriginData(other.outputReceiver[])
    self.entityId = other.entityId
    self.unk18 = other.unk18
  else:
    discard

proc destruct(self: var CommandOriginData) {.impl: "commandorigindata_destruct".} =
  self.outputReceiver = nil
  self.origin = nil
