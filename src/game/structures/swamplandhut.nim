import api, structurestypes

proc construct(self: SwamplandHut, x: int32, z: int32) {.impl: "swamplandhut_construct".} =
  self.heightPosition = -1
  self.depth = 9
  self.orientation = 0
  self.genDepth = 0
  self.width = 7
  self.height = 7
  self.boundingBox = BoundingBox(x0: x, y0: 64, z0: z, x1: x + 6, y1: 70, z1: z + 8)
  self.spawnedWitch = false

proc addAdditionalSaveData(self: SwamplandHut, tag: CompoundTag) {.impl: "swamplandhut_addAdditionalSaveData".} =
  ScatteredFeaturePiece_addAdditionalSaveData(self, tag)
  tag.putBoolean("Witch", self.spawnedWitch)

proc readAdditionalSaveData(self: SwamplandHut, tag: CompoundTag) {.impl: "swamplandhut_readAdditionalSaveData".} =
  ScatteredFeaturePiece_readAdditionalSaveData(self, tag)
  self.spawnedWitch = tag.getBoolean("Witch")

proc placeCauldron(self: SwamplandHut, region: BlockSource, random: var Random, a2: int32, a3: int32, a4: int32, box: BoundingBox) {.impl: "swamplandhut_placeCauldron".} =
  let pos = self.getWorldPos(a2, a3, a4)
  if not box.isInside(pos.x, pos.y, pos.z):
    return
  if region.getBlock(pos).isType(asBlock(Block.mCauldron)):
    return
  let maxFill = i32at(CauldronBlock.MAX_FILL_LEVEL, 0)
  var fill = 2'u8
  if maxFill != 2:
    fill = uint8(random.genrand_int32() mod cast[uint32](maxFill - 2)) + 2
  discard region.setBlockAndData(pos, makeFullBlock(bid(mCauldron), fill), 4, nil)
  let be = region.getBlockEntity(pos)
  let roll = random.genrand_int32() mod 100
  var potion = potionIdOf(Potion.Healing)
  if roll < 10:
    potion = potionIdOf(Potion.WaterBreathing)
  elif roll < 15:
    potion = potionIdOf(Potion.FireResistance)
  elif roll < 30:
    potion = potionIdOf(Potion.Swiftness)
  elif roll < 40:
    potion = potionIdOf(Potion.Slowness)
  elif roll < 65:
    potion = potionIdOf(Potion.Poison)
  elif roll <= 74:
    potion = potionIdOf(Potion.Weakness)
  CauldronBlockEntity(be).potionId = potion
  be.setChanged()

