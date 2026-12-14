import api
import game/worldgen/worldgentypes

proc place(self: FossilFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "fossilfeature_place".} =
  let r0 = random.genrand_int32()
  let r1 = random.genrand_int32()
  let manager = region.getLevel2().getStructureManager()
  let idx = int(r1 and 7)
  let bones = manager[].getOrCreate(FossilFeature.STRUCTURE_LOCATION_FOSSIL[idx])
  let coal = manager[].getOrCreate(FossilFeature.STRUCTURE_LOCATION_FOSSIL_COAL[idx])
  var cp: ChunkPos
  construct(cp, pos)
  let chunk = region.getChunk(cp)
  let lo = chunk.getMin()
  let hi = chunk.getMax()
  let box = BoundingBox(x0: lo.x, y0: lo.y, z0: lo.z, x1: hi.x, y1: hi.y, z1: hi.z)
  var settings = initStructureSettings(Mirror(0), Rotation(r0 and 3), false, Block.mAir, box)
  let size = bones.getSize(Rotation(r0 and 3))
  var ox = 0'u32
  if cast[uint32](0x10 - size.x) != 0:
    ox = random.genrand_int32() mod cast[uint32](0x10 - size.x)
  var oz = 0'u32
  if cast[uint32](0x10 - size.z) != 0:
    oz = random.genrand_int32() mod cast[uint32](0x10 - size.z)
  var lowest = int32(region.getDimension2().height)
  for i in 0'i32 ..< size.x:
    for j in 0'i32 ..< size.z:
      let h = int32(cast[int16](cast[uint16](cast[uint32](region.getAboveTopSolidBlock(pos.x + i, pos.z + j, false, false)) and 0xffff'u32)))
      if h < lowest:
        lowest = h
  let r = random.genrand_int32()
  var y = (lowest - 0xf) - cast[int32](r mod 10)
  if not (9 < y):
    y = 10
  let p = BlockPos(x: cast[int32](ox) + pos.x, y: y + pos.y, z: cast[int32](oz) + pos.z)
  settings.setIntegrity(0.9'f32)
  bones.placeInWorldChunk(region, p, settings)
  settings.setIntegrity(0.1'f32)
  coal.placeInWorldChunk(region, p, settings)
  true

proc destruct(self: FossilFeature) {.impl: "fossilfeature_destruct".} =
  discard
