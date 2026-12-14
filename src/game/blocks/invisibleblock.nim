import api
import game/blocks/blockstypes

proc construct(self: InvisibleBlock, name: string, id: int32, material: Material) {.impl: "invisibleblock_construct".} =
  construct(Block(self), name, id, material)
  self.setSolid(false)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc clip(self: InvisibleBlock, region: BlockSource, pos: BlockPos, a: Vec3, b: Vec3, isClipping: bool, clipData: int32): HitResult {.impl: "invisibleblock_clip".} =
  initHitResult(b)

proc destruct(self: InvisibleBlock) {.impl: "invisibleblock_destruct".} =
  Block_destruct(self)
