import api

proc destruct(self: var NameAction) {.impl: "nameaction_destruct".} =
  destruct(self.filter)
  self.unk10 = ""
  self.unkc = ""
  self.names = @[]

proc construct(self: var NameAction) {.impl: "nameaction_construct".} =
  self.names = @[]
  self.unkc = ""
  self.unk10 = ""
  self.filter = DefinitionFilter()
  self.filter.environment.every.unk4 = 1.0'f32
  self.filter.environment.every.unk8 = 0x1000000
  self.filter.environment.any.unk4 = 1.0'f32
  self.filter.environment.any.unk8 = 0x1000000
