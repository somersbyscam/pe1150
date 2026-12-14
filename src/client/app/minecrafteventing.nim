import api
import game/components/componentstypes
import game/achievements/progress

proc eventValue(v: bool): JsonValue =
  JsonValue(kind: jvBool, boolVal: v)

proc eventValue(v: int8 | int16 | int32 | int64 | int | uint8 | uint16): JsonValue =
  JsonValue(kind: jvInt, intVal: int64(v))

proc eventValue(v: uint32 | uint64 | uint): JsonValue =
  JsonValue(kind: jvUInt, uintVal: uint64(v))

proc eventValue(v: float32 | float64): JsonValue =
  JsonValue(kind: jvReal, realVal: float64(v))

proc eventValue(v: string): JsonValue =
  JsonValue(kind: jvString, strVal: v)

proc eventValue(v: JsonValue): JsonValue =
  v

proc findProperty(props: seq[(string, JsonValue)], name: string): JsonValue =
  for prop in props:
    if prop[0] == name:
      return prop[1]
  JsonValue()

proc putProperty(props: var seq[(string, JsonValue)], name: string, value: JsonValue) =
  for prop in props.mitems:
    if prop[0] == name:
      prop[1] = value
      return
  props.add (name, value)

proc getGlobalProperty(self: MinecraftEventing, name: string): JsonValue =
  findProperty(self.globalProperties, name)

proc setGlobalProperty(self: MinecraftEventing, name: string, value: JsonValue) =
  putProperty(self.globalProperties, name, value)

proc getCommonProperty(self: MinecraftEventing, name: string): JsonValue =
  findProperty(self.commonProperties, name)

proc setCommonProperty(self: MinecraftEventing, name: string, value: JsonValue) =
  putProperty(self.commonProperties, name, value)

proc recordLocalEvent(self: MinecraftEventing, name: string, props: openArray[(string, JsonValue)],
    measurements: openArray[(string, int32, JsonValue)] = []) =
  var record = LocalEventRecord(name: name, common: self.commonProperties)
  for prop in props:
    record.props.add prop
  for measurement in measurements:
    record.measurements.add measurement

  discard record

proc construct(self: MinecraftEventing, a0: string) {.impl: "minecrafteventing_construct".} =
  self.userManager = nil
  self.unk4 = ""
  self.eventManager = nil
  self.tickCounter = 0
  self.visitedBiomes = @[]
  self.storagePath = a0
  self.playerSessionId = "UnSet"
  self.unk28 = "UnSet"
  self.achievementsValid = true
  self.achievementsAlways = false
  self.unk38 = 0

  self.playerSessionId = CryptoRandom.generateUUID().asString()
  self.setCommonProperty("AppSessionID", eventValue(self.playerSessionId))
  self.unk28 = CryptoRandom.generateUUID().asString()

proc construct(self: MinecraftEventing, a0: pointer, a1: string) {.impl: "minecrafteventing_constructV2".} =
  self.userManager = a0
  self.unk4 = ""
  self.eventManager = nil
  self.tickCounter = 0
  self.visitedBiomes = @[]
  self.storagePath = a1
  self.playerSessionId = "UnSet"
  self.unk28 = "UnSet"
  self.achievementsValid = true
  self.achievementsAlways = false
  self.unk38 = 0

  if a0 == nil:
    return

  self.playerSessionId = CryptoRandom.generateUUID().asString()
  self.setCommonProperty("AppSessionID", eventValue(self.playerSessionId))
  self.unk28 = CryptoRandom.generateUUID().asString()

proc destruct(self: MinecraftEventing) {.impl: "minecrafteventing_destruct".} =
  self.unregisterOptionsObserver()

proc unregisterOptionsObserver(self: MinecraftEventing) {.impl: "minecrafteventing_unregisterOptionsObserver".} =
  if self.optionsObserver != nil:
    self.optionsObserver()
    self.optionsObserver = nil

proc OnSignIn(self: MinecraftEventing) {.impl: "minecrafteventing_OnSignIn".} =
  discard

