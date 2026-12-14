import api

proc `==`(self: LightTextureData, other: LightTextureData): bool {.impl: "lighttexturedata_operator".} =
  const eps = 0.01'f32
  if abs(other.unk0[2] - self.unk0[2]) + abs(other.unk0[0] - self.unk0[0]) + abs(other.unk0[1] - self.unk0[1]) >= eps:
    return false
  if abs(self.unk18 - other.unk18) >= eps:
    return false
  if self.unk10 != other.unk10 or zfNe(self.unk14, other.unk14):
    return false
  if abs(self.unk1c - other.unk1c) >= eps:
    return false
  if self.unk20 != other.unk20:
    return false
  if self.unk20 and zfNe(self.unk24, other.unk24):
    return false
  self.unk28 == other.unk28 and self.unk2c == other.unk2c
