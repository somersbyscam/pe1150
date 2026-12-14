import api

proc tick(self: var VrComfortMove, a0: Vec3, a1: Vec3, a2: bool) {.impl: "vrcomfortmove_tick".} =
  const stepHeights = [-0.42'f32, -0.3332'f32, -0.248136'f32, -0.164773'f32, -0.083078'f32,
    -0.003016'f32, 0.075444'f32, 0.152335'f32, 0.227688'f32]
  const stepOffsets = [0'f32, -0.26'f32, -0.46'f32, -0.58'f32, -0.633'f32, -0.615'f32, -0.515'f32, -0.348'f32, -0.105'f32]
  var target = a1
  if self.enabled and not a2:
    var step = -1
    for i, height in stepHeights:
      if not (abs(height + a0.y) >= 0.001'f32):
        step = i
        break
    if step >= 0:
      let offset = stepOffsets[step]
      self.unk2c = offset
      target.y = offset + target.y
    elif 0.001'f32 < abs(self.unk2c):
      let offset = self.unk2c * 0.66'f32
      self.unk2c = offset
      target.y = target.y + offset
      if not (abs(offset) >= 0.01'f32):
        self.unk2c = 0'f32
  self.unk0 = clamp(self.unk0, 1'i32, 14'i32)
  let previous = self.tickIndex
  let tick = previous + 1
  self.tickIndex = tick
  self.unk30[int(tick and 0xf)] = a0
  self.unkf0[int(tick and 0xf)] = target
  let last = self.unk30[int(previous and 0xf)]
  if not (float64(abs(a0.z)) + float64(abs(a0.x)) > 0.009999999776482582'f64) or
      0.009999999776482582'f64 <= float64(abs(last.x)) + float64(abs(last.z)):
    if cast[int32](tick) < self.unk0 +% self.unk1c:
      return
    self.unkc = self.unk1c
    self.unk10 = self.unk20
  else:
    self.unkc = cast[int32](tick) -% self.unk0
    self.unk10 = self.unkf0[int((tick - cast[uint32](self.unk0)) and 0xf)]
  self.unk1c = cast[int32](tick)
  self.unk20 = target

proc getRenderPosition(self: var VrComfortMove, alpha: float32, position: Vec3, a2: bool, a3: bool): Vec3 {.impl: "vrcomfortmove_getRenderPosition".} =
  if a2:
    if self.unk1c <= self.unkc:
      return self.unk20
    let time = float32(cast[int32](self.tickIndex) -% self.unk0) + alpha
    if float32(self.unk1c) < time:
      return self.unk20
    if not (float32(self.unkc) <= time):
      return self.unk10
  result = position
  if self.enabled and a3:
    result.y = alpha * self.unkf0[int(self.tickIndex and 0xf)].y +
      (1'f32 - alpha) * self.unkf0[int((self.tickIndex + 0xf) and 0xf)].y