proc loadVisitedBiomes(self: MinecraftEventing) {.impl: "minecrafteventing_loadVisitedBiomes".} =
  self.visitedBiomes.setLen(0)
  if self.storagePath.len != 0 and self.unk4.len != 0:
    let path = self.storagePath & "/ClientCorrelation" & self.unk4 & ".dat"

    if McFile.exists(path):
      let size = McFile.getFileSize(path)
      var data: seq[uint8]
      if size > 0 and McFile.getFileData(path, 0'u64, uint64(size), data) > 0:
        for value in data:
          self.visitedBiomes.add int32(cast[int8](value))

proc OnSignOut(self: MinecraftEventing) {.impl: "minecrafteventing_OnSignOut".} =
  discard

proc saveVisitedBiomes(self: MinecraftEventing) {.impl: "minecrafteventing_saveVisitedBiomes".} =
  if self.storagePath.len != 0 and self.unk4.len != 0 and self.visitedBiomes.len != 0:
    let path = self.storagePath & "/ClientCorrelation" & self.unk4 & ".dat"
    var bytes = newSeq[uint8](self.visitedBiomes.len)
    for i in 0 ..< self.visitedBiomes.len:
      bytes[i] = uint8(self.visitedBiomes[i] and 0xff)

    discard McFile.writeFileData(path, 0'u64, uint64(bytes.len), bytes, "wb")

proc getSessionId(self: MinecraftEventing): string {.impl: "minecrafteventing_getSessionId".} =
  self.unk28

proc getPlayerSessionId(self: MinecraftEventing): string {.impl: "minecrafteventing_getPlayerSessionId".} =
  self.playerSessionId

proc addListener(self: MinecraftEventing, a0: pointer) {.impl: "minecrafteventing_addListener".} =
  discard

proc registerOptionsObserver(self: MinecraftEventing, options: Options) {.impl: "minecrafteventing_registerOptionsObserver".} =
  let self {.cursor.} = self
  let options {.cursor.} = options
  self.unregisterOptionsObserver()
  self.achievementsAlways = options.getDevAchievmentsAlwaysEnabled()
  self.setCommonProperty("Cheevos", eventValue(self.achievementsAlways or self.achievementsValid))
  let observer = proc () {.closure, raises: [].} =
    self.achievementsAlways = options.getDevAchievmentsAlwaysEnabled()
    self.setCommonProperty("Cheevos", eventValue(self.achievementsAlways or self.achievementsValid))
  Options.mOptions[OptionID.devAchievementsAlwaysEnabled].registerObserver(cast[pointer](self), observer)
  self.optionsObserver = proc () {.closure, raises: [].} =
    options.unregisterObserver(cast[pointer](self))

proc tick(self: MinecraftEventing) {.impl: "minecrafteventing_tick".} =
  self.tickCounter = self.tickCounter + 1
  if self.tickCounter mod 0x4b0'u64 == 0:
    self.fireEventHeartbeat()

proc fireEventHeartbeat(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventHeartbeat".} =
  discard

proc forceSendEvents(self: MinecraftEventing) {.impl: "minecrafteventing_forceSendEvents".} =
  self.saveVisitedBiomes()

proc getEventManager(self: MinecraftEventing): pointer {.impl: "minecrafteventing_getEventManager".} =
  self.eventManager

proc fireEventBehaviorErrored(T: typedesc[MinecraftEventing], player: Player, a1: string) {.impl: "minecrafteventing_fireEventBehaviorErrored".} =
  discard

proc fireEventBehaviorFailed(T: typedesc[MinecraftEventing], player: Player, a1: string) {.impl: "minecrafteventing_fireEventBehaviorFailed".} =
  discard

proc fireEventBlockBroken(T: typedesc[MinecraftEventing], player: Player, fullBlock: FullBlock, minecraftEventingBlockPlacementMethod: MinecraftEventingBlockPlacementMethod) {.impl: "minecrafteventing_fireEventBlockBroken".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("BlockBroken", [("Type", eventValue(fullBlock.id.value)), ("AuxType", eventValue(fullBlock.data)), ("ToolItemType", eventValue(player.getCarriedItem()[].getId())), ("DestructionMethod", eventValue(int32(minecraftEventingBlockPlacementMethod))), ("Count", eventValue(1'i32))])

proc fireEventBlockPlaced(T: typedesc[MinecraftEventing], player: Player, fullBlock: FullBlock) {.impl: "minecrafteventing_fireEventBlockPlaced".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      let tool = initItemInstance(player.getCarriedItem()[])
      eventing.recordLocalEvent("BlockPlaced", [("Type", eventValue(fullBlock.id.value)), ("AuxType", eventValue(fullBlock.data)), ("ToolItemType", eventValue(tool.getId())), ("PlacementMethod", eventValue(0'i32)), ("Count", eventValue(1'i32))])

proc fireEventBlockPlacedByCommand(self: MinecraftEventing, fullBlock: FullBlock, a1: int32) {.impl: "minecrafteventing_fireEventBlockPlacedByCommand".} =
  self.recordLocalEvent("BlockPlaced", [("Type", eventValue(fullBlock.id.value)), ("AuxType", eventValue(fullBlock.data)), ("ToolItemType", eventValue(-1'i32)), ("PlacementMethod", eventValue(1'i32)), ("Count", eventValue(a1))])

proc fireEventBlockFound(T: typedesc[MinecraftEventing], player: Player, blockPos: BlockPos) {.impl: "minecrafteventing_fireEventBlockFound".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("BlockFound", [("PosX", eventValue(blockPos.x)), ("PosY", eventValue(blockPos.y)), ("PosZ", eventValue(blockPos.z))])

proc fireEventCraftingSessionEnd(T: typedesc[MinecraftEventing], player: Player) {.impl: "minecrafteventing_fireEventCraftingSessionEnd".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("CraftingSessionCompleted", [("CraftingSessionID", eventing.getGlobalProperty("CraftingSessionID")), ("UsedCraftingTable", eventing.getGlobalProperty("UsedCraftingTable"))])

proc fireEventCraftingSessionStart(T: typedesc[MinecraftEventing], player: Player, a1: uint32) {.impl: "minecrafteventing_fireEventCraftingSessionStart".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      let usedCraftingTable = a1 == 2
      let sessionId = eventing.getGlobalProperty("CraftingSessionID").asInt(0) + 1
      eventing.setGlobalProperty("CraftingSessionID", eventValue(sessionId))
      eventing.setGlobalProperty("UsedCraftingTable", eventValue(usedCraftingTable))

proc fireEventEndOfDay(T: typedesc[MinecraftEventing], player: Player, level: Level) {.impl: "minecrafteventing_fireEventEndOfDay".} =
  if player == nil or not player.isLocalPlayer() or player.getEventing() == nil:
    return
  if not level.getGameRules().getBool(GameRules.DO_DAYLIGHT_CYCLE):
    return
  let eventing = player.getEventing()
  let timeOfDay = level.getDimension(player.getDimensionId()).getTimeOfDay(1'f32)
  let previous = eventing.getGlobalProperty("TimeOfDay").asFloat(0'f32)
  if not (previous >= 0.25'f32) and fne(previous, 0'f32) and 0.25'f32 < timeOfDay:
    eventing.recordLocalEvent("EndOfDay", [])
  eventing.setGlobalProperty("TimeOfDay", eventValue(timeOfDay))

proc fireEventItemAcquired(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance, a2: uint32, minecraftEventingAcquisitionMethod: MinecraftEventingAcquisitionMethod) {.impl: "minecrafteventing_fireEventItemAcquired".} =
  achievementsOnItemAcquired(player, itemInstance)
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("ItemAcquired", [("Type", eventValue(itemInstance.getId())), ("AuxType", eventValue(int16(itemInstance.getAuxValue()))), ("AcquisitionMethodID", eventValue(int32(minecraftEventingAcquisitionMethod))), ("Count", eventValue(a2))])

proc fireEventItemEquipped(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance, a2: int32) {.impl: "minecrafteventing_fireEventItemEquipped".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      let enchants = itemInstance.getEnchantsFromUserData().getAllEnchants()
      var props = @[("Type", eventValue(itemInstance.getId())), ("AuxType", eventValue(int16(itemInstance.getAuxValue()))), ("Slot", eventValue(a2)), ("ItemEnchantCount", eventValue(uint32(enchants.len)))]
      for i in 0 ..< 3:
        let typeName = Util.format("ItemEnchantType%c", [fmtArg(int32(0x41 + i))])
        let levelName = Util.format("ItemEnchantLevel%c", [fmtArg(int32(0x41 + i))])
        if i < enchants.len:
          props.add (typeName, eventValue(uint32(enchants[i].getEnchantType())))
          props.add (levelName, eventValue(enchants[i].getEnchantLevel()))
        else:
          props.add (typeName, eventValue(-1'i32))
          props.add (levelName, eventValue(-1'i32))
      eventing.recordLocalEvent("ItemEquipped", props)

proc fireEventItemCrafted(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance) {.impl: "minecrafteventing_fireEventItemCrafted".} =
  achievementsOnItemCrafted(player, itemInstance)
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("ItemCrafted", [("Type", eventValue(itemInstance.getId())), ("AuxType", eventValue(int16(itemInstance.getAuxValue()))), ("CraftingSessionID", eventing.getGlobalProperty("CraftingSessionID")), ("UsedCraftingTable", eventing.getGlobalProperty("UsedCraftingTable")), ("Count", eventValue(itemInstance.count))])

proc fireEventItemDestroyed(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance, a2: uint32) {.impl: "minecrafteventing_fireEventItemDestroyed".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("ItemDestroyed", [("Type", eventValue(itemInstance.getId())), ("AuxType", eventValue(int16(itemInstance.getAuxValue()))), ("DestructionMethodType", eventValue(a2))])

proc fireEventItemDropped(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance) {.impl: "minecrafteventing_fireEventItemDropped".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("ItemDropped", [("Type", eventValue(itemInstance.getId())), ("AuxType", eventValue(int16(itemInstance.getAuxValue())))])

proc fireEventItemSmelted(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance, itemInstance2: ItemInstance) {.impl: "minecrafteventing_fireEventItemSmelted".} =
  achievementsOnItemSmelted(player, itemInstance)
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("ItemSmelted", [("Type", eventValue(itemInstance.getId())), ("AuxType", eventValue(int16(itemInstance.getAuxValue()))), ("FuelSourceItemType", eventValue(itemInstance2.getId())), ("FuelSourceAuxType", eventValue(int16(itemInstance2.getAuxValue())))])

proc fireEventItemUsed(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance, minecraftEventingUseMethod: MinecraftEventingUseMethod) {.impl: "minecrafteventing_fireEventItemUsed".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("ItemUsed", [("Type", eventValue(itemInstance.getId())), ("AuxType", eventValue(int16(itemInstance.getAuxValue()))), ("ItemUseMethod", eventValue(uint32(int32(minecraftEventingUseMethod)))), ("Count", eventValue(1'i32))])

proc fireEventItemEnchanted(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance, a2: uint64) {.impl: "minecrafteventing_fireEventItemEnchanted".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("ItemEnchanted", [("Type", eventValue(itemInstance.getId())), ("AuxType", eventValue(int16(itemInstance.getAuxValue())))])

proc fireEventItemNamed(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance) {.impl: "minecrafteventing_fireEventItemNamed".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("ItemNamed", [("Type", eventValue(itemInstance.getId()))])

proc fireEventTradeCompleted(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance, itemInstance2: ItemInstance, itemInstance3: ItemInstance) {.impl: "minecrafteventing_fireEventTradeCompleted".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      let emerald = int32(Item.mEmerald.id)
      var emeralds = uint32(itemInstance.count)
      if itemInstance.getId() != emerald:
        emeralds = 0
      if itemInstance2.getId() == emerald:
        emeralds = emeralds + uint32(itemInstance2.count)
      if itemInstance3.getId() == emerald:
        emeralds = emeralds + uint32(itemInstance3.count)
      let enchants = itemInstance3.getEnchantsFromUserData().getAllEnchants()
      var props = @[("ItemTypeA", eventValue(itemInstance.getId())), ("ItemAuxTypeA", eventValue(int16(itemInstance.getAuxValue()))), ("ItemTypeB", eventValue(itemInstance2.getId())), ("ItemAuxTypeB", eventValue(int16(itemInstance2.getAuxValue()))), ("ItemResult", eventValue(itemInstance3.getId())), ("ItemResultAux", eventValue(int16(itemInstance3.getAuxValue()))), ("ItemResultEnchantCount", eventValue(uint32(enchants.len)))]
      for i in 0 ..< 3:
        let typeName = Util.format("ItemResultEnchantType%c", [fmtArg(int32(0x41 + i))])
        let levelName = Util.format("ItemResultEnchantLevel%c", [fmtArg(int32(0x41 + i))])
        if i < enchants.len:
          props.add (typeName, eventValue(uint32(enchants[i].getEnchantType())))
          props.add (levelName, eventValue(enchants[i].getEnchantLevel()))
        else:
          props.add (typeName, eventValue(-1'i32))
          props.add (levelName, eventValue(-1'i32))
      props.add ("TradeCount", eventValue(1'i32))
      props.add ("EmeraldCount", eventValue(emeralds))
      eventing.recordLocalEvent("ItemTraded", props)

proc fireEventJukeboxUsed(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance) {.impl: "minecrafteventing_fireEventJukeboxUsed".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("JukeboxUsed", [("DiscItemType", eventValue(itemInstance.getId()))])

proc fireEventMenuShown(T: typedesc[MinecraftEventing], player: Player, a1: uint32, a2: uint32) {.impl: "minecrafteventing_fireEventMenuShown".} =
  discard

proc fireEventMobKilled(T: typedesc[MinecraftEventing], player: Player, entity: Entity, mob: Mob, a3: uint32) {.impl: "minecrafteventing_fireEventMobKilled".} =
  achievementsOnMobKilled(player, mob)
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      var weapon = initItemInstance()
      if entity != nil and entity.hasCategory(EntityCategory(2)):
        discard weapon.assign(Mob(entity).getCarriedItem()[])
      var head = initItemInstance()
      var feet = initItemInstance()
      var legs = initItemInstance()
      var torso = initItemInstance()
      if entity != nil and entity.hasCategory(EntityCategory(1)):
        discard head.assign(Mob(entity).getArmor(ArmorSlot(0))[])
        discard feet.assign(Mob(entity).getArmor(ArmorSlot(3))[])
        discard legs.assign(Mob(entity).getArmor(ArmorSlot(2))[])
        discard torso.assign(Mob(entity).getArmor(ArmorSlot(1))[])
      eventing.recordLocalEvent("MobKilled", [("MobType", eventValue(EntityClassTree.getEntityTypeIdLegacy(EntityType(mob.getEntityTypeId())))), ("KillMethodType", eventValue(a3)), ("WeaponType", eventValue(weapon.getId())), ("IsMonster", eventValue(mob.hasCategory(EntityCategory(4)))), ("ArmorHeadId", eventValue(head.getId())), ("ArmorHeadAuxType", eventValue(int32(int16(head.getAuxValue())))), ("ArmorFeetId", eventValue(feet.getId())), ("ArmorFeetAuxType", eventValue(int32(int16(feet.getAuxValue())))), ("ArmorLegsId", eventValue(legs.getId())), ("ArmorLegsAuxType", eventValue(int32(int16(legs.getAuxValue())))), ("ArmorTorsoId", eventValue(torso.getId())), ("ArmorTorsoAuxType", eventValue(int32(int16(torso.getAuxValue())))), ("PlayerIsHiddenFrom", eventValue(player.isHiddenFrom(mob)))])

proc fireEventBossKilled(T: typedesc[MinecraftEventing], player: Player, a1: int32, a2: int64, a3: int32) {.impl: "minecrafteventing_fireEventBossKilled".} =
  achievementsOnBossKilled(player, a3)
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("BossKilled", [("BossType", eventValue(a3)), ("PartySize", eventValue(a1)), ("BossUniqueId", eventValue(a2))])

proc fireEventEntitySpawned(T: typedesc[MinecraftEventing], player: Player, mob: Mob, mobSpawnMethod: MobSpawnMethod) {.impl: "minecrafteventing_fireEventEntitySpawned".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("EntitySpawned", [("MobType", eventValue(EntityClassTree.getEntityTypeIdLegacy(EntityType(mob.getEntityTypeId())))), ("SpawnType", eventValue(uint32(int32(mobSpawnMethod))))])

proc fireEventFileTransmissionState(T: typedesc[MinecraftEventing], minecraftEventingFileTransmissionDirection: MinecraftEventingFileTransmissionDirection, minecraftEventingFileTransmissionState: MinecraftEventingFileTransmissionState, minecraftEventingFileTransmissionType: MinecraftEventingFileTransmissionType, a3: string, a4: uint64, a5: float64) {.impl: "minecrafteventing_fireEventFileTransmissionState".} =
  discard

proc fireEventEntityInteracted(T: typedesc[MinecraftEventing], player: Player, a1: int32, minecraftEventingInteractionType: MinecraftEventingInteractionType) {.impl: "minecrafteventing_fireEventEntityInteracted".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("MobInteracted", [("MobType", eventValue(a1)), ("InteractionType", eventValue(uint32(int32(minecraftEventingInteractionType))))])

proc fireEventAgentCommand(T: typedesc[MinecraftEventing], player: Player, a1: int32, a2: int32, a3: string, a4: string, a5: string) {.impl: "minecrafteventing_fireEventAgentCommand".} =
  discard

proc fireEventAgentCreated(T: typedesc[MinecraftEventing], player: Player) {.impl: "minecrafteventing_fireEventAgentCreated".} =
  discard

proc fireEventPlayerTravelled(self: MinecraftEventing, player: Player, a1: float32) {.impl: "minecrafteventing_fireEventPlayerTravelled".} =
  if player == nil or not player.isLocalPlayer() or player.getEventing() == nil:
    return
  var mobType = 0'i32
  var travelMethod: uint32
  if player.isRiding():
    mobType = int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(player.getRide().getEntityTypeId())))
    travelMethod = 6
  elif player.isFrostWalking():
    travelMethod = 10
  elif player.isInWater():
    travelMethod = 1
  elif player.isInLava():
    travelMethod = 4
  elif player.onLadder(true):
    travelMethod = 3
  elif player.abilities.getBool(Abilities.FLYING):
    travelMethod = 5
  elif player.isSneaking():
    travelMethod = 7
  elif player.isSprinting():
    travelMethod = 8
  elif player.isBouncing():
    travelMethod = 9
  elif player.onGround:
    travelMethod = 0
  else:
    travelMethod = 2
  let blockPos = initBlockPos(player.pos)
  let biome = player.getRegion().getBiome(blockPos)
  var hasBuff = true
  if not player.hasEffect(MobEffect.MOVEMENT_SLOWDOWN):
    hasBuff = player.hasEffect(MobEffect.MOVEMENT_SPEED)
  self.setCommonProperty("Biome", eventValue(biome.id))
  achievementsOnTravelled(player, biome.id)

  let newBiome = 0'i32
  let pos = player.getPos()
  self.recordLocalEvent("PlayerTravelled", [("TravelMethodType", eventValue(travelMethod)), ("MobType", eventValue(mobType)),
    ("HasRelevantBuff", eventValue(hasBuff)),
    ("WorldFeature", eventValue(int32(cast[int8](player.getCurrentStructureFeature() and 0xff))))],
    [("NewBiome", 3'i32, eventValue(newBiome)), ("MetersTravelled", 1'i32, eventValue(a1)),
    ("PosAvgX", 4'i32, eventValue(pos.x)), ("PosAvgY", 4'i32, eventValue(pos.y)), ("PosAvgZ", 4'i32, eventValue(pos.z))])

proc hasNeverVisitedBiome(self: MinecraftEventing, a0: int32): bool {.impl: "minecrafteventing_hasNeverVisitedBiome".} =
  let biome = if a0 < 0x80: a0 else: a0 - 0x80
  for visited in self.visitedBiomes:
    if visited == biome:
      return false
  self.visitedBiomes.add biome
  true

proc fireEventPlayerTeleported(T: typedesc[MinecraftEventing], player: Player, a1: float32, minecraftEventingTeleportationCause: MinecraftEventingTeleportationCause, a3: int32) {.impl: "minecrafteventing_fireEventPlayerTeleported".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("PlayerTeleported", [("TeleportationCause", eventValue(uint32(int32(minecraftEventingTeleportationCause)))), ("TeleportationItem", eventValue(EntityClassTree.getEntityTypeIdLegacy(EntityType(a3)))), ("MetersTravelled", eventValue(a1))])

proc fireEventPlayerBounced(T: typedesc[MinecraftEventing], player: Player, fullBlock: FullBlock, a2: int32) {.impl: "minecrafteventing_fireEventPlayerBounced".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("PlayerBounced", [("Type", eventValue(fullBlock.id.value)), ("AuxType", eventValue(fullBlock.data)), ("BounceHeight", eventValue(a2))])

proc fireEventPlayerDied(T: typedesc[MinecraftEventing], player: Player, a1: int32, a2: int32) {.impl: "minecrafteventing_fireEventPlayerDied".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("PlayerDied", [("Cause", eventValue(a2)), ("KillerEntity", eventValue(a1))])

proc fireEventPlayerSaved(T: typedesc[MinecraftEventing], player: Player) {.impl: "minecrafteventing_fireEventPlayerSaved".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("PlayerSaved", [])

proc fireEventPortalBuilt(T: typedesc[MinecraftEventing], player: Player, dimensionId: DimensionId) {.impl: "minecrafteventing_fireEventPortalBuilt".} =
  achievementsOnPortalBuilt(player)
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("PortalBuilt", [("Type", eventValue(int32(dimensionId)))])

proc fireEventPortalUsed(T: typedesc[MinecraftEventing], player: Player, dimensionId: DimensionId, dimensionId2: DimensionId) {.impl: "minecrafteventing_fireEventPortalUsed".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("PortalUsed", [("ToDim", eventValue(int32(dimensionId)))])
      eventing.setCommonProperty("Dim", eventValue(int32(dimensionId)))

proc fireEventPotionBrewed(T: typedesc[MinecraftEventing], player: Player, itemInstance: ItemInstance, a2: uint32) {.impl: "minecrafteventing_fireEventPotionBrewed".} =
  achievementsOnPotionBrewed(player, itemInstance)
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("PotionBrewed", [("Type", eventValue(itemInstance.getId())), ("AuxType", eventValue(int16(itemInstance.getAuxValue()))), ("Count", eventValue(a2))])

proc fireEventCauldronUsed(T: typedesc[MinecraftEventing], player: Player, a1: int16, a2: uint32, a3: int16) {.impl: "minecrafteventing_fireEventCauldronUsed".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      let item = player.getSelectedItem()[]
      eventing.recordLocalEvent("CauldronUsed", [("CauldronLevel", eventValue(a3)), ("ContentsType", eventValue(a1)), ("DyeColor", eventValue(a2)), ("ItemUsedId", eventValue(item.getId())), ("ItemUsedAuxType", eventValue(int32(int16(item.getAuxValue()))))])

proc fireEventSpecialMobBuilt(T: typedesc[MinecraftEventing], player: Player, mob: Mob) {.impl: "minecrafteventing_fireEventSpecialMobBuilt".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("SpecialMobBuilt", [("Type", eventValue(EntityClassTree.getEntityTypeIdLegacy(EntityType(mob.getEntityTypeId()))))])

proc fireEventConnectionFailed(self: MinecraftEventing, minecraftEventingConnectionFailureReason: MinecraftEventingConnectionFailureReason) {.impl: "minecrafteventing_fireEventConnectionFailed".} =
  discard

proc fireEventSignInToXboxLive(self: MinecraftEventing, a0: string, a1: bool, minecraftEventingSignInStage: MinecraftEventingSignInStage) {.impl: "minecrafteventing_fireEventSignInToXboxLive".} =
  discard

proc fireEventSignOutOfXboxLive(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventSignOutOfXboxLive".} =
  discard

proc fireEventSignInEdu(self: MinecraftEventing, a0: string, minecraftEventingEduSignInStage: MinecraftEventingEduSignInStage, a2: string) {.impl: "minecrafteventing_fireEventSignInEdu".} =
  discard

proc fireEventVehicleExited(T: typedesc[MinecraftEventing], player: Player, a1: uint32, a2: uint64) {.impl: "minecrafteventing_fireEventVehicleExited".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      var rideType = 0'i32
      if player.getRide() != nil:
        rideType = int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(player.getRide().getEntityTypeId())))
      eventing.recordLocalEvent("VehicleExited", [("TravelMethodID", eventValue(0'i32)), ("MobType", eventValue(rideType)), ("FurthestAxisMetersTravelled", eventValue(a1)), ("TripDurationMinutes", eventValue(uint32(a2 and 0xffffffff'u64)))])

proc fireEventCaravanChanged(T: typedesc[MinecraftEventing], mob: Mob, a1: int32) {.impl: "minecrafteventing_fireEventCaravanChanged".} =
  let holder = mob.getLeashHolder()
  let entity = mob.getRegion().getLevel2().fetchEntity(holder, false)
  if entity != nil and entity.hasCategory(EntityCategory(1)):
    let player = Player(entity)
    if player.isLocalPlayer():
      let eventing = player.getEventing()
      if eventing != nil:
        eventing.recordLocalEvent("CaravanChanged", [("MobType", eventValue(EntityClassTree.getEntityTypeIdLegacy(EntityType(mob.getEntityTypeId())))), ("CaravanSize", eventValue(a1))])

proc fireEventWorldGenerated(self: MinecraftEventing, a0: string, levelSettings: LevelSettings, a2: bool) {.impl: "minecrafteventing_fireEventWorldGenerated".} =
  self.achievementsValid = not levelSettings.achievementsWillBeDisabledOnLoad()
  self.setCommonProperty("Cheevos", eventValue(self.achievementsValid or self.achievementsAlways))
  self.recordLocalEvent("WorldGenerated", [("WorldSeed", eventValue(levelSettings.getSeed())), ("Mode", eventValue(uint32(int32(levelSettings.getGameType())))), ("SaveId", eventValue(a0)), ("fromTemplate", eventValue(a2))])

proc fireEventWorldLoaded(T: typedesc[MinecraftEventing], player: Player, level: Level, resourcePackManager: ResourcePackManager, resourcePacksInfoData: var ResourcePacksInfoData) {.impl: "minecrafteventing_fireEventWorldLoaded".} =
  if player == nil or not player.isLocalPlayer() or player.getEventing() == nil:
    return
  let levelData = level.getLevelData()
  let addons = resourcePackManager.getStack(ResourcePackStackType(2))
  let textures = resourcePackManager.getStack(ResourcePackStackType(1))
  MinecraftEventing.fireEventSetValidForAchievements(player, not levelData.achievementsWillBeDisabledOnLoad())
  let eventing = player.getEventing()
  eventing.setCommonProperty("Mode", eventValue(uint32(int32(levelData.getGameType()))))
  eventing.setCommonProperty("Dim", eventValue(uint32(int32(player.getDimensionId()))))
  var props = @[("WorldSeed", eventValue(levelData.getSeed())), ("ContainsAddons", eventValue(addons.stack.len != 0)),
    ("ContainsTextures", eventValue(textures.stack.len != 0))]

  props.add ("RequiredHostTexturesToJoin", JsonValue())
  if levelData.getPremiumTemplatePackId().len != 0:
    props.add ("WorldTemplateId", eventValue(levelData.getPremiumTemplatePackId()))
  eventing.recordLocalEvent("WorldLoaded", props)

proc fireEventSetValidForAchievements(T: typedesc[MinecraftEventing], player: Player, a1: bool) {.impl: "minecrafteventing_fireEventSetValidForAchievements".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.achievementsValid = a1
      eventing.setCommonProperty("Cheevos", eventValue(eventing.achievementsAlways or a1))

proc fireEventWorldUnloaded(T: typedesc[MinecraftEventing], player: Player, levelData: LevelData, a2: uint32) {.impl: "minecrafteventing_fireEventWorldUnloaded".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("WorldUnloaded", [("WorldSeed", eventValue(levelData.getSeed())), ("SaveId", eventValue(MceUUID().asString())), ("UnloadReason", eventValue(a2))])

proc fireEventAwardAchievement(T: typedesc[MinecraftEventing], player: Player, minecraftEventingAchievementIds: MinecraftEventingAchievementIds) {.impl: "minecrafteventing_fireEventAwardAchievement".} =
  if player != nil and player.isLocalPlayer():
    let eventing = player.getEventing()
    if eventing != nil:
      eventing.recordLocalEvent("AwardAchievement", [("AchievementID", eventValue(uint32(int32(minecraftEventingAchievementIds)))), ("AchievementCount", eventValue(1'i32))])

proc fireEventPositionCommand(T: typedesc[MinecraftEventing], player: Player, a1: bool) {.impl: "minecrafteventing_fireEventPositionCommand".} =
  discard

proc fireEventMultiplayerRoundStart(T: typedesc[MinecraftEventing], player: Player, level: Level, a2: string, a3: int32, a4: string, a5: int32, realmsWorld: RealmsWorld) {.impl: "minecrafteventing_fireEventMultiplayerRoundStart".} =
  discard

proc fireEventMultiplayerRoundEnd(T: typedesc[MinecraftEventing], player: Player, a1: int32) {.impl: "minecrafteventing_fireEventMultiplayerRoundEnd".} =
  discard

proc fireEventCaravanChanged(T: typedesc[MinecraftEventing], player: Player, a1: int32, a2: int32) {.impl: "minecrafteventing_fireEventCaravanChangedV2".} =
  discard

proc fireEventMultiplayerConnectionStateChanged(self: MinecraftEventing, a0: bool, a1: string, a2: string, a3: uint32, a4: uint32, a5: uint32, a6: string) {.impl: "minecrafteventing_fireEventMultiplayerConnectionStateChanged".} =
  discard

proc fireEventStartWorld(self: MinecraftEventing, minecraftEventingNetworkType: MinecraftEventingNetworkType, a1: string) {.impl: "minecrafteventing_fireEventStartWorld".} =
  discard

proc anonymizeIPAddress(T: typedesc[MinecraftEventing], a0: string): string {.impl: "minecrafteventing_anonymizeIPAddress".} =
  for c in a0:
    if c != '.' and not (c >= '0' and c <= '9'):

      var colon = -1
      for i in 0 ..< a0.len:
        if a0[i] == ':':
          colon = i
          break
      if colon >= 0:
        return ""
      return a0
  var dot = -1
  for i in countdown(a0.len - 1, 0):
    if a0[i] == '.':
      dot = i
      break
  if dot < 0:

    return ""
  if dot <= 4:
    return ""
  let tail = if dot + 4 < a0.len: a0[dot + 4 .. ^1] else: ""
  a0[0 ..< dot] & ".0" & tail

proc fireEventJoinCanceled(self: MinecraftEventing, loadingState: LoadingState) {.impl: "minecrafteventing_fireEventJoinCanceled".} =
  discard

proc fireEventFirstTimeClientOpen(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventFirstTimeClientOpen".} =
  discard

proc fireEventStartClient(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventStartClient".} =
  discard

proc fireEventAppPaused(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventAppPaused".} =
  discard

proc fireEventAppSuspended(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventAppSuspended".} =
  discard

proc fireEventAppResumed(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventAppResumed".} =
  self.playerSessionId = CryptoRandom.generateUUID().asString()
  self.setCommonProperty("AppSessionID", eventValue(self.playerSessionId))

proc fireEventFocusGained(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventFocusGained".} =
  discard

proc fireEventFocusLost(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventFocusLost".} =
  discard

proc fireEventAppConfigurationChanged(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventAppConfigurationChanged".} =
  discard

proc fireEventHardwareInfo(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventHardwareInfo".} =
  discard

proc fireEventGameSessionStart(T: typedesc[MinecraftEventing], player: Player, clientInstance: ClientInstance, level: Level, a3: string) {.impl: "minecrafteventing_fireEventGameSessionStart".} =
  discard

proc fireEventWorldFilesListed(T: typedesc[MinecraftEventing], a0: uint64, a1: uint64, a2: uint64, a3: uint64) {.impl: "minecrafteventing_fireEventWorldFilesListed".} =
  discard

proc fireEventStorage(self: MinecraftEventing, a0: int32, a1: string) {.impl: "minecrafteventing_fireEventStorage".} =
  discard

proc fireEventPerformanceMetrics(self: MinecraftEventing, profilerLiteTelemetry: ProfilerLiteTelemetry) {.impl: "minecrafteventing_fireEventPerformanceMetrics".} =
  discard

proc fireEventOptionsUpdated(self: MinecraftEventing, options: Options, inputMode: InputMode, a2: bool) {.impl: "minecrafteventing_fireEventOptionsUpdated".} =
  discard

proc fireEventScreenChanged(self: MinecraftEventing, a0: string, a1: HashMap[string, string]) {.impl: "minecrafteventing_fireEventScreenChanged".} =
  discard

proc fireEventNewStoreContentCheckCompleted(self: MinecraftEventing, a0: string, a1: bool) {.impl: "minecrafteventing_fireEventNewStoreContentCheckCompleted".} =
  discard

proc fireEventApiInit(self: MinecraftEventing, a0: float32, a1: uint64) {.impl: "minecrafteventing_fireEventApiInit".} =
  discard

proc fireEventPlayerTransform(T: typedesc[MinecraftEventing], player: Player) {.impl: "minecrafteventing_fireEventPlayerTransform".} =
  discard

proc fireEventPlayerJoin(T: typedesc[MinecraftEventing], player: Player) {.impl: "minecrafteventing_fireEventPlayerJoin".} =
  discard

proc fireEventPlayerLeave(T: typedesc[MinecraftEventing], player: Player) {.impl: "minecrafteventing_fireEventPlayerLeave".} =
  discard

proc fireEventPlayerMessageSay(self: MinecraftEventing, a0: string, a1: string) {.impl: "minecrafteventing_fireEventPlayerMessageSay".} =
  discard

proc fireEventPlayerMessage(self: MinecraftEventing, a0: string, a1: string, a2: string, a3: string) {.impl: "minecrafteventing_fireEventPlayerMessage".} =
  discard

proc fireEventPlayerMessageTell(self: MinecraftEventing, a0: string, a1: string, a2: string) {.impl: "minecrafteventing_fireEventPlayerMessageTell".} =
  discard

proc fireEventPlayerMessageChat(self: MinecraftEventing, a0: string, a1: string) {.impl: "minecrafteventing_fireEventPlayerMessageChat".} =
  discard

proc fireEventChunkLoaded(self: MinecraftEventing, levelChunk: LevelChunk) {.impl: "minecrafteventing_fireEventChunkLoaded".} =
  discard

proc fireEventChunkUnloaded(self: MinecraftEventing, levelChunk: LevelChunk) {.impl: "minecrafteventing_fireEventChunkUnloaded".} =
  discard

proc fireEventChunkChanged(self: MinecraftEventing, levelChunk: LevelChunk) {.impl: "minecrafteventing_fireEventChunkChanged".} =
  discard

proc fireEventUploadSkin(self: MinecraftEventing, a0: string, a1: string) {.impl: "minecrafteventing_fireEventUploadSkin".} =
  discard

proc fireEventStoreOfferPurchaseAttempt(self: MinecraftEventing, a0: string, offer: var Offer) {.impl: "minecrafteventing_fireEventStoreOfferPurchaseAttempt".} =
  discard

proc fireEventPurchaseAttempt(self: MinecraftEventing, a0: string, a1: string, a2: string, a3: string) {.impl: "minecrafteventing_fireEventPurchaseAttempt".} =
  discard

proc fireEventStoreOfferPurchaseResolved(self: MinecraftEventing, a0: string, minecraftEventingPurchaseStage: MinecraftEventingPurchaseStage, minecraftEventingPurchaseResult: MinecraftEventingPurchaseResult, offer: var Offer) {.impl: "minecrafteventing_fireEventStoreOfferPurchaseResolved".} =
  discard

proc fireEventPurchaseResolved(self: MinecraftEventing, a0: string, a1: string, a2: string, a3: string, minecraftEventingPurchaseStage: MinecraftEventingPurchaseStage, minecraftEventingPurchaseResult: MinecraftEventingPurchaseResult) {.impl: "minecrafteventing_fireEventPurchaseResolved".} =
  discard

proc saveLicenseCensusInfo(self: MinecraftEventing, a0: string, a1: int32) {.impl: "minecrafteventing_saveLicenseCensusInfo".} =
  discard

proc fireEventLicenseCensus(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventLicenseCensus".} =
  discard

proc fireEventUgcDownloadStarted(self: MinecraftEventing, a0: string) {.impl: "minecrafteventing_fireEventUgcDownloadStarted".} =
  discard

proc fireEventUgcDownloadCompleted(self: MinecraftEventing, a0: string, a1: bool) {.impl: "minecrafteventing_fireEventUgcDownloadCompleted".} =
  discard

proc fireEventUgcServiceRequestStatus(self: MinecraftEventing, requestTelemetry: RequestTelemetry) {.impl: "minecrafteventing_fireEventUgcServiceRequestStatus".} =
  discard

proc fireEventTreatmentsSet(self: MinecraftEventing, a0: seq[string]) {.impl: "minecrafteventing_fireEventTreatmentsSet".} =
  discard

proc fireEventTreatmentsCleared(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventTreatmentsCleared".} =
  discard

proc fireEventPackPlayed(self: MinecraftEventing, resourcePack: ResourcePack, a1: int32, a2: int32) {.impl: "minecrafteventing_fireEventPackPlayed".} =
  discard

proc fireEventRespondedToAcceptContent(self: MinecraftEventing, resourcePacksInfoData: ResourcePacksInfoData, a1: bool) {.impl: "minecrafteventing_fireEventRespondedToAcceptContent".} =
  discard

proc fireEventNewUserPackDetected(self: MinecraftEventing, packManifest: PackManifest, a1: bool, a2: string) {.impl: "minecrafteventing_fireEventNewUserPackDetected".} =
  discard

proc fireEventPackImportStage(self: MinecraftEventing, packType: PackType, a1: string, a2: string, a3: string, a4: string, a5: int32, a6: int32, a7: bool, a8: string) {.impl: "minecrafteventing_fireEventPackImportStage".} =
  discard

proc fireEventPackImportStarted(self: MinecraftEventing, packManifest: PackManifest) {.impl: "minecrafteventing_fireEventPackImportStarted".} =
  discard

proc fireEventPackHashChanged(self: MinecraftEventing, packManifest: PackManifest) {.impl: "minecrafteventing_fireEventPackHashChanged".} =
  discard

proc fireEventPackImportedCompleted(self: MinecraftEventing, packManifest: PackManifest, a1: bool, a2: string) {.impl: "minecrafteventing_fireEventPackImportedCompleted".} =
  discard

proc fireEventPackUpgradeAttempt(self: MinecraftEventing, packManifest: PackManifest, packReport: PackReport) {.impl: "minecrafteventing_fireEventPackUpgradeAttempt".} =
  discard

proc fireEventNpcPropertiesUpdated(self: MinecraftEventing, npc: Npc) {.impl: "minecrafteventing_fireEventNpcPropertiesUpdated".} =
  discard

proc fireEventBoardTextUpdated(self: MinecraftEventing, chalkboardBlockEntity: ChalkboardBlockEntity) {.impl: "minecrafteventing_fireEventBoardTextUpdated".} =
  discard

proc fireTextToSpeechToggled(self: MinecraftEventing, a0: bool) {.impl: "minecrafteventing_fireTextToSpeechToggled".} =
  discard

proc fireEventCameraUsed(self: MinecraftEventing, a0: bool) {.impl: "minecrafteventing_fireEventCameraUsed".} =
  discard

proc fireEventPortfolioExported(self: MinecraftEventing, a0: int32, a1: int32) {.impl: "minecrafteventing_fireEventPortfolioExported".} =
  discard

proc fireEventWorldExported(T: typedesc[MinecraftEventing], a0: int64, a1: uint64) {.impl: "minecrafteventing_fireEventWorldExported".} =
  discard

proc fireEventWorldImported(T: typedesc[MinecraftEventing], a0: int64, a1: uint64) {.impl: "minecrafteventing_fireEventWorldImported".} =
  discard

proc fireGlobalResourcePackCrashRecovery(T: typedesc[MinecraftEventing], resourcePack: ResourcePack, mceUUID: MceUUID, a2: int32) {.impl: "minecrafteventing_fireGlobalResourcePackCrashRecovery".} =
  discard

proc fireEventRegionalPopupShown(self: MinecraftEventing) {.impl: "minecrafteventing_fireEventRegionalPopupShown".} =
  discard

proc fireEventStructureGenerated(self: MinecraftEventing, structureFeatureType: StructureFeatureType, a1: int32, a2: int32, a3: int32, a4: seq[StructurePiece]) {.impl: "minecrafteventing_fireEventStructureGenerated".} =
  discard

proc fireRemixModelExportEvent(self: MinecraftEventing, remixExportData: RemixExportData, minecraftEventingExportOutcome: MinecraftEventingExportOutcome) {.impl: "minecrafteventing_fireRemixModelExportEvent".} =
  discard

proc fireTokenRequestEvent(self: MinecraftEventing, a0: string, minecraftEventingAuthenticationOutcome: MinecraftEventingAuthenticationOutcome) {.impl: "minecrafteventing_fireTokenRequestEvent".} =
  discard

proc fireRemixAuthenticationEvent(self: MinecraftEventing, minecraftEventingAuthenticationOutcome: MinecraftEventingAuthenticationOutcome) {.impl: "minecrafteventing_fireRemixAuthenticationEvent".} =
  discard

proc fireRemixAccountCreationEvent(self: MinecraftEventing, minecraftEventingAuthenticationOutcome: MinecraftEventingAuthenticationOutcome) {.impl: "minecrafteventing_fireRemixAccountCreationEvent".} =
  discard

proc fireEventAssertFailed(self: MinecraftEventing, a0: var string) {.impl: "minecrafteventing_fireEventAssertFailed".} =
  discard
