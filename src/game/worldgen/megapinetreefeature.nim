import gamemath
import api
import game/worldgen/worldgentypes

proc construct(self: MegaPineTreeFeature, placer: Entity, isSpruce: bool) {.impl: "megapinetreefeature_construct".} =
  construct(MegaTreeFeature(self), placer, 13, 15, 1, 1)
  self.isSpruce = isSpruce

proc place(self: MegaPineTreeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "megapinetreefeature_place".} =
  let h = self.calcTreeHeigth(random)
  if not self.prepareTree(region, pos, h):
    return false
  let r = random.genrand_int32()
  var crown = 3'i32
  if self.isSpruce:
    crown = self.getBaseHeight()
  crown = crown + cast[int32](r mod 5)
  var yy = (pos.y + h) - crown
  let full = float32(crown)
  var prev = 0'i32
  var k = crown
  while k != -1:
    let rr = ftoi(floor((float32(k) / full) * 3.5'f32))
    let extra = if 0 < k and rr == prev and (yy and 1) == 0: 1'i32 else: 0'i32
    self.placeDoubleTrunkLeaves(region, BlockPos(x: pos.x, y: yy, z: pos.z), extra + rr)
    yy = yy + 1
    k = k - 1
    prev = rr
  let log = FullBlock(id: Block.mLog.blockId, data: cast[uint8](MegaTreeFeature(self).getTrunkType()))
  for i in 0'i32 ..< h:
    template trunk(dx, dz: int32) =
      let q = BlockPos(x: pos.x + dx, y: pos.y + i, z: pos.z + dz)
      if self.isFree(region.getMaterial(q)):
        discard self.setBlockAndData(region, q, log)
    trunk(0, 0)
    if i < h - 1:
      trunk(1, 0)
      trunk(1, 1)
      trunk(0, 1)
  true

proc createCrown(self: MegaPineTreeFeature, region: BlockSource, pos: BlockPos, a2: int32, random: var Random) {.impl: "megapinetreefeature_createCrown".} =
  let r = random.genrand_int32()
  var crown = 3'i32
  if self.isSpruce:
    crown = self.getBaseHeight()
  crown = crown + cast[int32](r mod 5)
  var prev = 0'i32
  for off in -crown .. 0'i32:
    let l = -off
    let rr = ftoi(floor((float32(l) / float32(crown)) * 3.5'f32)) + a2
    let yy = pos.y + off
    let extra = if 0 < l and rr == prev and (yy and 1) == 0: 1'i32 else: 0'i32
    self.placeDoubleTrunkLeaves(region, BlockPos(x: pos.x, y: yy, z: pos.z), extra + rr)
    prev = rr

proc postPlaceTree(self: MegaPineTreeFeature, region: BlockSource, random: var Random, pos: BlockPos) {.impl: "megapinetreefeature_postPlaceTree".} =
  self.placePodzolCircle(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z - 1))
  self.placePodzolCircle(region, BlockPos(x: pos.x + 2, y: pos.y, z: pos.z - 1))
  self.placePodzolCircle(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z + 2))
  self.placePodzolCircle(region, BlockPos(x: pos.x + 2, y: pos.y, z: pos.z + 2))
  for i in 0 ..< 5:
    let r = random.genrand_int32()
    let a = cast[int32](r and 7)
    let b = cast[int32]((r and 0x3f) shr 3)
    if b == 7 or a == 0 or a == 7 or b == 0:
      self.placePodzolCircle(region, BlockPos(x: (a - 3) + pos.x, y: pos.y, z: (b - 3) + pos.z))

proc placePodzolCircle(self: MegaPineTreeFeature, region: BlockSource, pos: BlockPos) {.impl: "megapinetreefeature_placePodzolCircle".} =
  for dx in -2'i32 .. 2'i32:
    if abs(dx) == 2:
      for dz in -1'i32 .. 1'i32:
        self.placePodzolAt(region, BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + dz))
    else:
      for dz in -2'i32 .. 2'i32:
        self.placePodzolAt(region, BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + dz))

proc placePodzolAt(self: MegaPineTreeFeature, region: BlockSource, pos: BlockPos) {.impl: "megapinetreefeature_placePodzolAt".} =
  var dy = 2'i32
  while true:
    let p = BlockPos(x: pos.x, y: pos.y + dy, z: pos.z)
    let b = region.getBlock(p)
    if b.isType(Block.mGrass) or b.isType(Block.mDirt) or b.isType(Block.mPodzol):
      discard self.setBlockAndData(region, p, FullBlock(id: Block.mPodzol.blockId, data: 0))
      return
    let air = b.isType(Block.mAir)
    if dy < 0 and air:
      return
    dy = dy - 1
    if dy == -4:
      return

proc destruct(self: MegaPineTreeFeature) {.impl: "megapinetreefeature_destruct".} =
  discard
