import api
import worldcorehelpers

proc construct(self: TheEndDimension, level: Level) {.impl: "theenddimension_construct".} =
  let level {.cursor.} = level
  construct(Dimension(self), level, DimensionId.TheEnd, 0x100)
  self.dragonFight = nil
  self.gatewayChunkSources = initHashMap[BlockPos, EndGatewayChunkSource](10)
  self.seaLevel = 0x3f
  var biomes: ThreadLocal_BiomeSource
  construct(biomes, proc (): BiomeSource {.closure, raises: [].} =
    let seed = level.getSeed()
    newFixedBiomeSource(seed, Biome.sky.id))
  assign(self.biomes, biomes)
  destruct(biomes)
  let monsters = MobSpawnInfo.categoryID(EntityType(0xb00))
  self.surfacePopCap[monsters] = self.surfacePopCap[monsters] + 60.0'f32

proc dropDragonFight(self: TheEndDimension) =
  if not self.dragonFight.isNil:
    reset(self.dragonFight[])
    dealloc(self.dragonFight)
  self.dragonFight = nil

proc destruct(self: TheEndDimension) {.impl: "theenddimension_destruct".} =
  self.gatewayChunkSources.clear()
  self.dropDragonFight()
  Dimension_destruct(self)

proc init(self: TheEndDimension) {.impl: "theenddimension_init".} =
  Dimension_init(self)
  self.defaultBrightness.sky = Brightness.MIN
  if not self.getLevel().getSavedData().load(self.savedData, "TheEnd"):
    self.dropDragonFight()
    self.dragonFight = create(EndDragonFight)
    construct(self.dragonFight[], self.blockSource)
    self.getLevel().getSavedData().set("TheEnd", self.savedData)

proc getDefaultBiome(self: TheEndDimension): int32 {.impl: "theenddimension_getDefaultBiome".} =
  Biome.sky.id

proc tick(self: TheEndDimension) {.impl: "theenddimension_tick".} =
  if not self.dragonFight.isNil:
    self.dragonFight[].tick()

proc isNaturalDimension(self: TheEndDimension): bool {.impl: "theenddimension_isNaturalDimension".} =
  false

proc isValidSpawn(self: TheEndDimension, x: int32, z: int32): bool {.impl: "theenddimension_isValidSpawn".} =
  false

proc getFogColor(self: TheEndDimension, a: float32): Color {.impl: "theenddimension_getFogColor".} =
  Color(r: 0.044290666'f32, g: 0.03277509'f32, b: 0.04871973'f32, a: 0.15'f32)

proc isFoggyAt(self: TheEndDimension, x: int32, z: int32): bool {.impl: "theenddimension_isFoggyAt".} =
  false

proc getCloudHeight(self: TheEndDimension): float32 {.impl: "theenddimension_getCloudHeight".} =
  8.0'f32

proc isDay(self: TheEndDimension): bool {.impl: "theenddimension_isDay".} =
  false

proc mayRespawn(self: TheEndDimension): bool {.impl: "theenddimension_mayRespawn".} =
  false

proc hasGround(self: TheEndDimension): bool {.impl: "theenddimension_hasGround".} =
  false

proc getSpawnPos(self: TheEndDimension): BlockPos {.impl: "theenddimension_getSpawnPos".} =
  BlockPos(x: 100, y: self.getSpawnYPosition(), z: 0)

proc getSpawnYPosition(self: TheEndDimension): int32 {.impl: "theenddimension_getSpawnYPosition".} =
  0x32

proc getName(self: TheEndDimension): string {.impl: "theenddimension_getName".} =
  "TheEnd"

proc translatePosAcrossDimension(self: TheEndDimension, pos: Vec3, fromId: DimensionId): Vec3 {.impl: "theenddimension_translatePosAcrossDimension".} =
  v3(self.getSpawnPos())

proc getTimeOfDay(self: TheEndDimension, time: int32, a: float32): float32 {.impl: "theenddimension_getTimeOfDay".} =
  0

proc load(self: TheEndDimension, tag: CompoundTag) {.impl: "theenddimension_load".} =
  Dimension_load(self, tag)
  self.dropDragonFight()
  self.dragonFight = create(EndDragonFight)
  construct(self.dragonFight[], self.blockSource)
  if not tag.getCompound("DragonFight").isNil:
    self.dragonFight[].loadData(tag.getCompound("DragonFight"))
  let gateways = tag.getList("Gateways")
  if not gateways.isNil:
    let n = gateways.size()
    var i = 0'i32
    while i < n:
      let entry = gateways.get(i)
      if int32(entry.getId()) == 10:
        let ct = CompoundTag(entry)
        if not ct.isEmpty():
          let entryList = ct.getList("Entry")
          let exitList = ct.getList("Exit")
          if not entryList.isNil and not exitList.isNil:
            let entryPos = BlockPos(x: entryList.getInt(0), y: entryList.getInt(1), z: entryList.getInt(2))
            let exitPos = BlockPos(x: exitList.getInt(0), y: exitList.getInt(1), z: exitList.getInt(2))
            self.addGatewayChunkSource(entryPos, exitPos)
      inc i
  self.savedData.dirty = true

proc addGatewayChunkSource(self: TheEndDimension, min: BlockPos, max: BlockPos) {.impl: "theenddimension_addGatewayChunkSource".} =
  if max in self.gatewayChunkSources:
    return
  self.gatewayChunkSources[max] = newEndGatewayChunkSource(self.getChunkSource(), min, max, 0x40)

proc intList(p: BlockPos): ListTag =
  var adder: ListTagIntAdder
  discard adder.call(p.x)
  discard adder.call(p.y)
  discard adder.call(p.z)
  adder.tag

proc save(self: TheEndDimension, tag: CompoundTag) {.impl: "theenddimension_save".} =
  Dimension_save(self, tag)
  if not self.dragonFight.isNil:
    let fight = newCompoundTag()
    self.dragonFight[].saveData(fight)
    tag.put("DragonFight", fight)
  let gateways = newListTag()
  for source in self.gatewayChunkSources.values:
    let ct = newCompoundTag()
    ct.put("Entry", intList(source.getEntryPos()))
    ct.put("Exit", intList(source.getExitOrigin()))
    gateways.add ct
  tag.put("Gateways", gateways)

proc getGatewayChunk(self: TheEndDimension, box: BoundingBox): EndGatewayChunkSource {.impl: "theenddimension_getGatewayChunk".} =
  for source in self.gatewayChunkSources.values:
    let p = source.getExitOrigin()
    if box.x0 <= p.x and p.x <= box.x1 and box.z0 <= p.z and p.z <= box.z1 and box.y0 <= p.y and p.y <= box.y1:
      return source
  nil

proc getGatewayChunkAt(self: TheEndDimension, pos: BlockPos): EndGatewayChunkSource {.impl: "theenddimension_getGatewayChunkAt".} =
  let cp = initChunkPos(pos)
  for source in self.gatewayChunkSources.values:
    if not source.getExistingChunk(cp).isNil:
      return source
  nil
