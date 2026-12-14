import api

proc construct(self: var DeferredSound) {.impl: "deferredsound_construct".} =
  self.name = ""
  self.position = Vec3()

proc construct(self: var DeferredSound, name: string, position: Vec3, a2: float32, a3: float32) {.impl: "deferredsound_constructV2".} =
  self.name = name
  self.position = position
  self.unk10 = a2
  self.unk14 = a3
