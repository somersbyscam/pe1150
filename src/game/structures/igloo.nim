import api, structurestypes
import game/entity/entitytypes

proc construct(self: Igloo, x: int32, z: int32) {.impl: "igloo_construct".} =
  self.heightPosition = -1
  self.depth = 8
  self.orientation = 0
  self.genDepth = 0
  self.width = 7
  self.height = 5
  self.boundingBox.x0 = x
  self.boundingBox.y0 = 64
  self.boundingBox.z0 = z
  self.boundingBox.x1 = x + 6
  self.boundingBox.y1 = 68
  self.boundingBox.z1 = z + 7
  construct(self.settings)
  self.labPos = BlockPos()
  self.villagerPos = Vec3()
  self.zombieVillagerPos = Vec3()

proc spawnMarked(region: BlockSource, at: Vec3, box: BoundingBox, entityType: EntityType, initEvent: string) =
  let p = initBlockPos(at)
  if box.x0 <= p.x and p.x <= box.x1 and box.z0 <= p.z and p.z <= box.z1 and box.y0 <= p.y and p.y <= box.y1:
    let ident = initEntityDefinitionIdentifier("minecraft", GlobalScope.entityTypeToString(entityType, EntityTypeNamespaceRules(0)), initEvent)
    let half = 0.5'f32
    let made = EntityFactory.createSpawnedEntity(ident, nil, Vec3(x: at.x + half, y: at.y, z: half + at.z), Vec2.ZERO)
    let added = region.getLevel2().addEntity(region, made)
    if not added.isNil:
      added.setPersistent()

proc postProcessMobsAt(self: Igloo, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "igloo_postProcessMobsAt".} =
  spawnMarked(region, self.villagerPos, box, EntityType(0x30f), "minecraft:villager")
  spawnMarked(region, self.zombieVillagerPos, box, EntityType(0x30b2c), "minecraft:zombie_villager")

proc postProcess(self: Igloo, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "igloo_postProcess".} =
  if not self.updateAverageGroundHeight(region, box, -1):
    return false
  let top = region.getAboveTopSolidBlock(self.boundingBox.x0, self.boundingBox.z0, false, false)
  let origin = BlockPos(x: self.boundingBox.x0, y: int32(cast[int16](top and 0xffff)) - 1, z: self.boundingBox.z0)
  let rotations = [rotNone, rot90, rot180, rot270]
  let manager = region.getLevel2().getStructureManager()
  let rotation = rotations[int(random.genrand_int32() mod 4'u32)]
  var settings: StructureSettings
  construct(settings, Mirror(0), rotation, true, asBlock(Block.mAnvil), self.boundingBox)
  self.settings = settings
  if float64(random.genrand_int32()) * 2.3283064365386963e-10 >= 0.5:
    let top = manager[].getOrCreate(Igloo.STRUCTURE_LOCATION_IGLOO_TRAPDOOR)
    top.placeInWorldChunk(region, origin, self.settings)
    let ladder = manager[].getOrCreate(Igloo.STRUCTURE_LOCATION_LADDER)
    let lab = manager[].getOrCreate(Igloo.STRUCTURE_LOCATION_LABORATORY)
    let count = cast[int32]((random.genrand_int32() and 7'u32) + 4'u32)
    var y = -1'i32
    for i in 0'i32 ..< count:
      let off = top.calculateConnectedPosition(self.settings, BlockPos(x: 3, y: y, z: 5), self.settings, BlockPos(x: 1, y: 2, z: 1))
      ladder.placeInWorldChunk(region, BlockPos(x: origin.x + off.x, y: origin.y + off.y, z: origin.z + off.z), self.settings)
      y -= 3
    let off = top.calculateConnectedPosition(self.settings, BlockPos(x: 3, y: not (count * 3), z: 5), self.settings, BlockPos(x: 3, y: 5, z: 7))
    self.labPos = BlockPos(x: origin.x + off.x, y: origin.y + off.y, z: origin.z + off.z)
    lab.placeInWorldChunk(region, self.labPos, self.settings)
    let markers = lab.getMarkers(self.labPos, self.settings)
    for pos, name in pairs(markers):
      if name == "Villager":
        self.villagerPos = initVec3(pos)
        discard region.setBlock(pos, bid(mAir), 3)
      elif name == "Zombie Villager":
        self.zombieVillagerPos = initVec3(pos)
        discard region.setBlock(pos, bid(mAir), 3)
      elif name == "chest":
        discard region.setBlock(pos, bid(mAir), 3)
        let be = region.getBlockEntity(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
        if be != nil and be.isType(BlockEntityType(2)):
          UtilLootTableUtils.fillChest(region.getLevel2(), ChestBlockEntity(be).container, random, "loot_tables/chests/igloo_chest.json")
  else:
    let top = manager[].getOrCreate(Igloo.STRUCTURE_LOCATION_IGLOO_NO_TRAPDOOR)
    top.placeInWorldChunk(region, origin, self.settings)
  true

proc destruct(self: Igloo) {.impl: "igloo_destruct".} =
  discard

proc getType(self: Igloo): StructurePieceType {.impl: "igloo_getType".} =
  sptIgloo
