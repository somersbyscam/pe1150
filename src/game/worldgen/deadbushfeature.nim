import api
import game/worldgen/worldgentypes

proc place(self: DeadBushFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "deadbushfeature_place".} =
  var base = pos
  if Block.mDeadBush.blockId.value != 0:
    var mat: Material = nil
    while true:
      if (mat != nil and not mat.isType(MaterialType(0)) and not mat.isType(MaterialType(7))) or base.y < 1:
        break
      mat = region.getMaterial(base)

      base.y = base.y - 1
  for i in 0 ..< 4:
    let p = scatter8(random, base)
    if region.isEmptyBlock(p) and Block.mDeadBush.canSurvive(region, p):
      discard self.setBlockAndData(region, p, FullBlock(id: Block.mDeadBush.blockId, data: 0))
  true

proc isFree(self: DeadBushFeature, material: Material): bool {.impl: "deadbushfeature_isFree".} =
  material.isType(MaterialType(0)) or material.isType(MaterialType(7))

proc destruct(self: DeadBushFeature) {.impl: "deadbushfeature_destruct".} =
  discard
