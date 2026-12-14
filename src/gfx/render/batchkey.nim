import api

proc construct(self: var BatchKey, a0: int32, a1: float32, color: Color, texture: ResourceLocation, clippingState: BatchClippingState, a5: string) {.impl: "batchkey_construct".} =
  self.batchType = UIBatchType(0)
  self.unk4 = 0
  self.unk8 = a0
  self.unkc = a1
  self.color = color
  self.clippingState = clippingState
  self.unk34 = a5
  self.textures[0] = texture
  self.textures[1] = ResourceLocation()

proc construct(self: var BatchKey, a0: int32, a1: float32, clippingState: BatchClippingState) {.impl: "batchkey_constructV2".} =
  self.batchType = UIBatchType(0)
  self.unk4 = 0
  self.unk8 = a0
  self.unkc = a1
  self.color = Color()
  self.clippingState = clippingState
  self.unk34 = ""
  self.textures[0] = ResourceLocation()
  self.textures[1] = ResourceLocation()

proc construct(self: var BatchKey, batchType: UIBatchType, a1: int32, a2: int32, texture0: ResourceLocation, texture1: ResourceLocation, a5: string, clippingState: BatchClippingState) {.impl: "batchkey_constructV3".} =
  self.batchType = batchType
  self.unk4 = a1
  self.unk8 = a2
  self.unkc = 1.0
  self.color = Color()
  self.clippingState = clippingState
  self.unk34 = a5
  self.textures[0] = texture0
  self.textures[1] = texture1

proc `==`(self: BatchKey, other: BatchKey): bool {.impl: "batchkey_operator".} =
  if int32(self.batchType) != int32(other.batchType) or self.unk4 != other.unk4 or self.unk8 != other.unk8 or
      fne(self.unkc, other.unkc):
    return false
  if fne(other.color.r, self.color.r) or fne(other.color.g, self.color.g) or fne(other.color.b, self.color.b) or
      fne(other.color.a, self.color.a):
    return false
  if self.clippingState.enabled != other.clippingState.enabled:
    return false
  if self.clippingState.enabled:
    if fne(self.clippingState.unk0, other.clippingState.unk0) or fne(self.clippingState.unk4, other.clippingState.unk4) or
        fne(self.clippingState.unk8, other.clippingState.unk8) or fne(self.clippingState.unkc, other.clippingState.unkc):
      return false
  self.unk34 == other.unk34 and self.textures[0].path == other.textures[0].path and
    int32(self.textures[0].fileSystem) == int32(other.textures[0].fileSystem) and
    self.textures[1].path == other.textures[1].path and int32(self.textures[1].fileSystem) == int32(other.textures[1].fileSystem)

proc construct(self: var BatchKey, other: BatchKey) {.impl: "batchkey_constructV4".} =
  self = other
