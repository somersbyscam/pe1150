import api
import game/worldgen/worldgentypes

proc construct(self: PineFeature, placer: Entity) {.impl: "pinefeature_construct".} =
  construct(TreeFeature(self), placer, 1, 1, false)

proc place(self: PineFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "pinefeature_place".} =
  let r0 = random.genrand_int32() mod 5
  let height = cast[int32](r0) + 7
  let r1 = random.genrand_int32()
  let bare = cast[int32](r0 + 4) - cast[int32](r1 and 1)
  var maxRad = 0'i32
  let span = cast[uint32]((height - bare) + 1)
  if span != 0:
    maxRad = cast[int32](random.genrand_int32() mod span)
  let y = pos.y
  if y < 1:
    return false
  if not (y + height < int32(region.maxHeight)):
    return false
  let leaves = Block.mLeaves.blockId.value
  for yy in y .. y + cast[int32](r0 or 8):
    let rr = if yy - y < bare: 0'i32 else: maxRad + 1
    for xx in pos.x - rr .. pos.x + rr:
      for zz in pos.z - rr .. pos.z + rr:
        if not (yy < int32(region.maxHeight)):
          return false
        let id = region.getBlockID(BlockPos(x: xx, y: yy, z: zz)).value
        if not (id == 0 or id == leaves):
          return false
  let below = region.getBlockID(BlockPos(x: pos.x, y: y - 1, z: pos.z)).value
  if not (below == Block.mGrass.blockId.value or below == Block.mDirt.blockId.value):
    return false
  if not (pos.y < (-8 - cast[int32](r0)) + int32(region.maxHeight)):
    return false
  let crown = height - cast[int32](r1 and 1)
  discard self.placeBlock(region, BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), FullBlock(id: Block.mDirt.blockId, data: 0))
  var yy = height + pos.y
  var rad = 0'i32
  while yy != crown - 4 + pos.y:
    for xx in pos.x - rad .. pos.x + rad:
      for zz in pos.z - rad .. pos.z + rad:
        if abs(xx - pos.x) == rad and rad >= 1 and abs(zz - pos.z) == rad:
          continue
        let q = BlockPos(x: xx, y: yy, z: zz)
        if not Block.mSolid[region.getBlockID(q).value]:
          discard self.placeBlock(region, q, FullBlock(id: Block.mLeaves.blockId, data: 1))
    if rad < 1 or yy != pos.y + crown - 2:
      if rad <= maxRad: rad = rad + 1
    else:
      rad = rad - 1
    yy = yy - 1
  var i = 0'i32
  while true:
    let q = BlockPos(x: pos.x, y: pos.y + i, z: pos.z)
    let id = region.getBlockID(q).value
    if id == 0 or id == leaves:
      discard self.placeBlock(region, q, FullBlock(id: Block.mLog.blockId, data: 1))
    let more = i < cast[int32](r0 + 5)
    i = i + 1
    if not more: break
  true

proc destruct(self: PineFeature) {.impl: "pinefeature_destruct".} =
  discard
