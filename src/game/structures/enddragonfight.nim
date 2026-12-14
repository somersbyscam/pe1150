import gamemath
import api, structurestypes

proc noPortal(): BlockPos =
  result.construct(Vec3(x: -1.0'f32, y: -1.0'f32, z: -1.0'f32))

proc same(a, b: BlockPos): bool {.inline.} =
  a.x == b.x and a.y == b.y and a.z == b.z

proc refillGateways(self: var EndDragonFight) =
  var i = 0'i32
  while i < EndDragonFight.GATEWAY_COUNT:
    self.gateways.add i
    inc i
  for k in 1 ..< self.gateways.len:
    let j = int(lrand48() mod int32(k + 1))
    if k != j:
      swap(self.gateways[k], self.gateways[j])

proc arenaHasPortalEntity(self: EndDragonFight): bool =
  var cx = -EndDragonFight.ARENA_SIZE_CHUNKS
  while cx <= EndDragonFight.ARENA_SIZE_CHUNKS:
    var cz = -EndDragonFight.ARENA_SIZE_CHUNKS
    while cz <= EndDragonFight.ARENA_SIZE_CHUNKS:
      let chunk = self.region.getChunk(cx, cz)
      if chunk != nil:
        for _, be in chunk.getBlockEntities().pairs:
          if be.isType(BlockEntityType(22)):
            return true
      inc cz
    inc cx
  false

proc construct(self: var EndDragonFight, region: BlockSource) {.impl: "enddragonfight_construct".} =
  self.region = region
  self.gateways = @[]
  self.exitPortalPattern = nil
  self.crystalsAlive = 0
  self.unk18 = 0
  self.unk1c = 0
  self.ticksSincePlayerScan = 0
  self.dragonKilled = false
  self.previouslyKilled = false
  self.unk26 = false
  self.dragonUUID = EntityUniqueID(id: -1)
  self.portalLocation = noPortal()
  self.unk3c = BlockPos(x: 0, y: 128, z: 0)
  self.respawnStage = RespawnAnimation(0)
  self.respawnTime = 0
  self.respawnCrystals = @[]
  self.exitPortalPattern = BlockPatternBuilder.start(self.region)
  var builder = self.exitPortalPattern.aisle(7, @["       ", "       ", "       ", "   #   ", "       ", "       ", "       "])
  builder = builder.aisle(7, @["       ", "       ", "       ", "   #   ", "       ", "       ", "       "])
  builder = builder.aisle(7, @["       ", "       ", "       ", "   #   ", "       ", "       ", "       "])
  builder = builder.aisle(7, @["  ###  ", " #   # ", "#     #", "#  #  #", "#     #", " #   # ", "  ###  "])
  builder = builder.aisle(7, @["       ", "  ###  ", " ##### ", " ##### ", " ##### ", "  ###  ", "       "])
  builder = builder.define('#', Block.mBedrock.blockId, nil)
  discard builder.build()

proc loadData(self: var EndDragonFight, tag: CompoundTag) {.impl: "enddragonfight_loadData".} =
  if not tag.contains("DragonKilled"):
    self.dragonKilled = false
    self.previouslyKilled = false
    self.unk26 = false
  else:
    self.dragonUUID = EntityUniqueID(id: tag.getInt64("DragonUUID"))
    self.dragonKilled = tag.getBoolean("DragonKilled")
    self.unk26 = tag.getBoolean("DragonSpawned")
    self.previouslyKilled = tag.getBoolean("PreviouslyKilled")
    if tag.getBoolean("IsRespawning"):
      self.respawnTime = 0
      self.respawnStage = RespawnAnimation(1)
    if tag.contains("ExitPortalLocation"):
      let list = tag.getList("ExitPortalLocation")
      self.portalLocation.x = list.getInt(0)
      self.portalLocation.y = list.getInt(1)
      self.portalLocation.z = list.getInt(2)
  self.gateways.setLen(0)
  if not tag.contains("Gateways"):
    self.refillGateways()
  else:
    let list = tag.getList("Gateways")
    if list.size() > 0:
      var i = 0'i32
      while true:
        self.gateways.add list.getInt(i)
        inc i
        if i >= list.size():
          break

proc setRespawnStage(self: var EndDragonFight, stage: RespawnAnimation) {.impl: "enddragonfight_setRespawnStage".} =
  self.respawnTime = 0
  if int32(stage) != 5:
    self.respawnStage = stage
  else:
    self.respawnStage = RespawnAnimation(0)
    self.dragonKilled = false
    self.createNewDragon()
    let level = self.region.getLevel2()
    for uuid, _ in level.getPlayerList().pairs:
      let player = level.getPlayer(uuid)
      if not player.isNil and int32(player.getDimensionId()) == 2:
        let packet = EventPacket()
        packet.construct(player, MinecraftEventingAchievementIds(66), true)
        player.sendEventPacket(packet)

proc saveData(self: var EndDragonFight, tag: CompoundTag) {.impl: "enddragonfight_saveData".} =
  tag.putInt64("DragonUUID", self.dragonUUID.id)
  tag.putBoolean("DragonKilled", self.dragonKilled)
  tag.putBoolean("DragonSpawned", self.unk26)
  tag.putBoolean("PreviouslyKilled", self.previouslyKilled)
  tag.putBoolean("IsRespawning", int32(self.respawnStage) != 0)
  if not same(self.portalLocation, noPortal()):
    var at: ListTagIntAdder
    discard at.call(self.portalLocation.x)
    discard at.call(self.portalLocation.y)
    discard at.call(self.portalLocation.z)
    tag.put("ExitPortalLocation", at.tag)
  if self.gateways.len == 0:
    self.refillGateways()
  let list = newListTag()
  for i in 0 ..< self.gateways.len:
    list.add(newIntTag("", self.gateways[i]))
  tag.put("Gateways", list)

proc tick(self: var EndDragonFight) {.impl: "enddragonfight_tick".} =
  let scan = self.ticksSincePlayerScan + 1
  self.ticksSincePlayerScan = scan
  if EndDragonFight.TIME_BETWEEN_PLAYER_SCANS <= scan:
    self.ticksSincePlayerScan = 0
    self.region.getDimension2().savedData.dirty = true
  if self.region.getDimension2().getEntityIdMap()[].len == 0:
    return
  var unit: AABB
  unit.construct(0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  let players = self.region.getEntities(EntityType(0x13f), unit.grow(Vec3(x: 200.0'f32, y: 200.0'f32, z: 200.0'f32)), nil)
  if players[].len == 0:
    return
  if int32(self.respawnStage) != 0:
    if self.respawnCrystals.len == 0:
      self.respawnTime = 0
      self.respawnStage = RespawnAnimation(0)
      self.tryRespawn()
    let time = self.respawnTime
    self.respawnTime = time + 1
    let crystals = self.respawnCrystals
    self.tickRespawnAnimation(crystals, time)
    return
  if self.dragonKilled:
    let portalScan = self.unk1c + 1
    self.unk1c = portalScan
    if portalScan < EndDragonFight.TIME_BETWEEN_PORTAL_SCANS:
      return
    self.unk1c = 0
    if self.arenaHasPortalEntity():
      return
    if int32(self.region.getLevel2().getLevelData().getGameType()) == 1:
      return
    self.spawnExitPortal(true)
    return
  let dragon = self.region.getLevel2().fetchEntity(self.dragonUUID, false)
  if not dragon.isNil:
    if dragon.hasType(EntityType(0xb35)):
      EnderDragon(dragon).setDragonFight(addr self)
  else:
    var unit2: AABB
    unit2.construct(0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
    let found = self.region.getEntities(EntityType(0xb35), unit2.grow(Vec3(x: 200.0'f32, y: 200.0'f32, z: 200.0'f32)), nil)[]
    if found.len == 0:
      var check = self.unk26
      if not check:
        if self.dragonAndPortalChunksLoaded():
          self.createNewDragon()
          self.spawnExitPortal(false)
        else:
          check = self.unk26
      if check:
        if self.dragonAndPortalChunksLoaded():
          let loaded = self.region.getLevel2().getAutonomousLoadedEntities()
          var present = false
          for i in 0 ..< loaded.len:
            if loaded[i].getUniqueID().id == self.dragonUUID.id:
              present = true
          if not present:
            self.createNewDragon()
            self.spawnExitPortal(false)
    else:
      let first = found[0]
      self.dragonUUID = first.getUniqueID()
      EnderDragon(first.get).setDragonFight(addr self)
      self.unk26 = true
  let crystalScan = self.unk18 + 1
  self.unk18 = crystalScan
  if EndDragonFight.TIME_BETWEEN_CRYSTAL_SCANS <= crystalScan:
    self.updateCrystalCount()
    self.unk18 = 0

proc tryRespawn(self: var EndDragonFight) {.impl: "enddragonfight_tryRespawn".} =
  if not self.dragonKilled or int32(self.respawnStage) != 0:
    return
  var portal = self.portalLocation
  if same(portal, noPortal()):
    let found = self.findExitPortal()
    if not found.matched:
      self.spawnExitPortal(true)
      portal = self.portalLocation
    else:
      portal.construct(Vec3(x: found.center.x + 3.0'f32, y: found.center.y + 3.0'f32, z: 3.0'f32 + found.center.z))
  self.respawnCrystals.setLen(0)
  let base = BlockPos(x: portal.x, y: portal.y + 1, z: portal.z)
  for i in 0 ..< 4:
    let at = base.relative(Direction.DIRECTION_FACING[i], 3)
    var box: AABB
    box.construct(float32(at.x), float32(at.y), float32(at.z), float32(at.x) + 1.0'f32, float32(at.y) + 1.0'f32, float32(at.z) + 1.0'f32)
    let crystals = self.region.getEntities(EntityType(0x47), box, nil)[]
    if crystals.len == 0:
      return
    for k in 0 ..< crystals.len:
      if crystals[k].hasType(EntityType(0x47)):
        self.respawnCrystals.add crystals[k].getUniqueID()
  if self.dragonKilled and int32(self.respawnStage) == 0:
    self.respawnTime = 0
    self.respawnStage = RespawnAnimation(1)
    self.spawnExitPortal(false)
  else:
    self.respawnCrystals.setLen(0)

proc tickRespawnAnimation(self: var EndDragonFight, crystals: seq[EntityUniqueID], time: int32) {.impl: "enddragonfight_tickRespawnAnimation".} =
  template roar() =
    var where: Vec3
    where.construct(self.unk3c)
    self.region.getLevel2().broadcastSoundEvent(self.region, LevelSoundEvent(18), where, -1, EntityType(0xb35), false, false)
  case int32(self.respawnStage)
  of 1:
    let target = self.unk3c
    for i in 0 ..< crystals.len:

      let crystal = self.region.getLevel2().fetchEntity(crystals[i], false)
      if crystal.getEntityTypeId() == 0x47:
        EnderCrystal(crystal).setBeamTarget(target)
    self.respawnTime = 0
    self.respawnStage = RespawnAnimation(2)
  of 2:
    if time > 99:
      self.respawnTime = 0
      self.respawnStage = RespawnAnimation(3)
      return
    if time < 0x5f and time != 0x34 and time != 0 and (time or 1) != 0x33:
      return
    roar()
  of 3:
    let step = time mod 40
    let index = time div 40
    if cast[uint32](time - 38 - index * 40) < 2'u32 or step == 0:
      var spikes = TheEndBiomeDecorator.getSpikesForLevel(self.region.getLevel2())
      if cast[uint32](index) < uint32(spikes.len):
        if step == 0:
          for i in 0 ..< crystals.len:

            let crystal = self.region.getLevel2().fetchEntity(crystals[i], false)
            if crystal.getEntityTypeId() == 0x47:
              let cx = spikes[index].getCenterX()
              let h = spikes[index].getHeight()
              let cz = spikes[index].getCenterZ()
              EnderCrystal(crystal).setBeamTarget(BlockPos(x: cx, y: h + 1, z: cz))
        elif step == 38:
          let lo = BlockPos(x: spikes[index].getCenterX() - 10, y: spikes[index].getHeight() - 10, z: spikes[index].getCenterZ() - 10)
          let hi = BlockPos(x: spikes[index].getCenterX() + 10, y: spikes[index].getHeight() + 10, z: spikes[index].getCenterZ() + 10)
          var range: BlockPosIterator
          range.construct(lo, hi)
          var it = range.begin()
          let stop = range.`end`()
          while api.`!=`(it, stop):
            discard self.region.removeBlock(api.`*`(it))
            it.incr()
          let level = self.region.getLevel2()
          let cx = spikes[index].getCenterX()
          let h = spikes[index].getHeight()
          let cz = spikes[index].getCenterZ()
          level.explode(self.region, nil, Vec3(x: float32(cx) + 0.5'f32, y: float32(h), z: float32(cz) + 0.5'f32), 5.0'f32, false, true, cast[float32](0x7f7fffff'u32))
        else:
          let feature = SpikeFeature()
          feature.construct(addr spikes[index])
          feature.setCrystalInvulnerable(true)
          feature.setCrystalBeamTarget(self.unk3c)
          let placer = self.region.getLevel2().fetchEntity(self.respawnCrystals[0], false)
          let cx = spikes[index].getCenterX()
          let cz = spikes[index].getCenterZ()
          discard feature.placeManually(self.region, BlockPos(x: cx, y: 45, z: cz), self.region.getLevel2().getRandom(), placer)
          let cx2 = spikes[index].getCenterX()
          let cz2 = spikes[index].getCenterZ()
          feature.postProcessMobsAt(self.region, BlockPos(x: cx2, y: 45, z: cz2), self.region.getLevel2().getRandom())
      elif step == 0:
        self.respawnTime = 0
        self.respawnStage = RespawnAnimation(4)
  of 4:
    if time > 99:
      self.setRespawnStage(RespawnAnimation(5))
      self.resetSpikeCrystals()
      for i in 0 ..< crystals.len:
        let crystal = self.region.getLevel2().fetchEntity(crystals[i], false)
        if not crystal.isNil and crystal.getEntityTypeId() == 0x47:
          EnderCrystal(crystal).setBeamTarget(BlockPos(x: 0, y: 0, z: 0))
          self.region.getLevel2().explode(self.region, crystal, crystal.pos, 6.0'f32, false, false, cast[float32](0x7f7fffff'u32))
          crystal.remove()
      return
    if time < 0x50:
      if time == 0:
        for i in 0 ..< crystals.len:
          let crystal = self.region.getLevel2().fetchEntity(crystals[i], false)
          if not crystal.isNil and crystal.getEntityTypeId() == 0x47:
            EnderCrystal(crystal).setBeamTarget(self.unk3c)
        return
      if time > 4:
        return
    roar()
  else:
    discard

proc dragonAndPortalChunksLoaded(self: EndDragonFight): bool {.impl: "enddragonfight_dragonAndPortalChunksLoaded".} =
  if self.region.getChunkAt(self.unk3c) == nil:
    return false
  let podium = EndPodiumFeature.END_PODIUM_LOCATION
  var dx = -1'i32
  while dx < 2:
    for dz in [-1'i32, 0, 1]:
      var chunkPos: ChunkPos
      chunkPos.construct(BlockPos(x: podium.x + dx, y: podium.y, z: podium.z + dz))
      if self.region.getChunk(chunkPos) == nil:
        return false
    inc dx
  true

proc createNewDragon(self: var EndDragonFight) {.impl: "enddragonfight_createNewDragon".} =
  if self.region.getLevel2().isClientSide():
    return
  var id: EntityDefinitionIdentifier
  id.construct(EntityType(0xb35))
  var spawnAt: Vec3
  spawnAt.construct(self.unk3c)
  let dragon = EntityFactory.createSpawnedEntity(id, nil, spawnAt, Vec2.ZERO)
  var at: Vec3
  at.construct(self.unk3c)
  let yaw = nextFloat(self.region.getLevel2().getRandom()) * 360.0'f32
  dragon.moveTo(at, Vec2(x: yaw, y: 0.0'f32))
  let added = self.region.getLevel2().addAutonomousEntity(self.region, dragon)
  EnderDragon(added).setDragonFight(addr self)
  self.dragonUUID = added.getUniqueID()
  self.unk26 = true

proc spawnExitPortal(self: var EndDragonFight, active: bool) {.impl: "enddragonfight_spawnExitPortal".} =
  if self.region.getLevel2().isClientSide():
    return
  let feature = EndPodiumFeature()
  feature.construct(active)
  if same(self.portalLocation, noPortal()):
    let podium = EndPodiumFeature.END_PODIUM_LOCATION
    var chunkPos: ChunkPos
    chunkPos.construct(podium)
    if self.region.getChunk(chunkPos) != nil:
      self.portalLocation = podium
      self.portalLocation.y = int32(cast[int16](uint16(self.region.getAboveTopSolidBlock(podium.x, podium.z, false, false) and 0xffff)))
      var blk = self.region.getBlock(self.portalLocation)
      while blk.blockId.value == Block.mBedrock.blockId.value:
        if self.portalLocation.y <= int32(self.region.getDimension2().seaLevel):
          break
        self.portalLocation.y = self.portalLocation.y - 1
        blk = self.region.getBlock(self.portalLocation)
  discard EndPodiumFeature_place(feature, self.region, self.portalLocation, self.region.getLevel2().getRandom())

proc updateCrystalCount(self: var EndDragonFight) {.impl: "enddragonfight_updateCrystalCount".} =
  self.unk18 = 0
  self.crystalsAlive = 0
  let spikes = TheEndBiomeDecorator.getSpikesForLevel(self.region.getLevel2())
  for i in 0 ..< spikes.len:
    let crystals = self.region.getEntities(EntityType(0x47), spikes[i].getTopBoundingBox(), nil)
    self.crystalsAlive = self.crystalsAlive + int32(crystals[].len)

proc hasExitPortal(self: EndDragonFight): bool {.impl: "enddragonfight_hasExitPortal".} =
  self.arenaHasPortalEntity()

proc findExitPortal(self: var EndDragonFight): BuildMatch {.impl: "enddragonfight_findExitPortal".} =
  var cx = -EndDragonFight.ARENA_SIZE_CHUNKS
  while cx <= EndDragonFight.ARENA_SIZE_CHUNKS:
    var cz = -EndDragonFight.ARENA_SIZE_CHUNKS
    while cz <= EndDragonFight.ARENA_SIZE_CHUNKS:
      let chunk = self.region.getChunk(cx, cz)
      if chunk != nil:
        for _, be in chunk.getBlockEntities().pairs:
          if be.isType(BlockEntityType(22)):
            result = self.exitPortalPattern.match(be.getPosition())
            if result.matched:
              var at: BlockPos
              at.construct(Vec3(x: result.center.x + 3.0'f32, y: result.center.y + 3.0'f32, z: result.center.z + 4.0'f32))
              if same(self.portalLocation, noPortal()):
                if at.x == 0 and at.z == 0:
                  self.portalLocation = BlockPos(x: 0, y: at.y, z: 0)
              return
      inc cz
    inc cx
  let podium = EndPodiumFeature.END_PODIUM_LOCATION
  var y = self.region.getHeightmapPos(podium).y
  while y >= 0:
    result = self.exitPortalPattern.match(BlockPos(x: podium.x, y: y, z: podium.z))
    if result.matched:
      if same(self.portalLocation, noPortal()):
        self.portalLocation.construct(Vec3(x: result.center.x + 3.0'f32, y: result.center.y + 3.0'f32, z: result.center.z + 4.0'f32))
      return
    dec y

proc setDragonKilled(self: var EndDragonFight, dragon: EnderDragon) {.impl: "enddragonfight_setDragonKilled".} =
  if dragon.getUniqueID().id != self.dragonUUID.id:
    return
  self.spawnExitPortal(true)
  self.spawnNewGateway()
  if not self.previouslyKilled:
    let podium = EndPodiumFeature.END_PODIUM_LOCATION
    let top = int32(cast[int16](uint16(self.region.getAboveTopSolidBlock(podium.x, podium.z, false, false) and 0xffff)))
    discard self.region.setBlock(BlockPos(x: podium.x, y: top, z: podium.z), Block.mDragonEgg.blockId, 3)
  self.dragonKilled = true
  self.previouslyKilled = true

proc spawnNewGateway(self: var EndDragonFight) {.impl: "enddragonfight_spawnNewGateway".} =
  if self.gateways.len == 0:
    self.refillGateways()
  let index = self.gateways[self.gateways.len - 1]
  self.gateways.setLen(self.gateways.len - 1)
  let distance = float32(EndDragonFight.GATEWAY_DISTANCE)
  let pi = Math.PI
  var angle = pi / float32(EndDragonFight.GATEWAY_COUNT)
  angle = angle * float32(index)
  angle = angle - pi
  angle = angle + angle
  let x = ftoi(cos(angle) * distance)
  let z = ftoi(distance * sin(angle))
  self.spawnNewGateway(BlockPos(x: x, y: 75, z: z))

proc spawnNewGateway(self: EndDragonFight, pos: BlockPos) {.impl: "enddragonfight_spawnNewGatewayV2".} =
  let feature = EndGatewayFeature()
  construct(Feature(feature), nil)
  discard EndGatewayFeature_place(feature, self.region, pos, self.region.getLevel2().getRandom())
  let be = self.region.getBlockEntity(pos)
  if be != nil:
    if be.isType(BlockEntityType(24)):
      EndGatewayBlockEntity(be).findExitPortal(self.region)

proc getCrystalsAlive(self: EndDragonFight): int32 {.impl: "enddragonfight_getCrystalsAlive".} =
  self.crystalsAlive

proc onCrystalDestroyed(self: var EndDragonFight, crystal: EnderCrystal, source: EntityDamageSource) {.impl: "enddragonfight_onCrystalDestroyed".} =
  if int32(self.respawnStage) != 0:
    let id = crystal.getUniqueID()
    var listed = false
    for i in 0 ..< self.respawnCrystals.len:
      if self.respawnCrystals[i].id == id.id:
        listed = true
        break
    if listed:
      self.respawnStage = RespawnAnimation(0)
      self.respawnTime = 0
      self.resetSpikeCrystals()
      self.spawnExitPortal(true)
      return
  self.updateCrystalCount()
  let dragon = self.region.getLevel2().fetchEntity(self.dragonUUID, false)
  if not dragon.isNil:
    if dragon.hasType(EntityType(0xb35)):
      var at: BlockPos
      at.construct(crystal.pos)
      EnderDragon(dragon).onCrystalDestroyed(crystal, at, source)

proc resetSpikeCrystals(self: EndDragonFight) {.impl: "enddragonfight_resetSpikeCrystals".} =
  let spikes = TheEndBiomeDecorator.getSpikesForLevel(self.region.getLevel2())
  for i in 0 ..< spikes.len:
    let crystals = self.region.getEntities(EntityType(0x47), spikes[i].getTopBoundingBox(), nil)[]
    for k in 0 ..< crystals.len:
      let crystal = EnderCrystal(crystals[k].get)
      crystal.invulnerable = false
      crystal.setBeamTarget(BlockPos(x: 0, y: 0, z: 0))

proc hasPreviouslyKilledDragon(self: var EndDragonFight): bool {.impl: "enddragonfight_hasPreviouslyKilledDragon".} =
  self.previouslyKilled

proc respawnDragon(self: var EndDragonFight, crystals: seq[EntityUniqueID]) {.impl: "enddragonfight_respawnDragon".} =
  if self.dragonKilled and int32(self.respawnStage) == 0:
    self.respawnTime = 0
    self.respawnStage = RespawnAnimation(1)
    self.spawnExitPortal(false)
  else:
    self.respawnCrystals.setLen(0)
