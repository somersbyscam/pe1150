import api

proc construct(self: SnowBlock, name: string, id: int32) {.impl: "snowblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x15)))
  self.properties = BlockProperty(int32(self.properties) or 0x82000)
  self.unk24 = 0.45'f32

proc getResource(self: SnowBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "snowblock_getResource".} =
  int32(Item.mSnowBall.id)

proc getResourceCount(self: SnowBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "snowblock_getResourceCount".} =
  4

proc getCollisionShape(self: SnowBlock, a0: var AABB, a1: BlockSource, a2: BlockPos, a3: Entity): bool {.impl: "snowblock_getCollisionShape".} =
  a0.set(float32(a2.x), float32(a2.y), float32(a2.z), float32(a2.x) + 1'f32, float32(a2.y) + 1'f32, 1'f32 + float32(a2.z))
  true

proc calcGroundFriction(self: SnowBlock, a0: Mob, a1: BlockPos): float32 {.impl: "snowblock_calcGroundFriction".} =
  0.6'f32

proc destruct(self: SnowBlock) {.impl: "snowblock_destruct".} =
  Block_destruct(self)

proc waterSpreadCausesSpawn(self: SnowBlock): bool {.impl: "snowblock_waterSpreadCausesSpawn".} =
  false
