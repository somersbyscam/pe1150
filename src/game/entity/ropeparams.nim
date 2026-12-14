import api

proc construct(self: var RopeParams) {.impl: "ropeparams_construct".} =
  self.unk44 = 0
  self.startPin = default(Vec3)
  self.endPin = default(Vec3)

proc construct(self: var RopeParams, startPin: Vec3, endPin: Vec3, a2: float32) {.impl: "ropeparams_constructV2".} =
  self.startPin = startPin
  self.endPin = endPin
  self.unk44 = a2

proc leadInit(self: var RopeParams) {.impl: "ropeparams_leadInit".} =
  self.unk0 = [0.5'f32, 0.15'f32, -0.15'f32, 1.0'f32, 4.0'f32, 0.9'f32, 0.9'f32, 0.0015'f32]
  self.unk38 = 5
  self.unk40 = 10
  self.unk3c = 15
