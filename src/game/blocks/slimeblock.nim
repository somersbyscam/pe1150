import api

proc construct(self: SlimeBlock, name: string, id: int32, a2: Material) {.impl: "slimeblock_construct".} =
  construct(HalfTransparentBlock(self), name, id, a2, false)
  self.properties = BlockProperty(int32(self.properties) or 0x1c0000)
  self.friction = 0.8'f32
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32
  self.renderLayer = BlockRenderLayer(1)
  self.setSolid(true)

proc onFallOn(self: SlimeBlock, a0: BlockSource, a1: BlockPos, a2: Entity, a3: float32) {.impl: "slimeblock_onFallOn".} =
  if not a2.isSneaking():
    a2.fallDistance = 0'f32
  Block_onFallOn(self, a0, a1, a2, 0'f32)

proc onStepOn(self: SlimeBlock, a0: Entity, a1: BlockPos) {.impl: "slimeblock_onStepOn".} =
  if not (abs(a0.velocity.y) >= 0.1'f32):
    if not a0.isSneaking():
      let k = abs(a0.velocity.y) * 0.2'f32 + 0.4'f32
      a0.velocity.x = a0.velocity.x * k
      a0.velocity.z = k * a0.velocity.z
  Block_onStepOn(self, a0, a1)

proc updateEntityAfterFallOn(self: SlimeBlock, a0: Entity) {.impl: "slimeblock_updateEntityAfterFallOn".} =
  if not a0.isSneaking():
    if a0.velocity.y < 0'f32:
      a0.velocity.y = -a0.velocity.y
      a0.onBounceStarted(initBlockPos(a0.getPos()), FullBlock(id: self.blockId, data: 0))
  else:
    Block_updateEntityAfterFallOn(self, a0)

proc getExtraRenderLayers(self: SlimeBlock): int32 {.impl: "slimeblock_getExtraRenderLayers".} =
  8

proc destruct(self: SlimeBlock) {.impl: "slimeblock_destruct".} =
  Block_destruct(self)
