import api

proc destroyBlocks(T: typedesc[GlobalScope], level: Level, box: var AABB, region: BlockSource, margin: int32) {.impl: "blockdestruction_destroyBlocks".} =
  if not level.getGameRules().getBool(GameRules.MOB_GRIEFING):
    return
  var x = ftoi(box.min.x) -% margin
  if x > ftoi(box.max.x) +% margin:
    return
  var destroyed = false
  while true:
    var z = ftoi(box.min.z) -% margin
    if z <= ftoi(box.max.z) +% margin:
      while true:
        if ftoi(box.min.y) -% margin <= ftoi(box.max.y) +% margin:
          var y = ftoi(box.min.y) -% margin -% 1
          while true:
            y = y +% 1
            let pos = BlockPos(x: x, y: y, z: z)
            let full = region.getBlockAndData(pos)
            let blk = full.getBlock()
            if not blk.getMaterial().isType(MaterialType(0)):
              if WitherBoss.canDestroy(blk):
                let removed = region.removeBlock(pos)
                destroyed = destroyed or removed
                blk.spawnResources(region, pos, int32(full.data), 1.0'f32, 0)
            if not (y < ftoi(box.max.y) +% margin):
              break
        let more = z < ftoi(box.max.z) +% margin
        z = z +% 1
        if not more:
          break
    let more = x < ftoi(box.max.x) +% margin
    x = x +% 1
    if not more:
      break
  if destroyed:
    region.getLevel2().broadcastSoundEvent(region, LevelSoundEvent(0x34), box.getCenter(), -1,
      EntityType(0x10b34), false, false)
