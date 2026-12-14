import api, structurestypes

proc createPiece(T: typedesc[SHPortalRoom], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "shportalroom_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -4, -1, 0, 11, 8, 16, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = SHPortalRoom()
      r2.genDepth = genDepth
      r2.entryDoor = StrongholdPieceSmallDoorType(0)
      r2.orientation = direction
      r2.boundingBox = r1
      r2.hasPlacedMobSpawner = false
      return r2
  return nil

proc construct(self: SHPortalRoom) {.impl: "shportalroom_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)

proc construct(self: SHPortalRoom, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "shportalroom_constructV2".} =
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.orientation = direction
  self.boundingBox = box
  self.hasPlacedMobSpawner = false

proc postProcess(self: SHPortalRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "shportalroom_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 10, 7, 15, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateSmallDoor(region, random, box, StrongholdPieceSmallDoorType(2), 4, 1, 0)
  self.generateBox(region, box, 1, 6, 1, 1, 6, 14, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 9, 6, 1, 9, 6, 14, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 2, 6, 1, 8, 6, 2, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 2, 6, 14, 8, 6, 14, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 1, 1, 1, 2, 1, 4, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 8, 1, 1, 9, 1, 4, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 1, 1, 1, 1, 1, 3, makeFullBlock(bid(mStillLava), 0), makeFullBlock(bid(mStillLava), 0), false)
  self.generateBox(region, box, 9, 1, 1, 9, 1, 3, makeFullBlock(bid(mStillLava), 0), makeFullBlock(bid(mStillLava), 0), false)
  self.generateBox(region, box, 3, 1, 8, 7, 1, 12, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 4, 1, 9, 6, 1, 11, makeFullBlock(bid(mStillLava), 0), makeFullBlock(bid(mStillLava), 0), false)
  var i = 3'i32
  while true:
    self.generateBox(region, box, 0, 3, i, 0, 4, i, makeFullBlock(bid(mIronFence), 0), makeFullBlock(bid(mIronFence), 0), false)
    self.generateBox(region, box, 10, 3, i, 10, 4, i, makeFullBlock(bid(mIronFence), 0), makeFullBlock(bid(mIronFence), 0), false)
    if (i + 2) >= 14:
      break
    i = (i + 2)
  self.generateBox(region, box, 2, 3, 15, 2, 4, 15, makeFullBlock(bid(mIronFence), 0), makeFullBlock(bid(mIronFence), 0), false)
  self.generateBox(region, box, 4, 3, 15, 4, 4, 15, makeFullBlock(bid(mIronFence), 0), makeFullBlock(bid(mIronFence), 0), false)
  self.generateBox(region, box, 6, 3, 15, 6, 4, 15, makeFullBlock(bid(mIronFence), 0), makeFullBlock(bid(mIronFence), 0), false)
  self.generateBox(region, box, 8, 3, 15, 8, 4, 15, makeFullBlock(bid(mIronFence), 0), makeFullBlock(bid(mIronFence), 0), false)
  let r1 = self.getOrientationData(Block.mStoneBrickStairs, 3)
  self.generateBox(region, box, 4, 1, 5, 6, 1, 7, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 4, 2, 6, 6, 2, 7, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 4, 3, 7, 6, 3, 7, false, random, StrongholdPiece.smoothStoneSelector)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrickStairs), lo8(r1)), 4, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrickStairs), lo8(r1)), 4, 2, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrickStairs), lo8(r1)), 4, 3, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrickStairs), lo8(r1)), 5, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrickStairs), lo8(r1)), 5, 2, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrickStairs), lo8(r1)), 5, 3, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrickStairs), lo8(r1)), 6, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrickStairs), lo8(r1)), 6, 2, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrickStairs), lo8(r1)), 6, 3, 6, box)
  let o = self.orientation
  var d0 = 2'i32
  var d1 = 0'i32
  var d2 = 3'i32
  var d3 = 1'i32
  if cast[uint32](o) < 4'u32:
    d0 = o
    d1 = [2'i32, 3, 0, 1][o]
    d2 = [3'i32, 0, 3, 0][o]
    d3 = [1'i32, 2, 1, 2][o]
  var eyes: array[12, bool]
  var all = true
  for k in 0 ..< 12:
    eyes[k] = random.nextFloat() > 0.9'f32
    all = all and eyes[k]
  template frame(k: int, dir: int32, x, z: int32) =
    self.placeBlock(region, makeFullBlock(bid(mEndPortalFrame), lo8((if eyes[k]: 4'i32 else: 0) or dir)), x, 3, z, box)
  frame(0, d0, 4, 8)
  frame(1, d0, 5, 8)
  frame(2, d0, 6, 8)
  frame(3, d1, 4, 12)
  frame(4, d1, 5, 12)
  frame(5, d1, 6, 12)
  frame(6, d2, 3, 9)
  frame(7, d2, 3, 10)
  frame(8, d2, 3, 11)
  frame(9, d3, 7, 9)
  frame(10, d3, 7, 10)
  frame(11, d3, 7, 11)
  if all:
    self.placeBlock(region, makeFullBlock(bid(mEndPortal), 0), 4, 3, 9, box)
    self.placeBlock(region, makeFullBlock(bid(mEndPortal), 0), 5, 3, 9, box)
    self.placeBlock(region, makeFullBlock(bid(mEndPortal), 0), 6, 3, 9, box)
    self.placeBlock(region, makeFullBlock(bid(mEndPortal), 0), 4, 3, 10, box)
    self.placeBlock(region, makeFullBlock(bid(mEndPortal), 0), 5, 3, 10, box)
    self.placeBlock(region, makeFullBlock(bid(mEndPortal), 0), 6, 3, 10, box)
    self.placeBlock(region, makeFullBlock(bid(mEndPortal), 0), 4, 3, 11, box)
    self.placeBlock(region, makeFullBlock(bid(mEndPortal), 0), 5, 3, 11, box)
    self.placeBlock(region, makeFullBlock(bid(mEndPortal), 0), 6, 3, 11, box)
  if not self.hasPlacedMobSpawner:
    let r2 = self.getWorldY(3)
    let r3 = self.getWorldX(5, 6)
    let r4 = self.getWorldZ(5, 6)
    if box.x0 <= r3:
      if box.x1 >= r3:
        if box.z0 <= r4:
          if box.z1 >= r4:
            if box.y0 <= r2:
              if box.y1 >= r2:
                self.hasPlacedMobSpawner = true
                discard region.setBlockAndData(r3, r2, r4, makeFullBlock(bid(mMobSpawner), 0), 4)
                let r5 = region.getBlockEntity(r3, r2, r4)
                if r5 != nil:
                  let r6 = MobSpawnerBlockEntity(r5).getSpawner()
                  r6.setEntityId(EntityType(264999))
  true

proc addAdditionalSaveData(self: SHPortalRoom, tag: CompoundTag) {.impl: "shportalroom_addAdditionalSaveData".} =
  StrongholdPiece_addAdditionalSaveData(self, tag)
  tag.putBoolean("Mob", self.hasPlacedMobSpawner)

proc readAdditionalSaveData(self: SHPortalRoom, tag: CompoundTag) {.impl: "shportalroom_readAdditionalSaveData".} =
  StrongholdPiece_readAdditionalSaveData(self, tag)
  self.hasPlacedMobSpawner = tag.getBoolean("Mob")

proc addChildren(self: SHPortalRoom, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "shportalroom_addChildren".} =
  if start != nil:
    SHStartPiece(start).portalRoom = self

proc destruct(self: SHPortalRoom) {.impl: "shportalroom_destruct".} =
  discard

proc getType(self: SHPortalRoom): StructurePieceType {.impl: "shportalroom_getType".} =
  sptSHPortalRoom
