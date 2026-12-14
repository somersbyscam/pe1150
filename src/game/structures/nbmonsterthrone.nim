import api, structurestypes
proc createPiece(T: typedesc[NBMonsterThrone], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbmonsterthrone_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -2, 0, 0, 7, 8, 9, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBMonsterThrone()
      r2.genDepth = genDepth
      r2.hasPlacedMobSpawner = false
      r2.orientation = direction
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: NBMonsterThrone) {.impl: "nbmonsterthrone_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.hasPlacedMobSpawner = false

proc construct(self: NBMonsterThrone, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbmonsterthrone_constructV2".} =
  self.genDepth = genDepth
  self.hasPlacedMobSpawner = false
  self.orientation = direction
  self.boundingBox = box

proc postProcess(self: NBMonsterThrone, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbmonsterthrone_postProcess".} =
  self.generateBox(region, box, 0, 2, 0, 6, 7, 7, airBlock, airBlock, false)
  self.generateBox(region, box, 1, 0, 0, 5, 1, 7, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 2, 1, 5, 2, 7, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 3, 2, 5, 3, 7, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 4, 3, 5, 4, 7, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 2, 0, 1, 4, 2, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 5, 2, 0, 5, 4, 2, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 5, 2, 1, 5, 3, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 5, 5, 2, 5, 5, 3, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 5, 3, 0, 5, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 6, 5, 3, 6, 5, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 5, 8, 5, 5, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mNetherFence), 0), 1, 6, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherFence), 0), 5, 6, 3, box)
  self.generateBox(region, box, 0, 6, 3, 0, 6, 8, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 6, 6, 3, 6, 6, 8, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 1, 6, 8, 5, 7, 8, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 2, 8, 8, 4, 8, 8, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  if not self.hasPlacedMobSpawner:
    let r1 = self.getWorldX(3, 5)
    let r2 = self.getWorldY(5)
    let r3 = self.getWorldZ(3, 5)
    if r1 >= box.x0:
      if r1 <= box.x1:
        if r3 >= box.z0:
          if r3 <= box.z1:
            if r2 >= box.y0:
              if r2 <= box.y1:
                self.hasPlacedMobSpawner = true
                discard region.setBlockAndData(BlockPos(x: r1, y: r2, z: r3), bid(mMobSpawner), 0, 2, nil)
                let r4 = region.getBlockEntity(BlockPos(x: r1, y: r2, z: r3))
                if r4 != nil:
                  let r5 = MobSpawnerBlockEntity(r4).getSpawner()
                  r5.setEntityId(EntityType(2859))
  for i in 0'i32 .. 6'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 3, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 4, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 5, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 6, box)
  return NetherBridgePiece_postProcess(self, region, random, box)

proc addAdditionalSaveData(self: NBMonsterThrone, tag: CompoundTag) {.impl: "nbmonsterthrone_addAdditionalSaveData".} =
  tag.putBoolean("Mob", self.hasPlacedMobSpawner)

proc readAdditionalSaveData(self: NBMonsterThrone, tag: CompoundTag) {.impl: "nbmonsterthrone_readAdditionalSaveData".} =
  self.hasPlacedMobSpawner = tag.getBoolean("Mob")

proc destruct(self: NBMonsterThrone) {.impl: "nbmonsterthrone_destruct".} =
  discard

proc getType(self: NBMonsterThrone): StructurePieceType {.impl: "nbmonsterthrone_getType".} =
  sptNBMonsterThrone
