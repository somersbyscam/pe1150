import api

proc construct(self: var PlayerListInfo) {.impl: "playerlistinfo_construct".} =
  self.unk0 = ""
  self.unk4 = ""
  self.unk8 = ""
  self.unkc = false
  self.unkd = false

proc construct(self: var PlayerListInfo, other: PlayerListInfo) {.impl: "playerlistinfo_constructV2".} =
  self.unk0 = other.unk0
  self.unk4 = other.unk4
  self.unk8 = other.unk8
  self.unkc = other.unkc
  self.unkd = other.unkd
