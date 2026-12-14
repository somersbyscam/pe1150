import api

proc construct(self: WebBlock, name: string, id: int32) {.impl: "webblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x1b)))
  self.setSolid(false)
  self.renderLayer = BlockRenderLayer(6)
  self.properties = BlockProperty(0x2000000)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc entityInside(self: WebBlock, a0: BlockSource, a1: BlockPos, a2: Entity) {.impl: "webblock_entityInside".} =
  if a2.getEntityTypeId() == 0x13f:
    if Player(a2).abilities.getBool(Abilities.INSTABUILD) and Player(a2).abilities.getBool(Abilities.FLYING):
      return
  a2.makeStuckInWeb()

proc getAABB(self: WebBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "webblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  bufferAABB.set(Vec3.ZERO, Vec3.ONE)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc getResource(self: WebBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "webblock_getResource".} =
  int32(Item.mString.id)

proc destruct(self: WebBlock) {.impl: "webblock_destruct".} =
  Block_destruct(self)
