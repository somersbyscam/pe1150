import api

proc construct(self: var PingedCompatibleServer) {.impl: "pingedcompatibleserver_construct".} =
  self.unk0 = ""
  self.unk4 = ""
  self.unk10 = ""
  construct(self.address)

  self.guid = 0xffffffffffffffff'u64
  self.systemIndex = 0xffff'u16

proc construct(self: var PingedCompatibleServer, other: PingedCompatibleServer) {.impl: "pingedcompatibleserver_constructV2".} =
  self = other