proc postProcess(self: SwamplandHut, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "swamplandhut_postProcess".} =
  var cVar5: bool
  var uVar11: bool
  var uVar6, uVar7, uVar8, uVar9: uint8
  cVar5 = self.updateAverageGroundHeight(region, box, 1)
  if not cVar5:
    uVar11 = false
  else:
    self.generateBox(region, box, 0, 2, 0, 6, 3, 8, bid(mAir), 0, bid(mAir), 0, true)
    self.generateBox(region, box, 1, 1, 1, 5, 1, 7, bid(mWoodPlanks), 1, bid(mWoodPlanks), 1, false)
    self.generateBox(region, box, 1, 5, 2, 5, 5, 7, bid(mWoodPlanks), 1, bid(mWoodPlanks), 1, false)
    self.generateBox(region, box, 2, 1, 0, 4, 1, 0, bid(mWoodPlanks), 1, bid(mWoodPlanks), 1, false)
    self.generateBox(region, box, 2, 2, 2, 3, 4, 2, bid(mWoodPlanks), 1, bid(mWoodPlanks), 1, false)
    self.generateBox(region, box, 1, 2, 3, 1, 4, 6, bid(mWoodPlanks), 1, bid(mWoodPlanks), 1, false)
    self.generateBox(region, box, 5, 2, 3, 5, 4, 6, bid(mWoodPlanks), 1, bid(mWoodPlanks), 1, false)
    self.generateBox(region, box, 2, 2, 7, 4, 4, 7, bid(mWoodPlanks), 1, bid(mWoodPlanks), 1, false)
    self.generateBox(region, box, 1, 0, 2, 1, 4, 2, bid(mLog), 0, bid(mLog), 0, false)
    self.generateBox(region, box, 5, 0, 2, 5, 4, 2, bid(mLog), 0, bid(mLog), 0, false)
    self.generateBox(region, box, 1, 0, 7, 1, 4, 7, bid(mLog), 0, bid(mLog), 0, false)
    self.generateBox(region, box, 5, 0, 7, 5, 4, 7, bid(mLog), 0, bid(mLog), 0, false)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 2, 3, 2, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 3, 3, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mAir), 0), 1, 3, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mAir), 0), 5, 3, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mAir), 0), 5, 3, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mFlowerPot), 0), 1, 3, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 1), 4, 4, 2, box)
    let potPos = self.getWorldPos(1, 3, 5)
    let pot = region.getBlockEntity(potPos)
    if pot != nil:
      if pot.getType() == BlockEntityType(7):
        FlowerPotBlockEntity(pot).setPlantItem(asBlock(Block.mRedMushroom), 0)
    self.placeBlock(region, makeFullBlock(bid(mWorkBench), 0), 3, 2, 6, box)
    placeCauldron(self, region, random, 4, 2, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 1, 2, 1, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 5, 2, 1, box)
    uVar6 = uint8(self.getOrientationData(asBlock(Block.mOakStairs), 3))
    uVar7 = uint8(self.getOrientationData(asBlock(Block.mOakStairs), 1))
    uVar8 = uint8(self.getOrientationData(asBlock(Block.mOakStairs), 0))
    uVar9 = uint8(self.getOrientationData(asBlock(Block.mOakStairs), 2))
    self.generateBox(region, box, 0, 5, 1, 6, 5, 1, bid(mSpruceStairs), uint8(uVar6), bid(mSpruceStairs), uint8(uVar6), false)
    self.generateBox(region, box, 0, 5, 2, 0, 5, 7, bid(mSpruceStairs), uint8(uVar8), bid(mSpruceStairs), uint8(uVar8), false)
    self.generateBox(region, box, 6, 5, 2, 6, 5, 7, bid(mSpruceStairs), uint8(uVar7), bid(mSpruceStairs), uint8(uVar7), false)
    self.generateBox(region, box, 0, 5, 8, 6, 5, 8, bid(mSpruceStairs), uint8(uVar9), bid(mSpruceStairs), uint8(uVar9), false)
    self.fillColumnDown(region, makeFullBlock(bid(mLog), 0), 1, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mLog), 0), 5, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mLog), 0), 1, -1, 7, box)
    self.fillColumnDown(region, makeFullBlock(bid(mLog), 0), 5, -1, 7, box)
    uVar11 = true
  return uVar11

proc postProcessMobsAt(self: SwamplandHut, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "swamplandhut_postProcessMobsAt".} =
  if self.spawnedWitch:
    return
  let x = self.getWorldX(2, 5)
  let y = self.getWorldY(2)
  let z = self.getWorldZ(2, 5)
  self.spawnedWitch = true
  let spawner = region.getLevel2().getSpawner()
  let identifier = initEntityDefinitionIdentifier(GlobalScope.entityTypeToString(EntityType(0xb2d), EntityTypeNamespaceRules(1)))
  var off: BlockPos
  construct(off, Vec3(x: 0.5'f32, y: 0'f32, z: 0.5'f32))
  var pos: Vec3
  construct(pos, BlockPos(x: x +% off.x, y: y +% off.y, z: z +% off.z))
  let mob = spawner[].spawnMob(region, identifier, nil, pos, false, true, false)
  if mob != nil:
    mob.setPersistent()

proc destruct(self: SwamplandHut) {.impl: "swamplandhut_destruct".} =
  discard

proc getType(self: SwamplandHut): StructurePieceType {.impl: "swamplandhut_getType".} =
  sptSwamplandHut
