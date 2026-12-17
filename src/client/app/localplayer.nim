import gamemath
import api
import game/achievements/progress
import game/entity/entitytypes
from game/entity/entity import tryDrop
import game/inventory/containertrace

proc signOf(v: float32): float32 =
  if 0.0'f32 < v:
    1.0'f32
  elif v < 0.0'f32:
    -1.0'f32
  else:
    0.0'f32

proc construct(self: LocalPlayer, clientInstance: ClientInstance, level: Level, a2: string, gameType: GameType, networkIdentifier: NetworkIdentifier, mceUUID: MceUUID, certificate: Certificate) {.impl: "localplayer_construct".} =
  construct(Player(self), level, clientInstance.getServerData().getPacketSender(), gameType, networkIdentifier, newClientSkinInfoData(), mceUUID, certificate, nil)
  self.inventoryMenu = newInventoryMenu(self, self.getSupplies().getInventoryContainer())
  self.portalEffectTime = 0'f32
  self.oPortalEffectTime = 0'f32
  self.clientInstance = clientInstance
  self.loadingState = 2
  self.unk125c = 1'f32
  self.lastHmdAngle = 0
  self.unk1260 = 0
  self.unk126c = 0
  self.unk1268 = 0
  self.unk1272 = false
  self.unk1270 = false
  self.framewiseStopped = false
  self.unk1278 = 0
  self.unk1274 = 0
  self.unk1280 = 0
  self.unk127c = 0
  self.unk1288 = 0
  self.unk1284 = 0
  self.unk1290 = 0
  self.unk128c = 0
  self.unk1298 = 0
  self.unk1294 = 0
  self.unk129c = 0
  self.autoJumpEnabled = true
  self.unk12a4 = 0
  self.jumpRidingScale = 0
  construct(self.lastSentItem)
  self.preloadingProgress = 0
  self.unk12d8 = 0
  self.pendingBoatInput = false
  self.pendingMinecartInput = false
  self.tickCounter = 0
  self.unk12f0 = 0
  self.unk12ec = 0
  for item in self.lastSentArmor.mitems:
    construct(item)
  construct(self.lastSentOffhand)
  self.lastLinkedSlots = newSeq[int32](self.getSupplies().getLinkedSlotsCount())
  for slot in self.lastLinkedSlots.mitems:
    slot = -1
  self.rideStartPos = Vec3(x: 0, y: 0, z: 0)
  self.regionListeners = @[]
  self.headBob = Vec2(x: 0, y: 0)
  self.headBobOld.x = 0
  self.unk1410 = 0
  self.headBobOld.y = 0
  self.levitationStartY = 0
  self.unk141c = 1
  self.unk1420 = false
  self.leavingLevel = false
  self.teacher = false
  for item in self.armorSnapshot.mitems:
    construct(item)
  self.vrMoveAngle = 0
  self.structureFeature = 0
  construct(self.activatedItem)
  MinecraftEventing.fireEventWorldLoaded(self, level, self.clientInstance.getResourcePackManager(), self.clientInstance.getResourcePacksInfoData())
  if a2.len != 0:
    self.setName(a2)
  let viewDistance = self.clientInstance.getOptions().getViewDistanceChunks()
  self.requestChunkRadius(uint32(viewDistance))
  const generatorNames = ["Legacy", "Overworld", "Flat", "Nether", "TheEnd", "Undefined"]
  MinecraftEventing.fireEventGameSessionStart(self, self.clientInstance, level, generatorNames[int32(level.getLevelData().getGenerator())])
  for item in self.armorSnapshot.mitems:
    item = initItemInstance()
  self.activationOffsetX = 0
  self.activationOffsetY = 0
  self.itemActivationTicks = 0

proc requestChunkRadius(self: LocalPlayer, a0: uint32) {.impl: "localplayer_requestChunkRadius".} =
  if not self.getLevel().isClientSide():
    self.setChunkRadius(a0)
  else:
    self.packetSender.send(RequestChunkRadiusPacket(unk4: 2, unk8: 1, radius: cast[int32](a0)))

proc initializeComponents(self: LocalPlayer, entityInitializationMethod: EntityInitializationMethod, variantParameterList: VariantParameterList) {.impl: "localplayer_initializeComponents".} =
  Player_initializeComponents(self, entityInitializationMethod, variantParameterList)
  if not self.initialized:
    self.unk129c = 0
    self.unk1240 = 0
    self.unk1244 = 0
    self.unk1248 = 0
    self.unk124c = 0
    discard self.lastSentItem.assign(self.getSelectedItem()[])

proc destruct(self: LocalPlayer) {.impl: "localplayer_destruct".} =
  self.clientInstance.getInput().getMoveTurnInput().clearInputState()
  self.regionListeners.setLen(0)
  self.lastLinkedSlots.setLen(0)
  InventoryMenu_destruct(self.inventoryMenu)
  Player_destruct(self)

proc input(self: LocalPlayer) {.impl: "localplayer_input".} =
  discard self.clientInstance.getInput().getMoveTurnInput()

proc getClientInstance(self: LocalPlayer): ClientInstance {.impl: "localplayer_getClientInstance".} =
  self.clientInstance

proc smoothFlightAxis(value: float32, smooth: var float32, total: var float32): float32 =
  var v = value
  let old = smooth
  smooth = (v - old) * 0.5'f32 + old
  if (0'f32 < v and smooth < v) or (not (v >= 0'f32) and not (v >= smooth)):
    v = smooth
  total = total + v
  v * 10'f32

proc calculateFlight(self: LocalPlayer, a0: float32, a1: float32, a2: float32) {.impl: "localplayer_calculateFlight".} =
  if self.clientInstance.getHoloInput().isVRMode():
    self.flightDelta.x = a0 * 10'f32
    self.flightDelta.y = a1
    self.flightDelta.z = a2 * 10'f32
    return
  let mode = self.clientInstance.getCurrentInputMode()
  var sensitivity = self.clientInstance.getOptions().getGameSensitivity(mode) * 0.35'f32
  self.unk1274 = a0 + self.unk1274
  self.flightDelta.x = smoothFlightAxis((self.unk1274 - self.unk1278) * sensitivity, self.unk127c, self.unk1278)
  sensitivity = self.clientInstance.getOptions().getGameSensitivity(mode) * 0.35'f32

  self.flightDelta.y = smoothFlightAxis((self.unk1280 - self.unk1284) * sensitivity, self.unk1288, self.unk1284)
  sensitivity = self.clientInstance.getOptions().getGameSensitivity(mode) * 0.35'f32
  self.unk128c = a2 + self.unk128c
  self.flightDelta.z = smoothFlightAxis((self.unk128c - self.unk1290) * sensitivity, self.unk1294, self.unk1290)

proc getViewBlockRadius(self: LocalPlayer): int32 {.impl: "localplayer_getViewBlockRadius".} =
  self.getChunkRadius() shl 4

proc tickWorld(self: LocalPlayer, tick: Tick): int32 {.impl: "localplayer_tickWorld".} =
  var ticks: int32 = 1
  if self.loadingState != 0x200:
    ticks = Player_tickWorld(self, tick)
  if self.getLevel().isClientSide():
    self.getLevel().directTickEntities(self.getRegion())
  if self.loadingState == 2:
    self.preloadingProgress = float32(ticks) * 0.008771929889917374'f32
    if 0x68 < ticks and self.hasTeleportDestination:
      if not self.getLevel().isClientSide():
        self.clientInstance.onPlayerLoaded(self)
        self.respawn()
        self.stopLoading()

  elif self.loadingState == 4:
    self.preloadingProgress = float32(ticks) * 0.008771929889917374'f32
    if 0x68 < ticks and self.unkf98 == 0:
      self.loadingState = 0x10
      if self.getLevel().isClientSide():
        self.resetPos(false)
  elif self.loadingState == 0x200:
    self.preloadingProgress = float32(ticks)
    if ticks == 1:
      self.loadingState = 0x10
  self.tickCounter = self.tickCounter + 1
  if self.tickCounter mod 0x4b0'u64 == 0:
    MinecraftEventing.fireEventEndOfDay(self, self.getLevel())
  let options = self.clientInstance.getOptions()
  self.autoJumpEnabled = options.getAutoJump(self.clientInstance.getInput().getCurrentInputMode())
  ticks

proc outOfWorld(self: LocalPlayer) {.impl: "localplayer_outOfWorld".} =
  if not self.getLevel().isClientSide():
    let count = self.unk1180
    self.unk1180 = count +% 1
    if 9 < count:
      let source = newEntityDamageSource(EntityDamageCause(0xc))
      discard self.hurt(source, 4, true, false)
      self.unk1180 = 0
    if self.getHealth() < 1:
      let spawn = self.getSpawnPosition()
      if spawn.x == ftoi(self.posOld.x) and spawn.z == ftoi(self.posOld.z) and not self.unk112a:
        self.unk112a = true
        self.recheckSpawnPosition()
  else:
    self.unk1180 = 0

proc normalTick(self: LocalPlayer) {.impl: "localplayer_normalTick".} =
  if self.unk1420:
    let screen = self.clientInstance.getScreen()
    if screen.closeOnPlayerHurt():
      screen.leaveScreen()
    self.unk1420 = false
  if self.loadingState != 0x10:
    return
  if self.unkf98 != 0:
    return
  Player_normalTick(self)
  if self.pendingBoatInput and self.clientInstance.isInGame():
    self.clientInstance.getInput().updateInputMode(GamePlayInputMode(1))
    self.pendingBoatInput = false
  if self.pendingMinecartInput and self.clientInstance.isInGame():
    self.clientInstance.getInput().updateInputMode(GamePlayInputMode(4))
    self.pendingMinecartInput = false
  if not self.isAlive() and not self.clientInstance.isShowingMenu():
    self.respawnDimensionId = DimensionId(0)
    self.clientInstance.getScreenChooser().pushDeathScreen()
  if self.isRiding():
    let rx = self.pos.x - self.rideStartPos.x
    let ry = self.pos.y - self.rideStartPos.y
    let rz = self.pos.z - self.rideStartPos.z
    let distance = sqrt(rz * rz + rx * rx + ry * ry)
    if self.ride.hasCategory(EntityCategory(0x10100)) and 500.0'f32 <= distance and not (self.rideDistance >= 500.0'f32):
      MinecraftEventing.fireEventAwardAchievement(self, MinecraftEventingAchievementIds(0x1d))
      achievementsGrant(self, achOnARail)
    self.rideDistance = distance
  if not self.isAlive() or not self.isInWater() or not self.isUnderLiquid(MaterialType(5)):
    self.unk1410 = 0
  else:
    let ticks = self.unk1410
    self.unk1410 = ticks +% 1
    if 0x95f < ticks:
      MinecraftEventing.fireEventAwardAchievement(self, MinecraftEventingAchievementIds(0x3d))
  if not self.isAlive() or not self.hasEffect(MobEffect.LEVITATION) or self.unk11a8 != 0x40004c:
    self.levitationStartY = -1.0'f32
  elif not (0.0'f32 > self.levitationStartY):
    if 50.0'f32 <= self.pos.y - self.levitationStartY:
      MinecraftEventing.fireEventAwardAchievement(self, MinecraftEventingAchievementIds(0x40))
  else:
    self.levitationStartY = self.pos.y
  if self.isAlive() and self.isGliding():
    let speed = self.getSpeedInMetersPerSecond()
    if 40.0'f32 < speed:
      self.checkIfAchievedSuperSonic(speed)
  var inBoat = false
  if self.ride != nil:
    inBoat = self.ride.getEntityTypeId() == 0x5a
  if self.isRiding():
    if self.jumping:
      self.jumping = true
    var dismount = false
    if self.isInWater() and self.isUnderLiquid(MaterialType(5)) and
        EntityClassTree.isTypeInstanceOf(EntityType(self.ride.getEntityTypeId()), EntityType(0x100)):
      dismount = true
    elif not (inBoat or not self.jumping or self.ride.canPowerJump()):
      dismount = true
    if dismount:
      self.stopRiding(true, false)
  if not self.itemInUse.isNull():
    let selected {.cursor.} = self.getSupplies().getSelectedItem()[]
    if not selected.valid or selected.item == nil or selected.isNull() or not (selected == self.itemInUse):
      self.stopUsingItem()
    else:
      let before = self.itemUseDuration
      var left = before -% 1
      self.itemUseDuration = left
      if before < 0x1b and (left and 3) == 0:
        if self.getLevel().isClientSide():
          self.packetSender.send(EntityEventPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), eventId: 0x39,
            data: selected.getId()))
        left = self.itemUseDuration
      if left == 0:
        if not self.getLevel().isClientSide():
          self.completeUsingItem()
        else:
          self.packetSender.send(EntityEventPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), eventId: 9, data: 0))
  if not self.isSleeping():
    if not self.isRiding():
      var data: MoveEntityPacketData
      construct(data, self)
      if int32(self.positionMode) == 1 or self.sentPacketData[].distantEnough(data, self.getVelocity(), 1.0'f32):
        self.sendPosition()
        self.sentPacketData[] = data
    else:
      let sender = self.getLevel().getPacketSender()
      let packet = MovePlayerPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), pos: self.getPos(), rot: self.rot,
        yHeadRot: self.yHeadRot, mode: 3, onGround: self.onGround)
      if self.ride != nil:
        packet.ridingId = self.ride.getRuntimeID()
      sender.send(packet)
      let moveX = self.xxa
      let moveY = self.yya
      let jumping = self.jumping
      self.packetSender.send(PlayerInputPacket(unk4: 2, unk8: 1, move: Vec2(x: moveX, y: moveY), jumping: jumping,
        sneaking: self.isSneaking()))
  if self.getLevel().isClientSide():
    self.inventoryMenu.broadcastChanges()
    for i in 0 ..< 4:
      if not (self.armor[i] == self.lastSentArmor[i]):
        discard self.lastSentArmor[i].assign(self.armor[i])
        self.packetSender.send(ContainerSetSlotPacket(unk4: 2, unk8: 1, containerId: 0x78, slot: int32(i), hotbarSlot: 0,
          item: initItemInstance(self.armor[i]), selectSlot: 0))
    if self.hand[1] != self.lastSentOffhand:
      discard self.lastSentOffhand.assign(self.hand[1])
      let runtimeId = self.getRuntimeID()
      let selectedSlot = self.getSelectedItemSlot()
      self.packetSender.send(MobEquipmentPacket(unk4: 2, unk8: 1, runtimeId: runtimeId, item: initItemInstance(self.hand[1]), slot: 0,
        selectedSlot: selectedSlot, unk48: false, containerId: 0x77, slotByte: 0,
        selectedSlotByte: uint8(selectedSlot and 0xff), containerIdByte: 0x77))
    let linkedCount = self.getSupplies().getLinkedSlotsCount()
    for i in 0 ..< linkedCount:
      if i != self.getSupplies().getSelectedSlot().slot:
        if (int32(self.getSupplies().getSelectedSlot().containerId) and 0xff) != 0x7b and self.lastLinkedSlots[i] == -1:
          if self.getSupplies().getLinkedSlot(i) != -1:
            let item = self.getSupplies().getItem(self.getSupplies().getLinkedSlot(i), ContainerID(0))
            let linked = self.getSupplies().getLinkedSlot(i)
            self.packetSender.send(ContainerSetSlotPacket(unk4: 2, unk8: 1, containerId: 0x7a, slot: linked, hotbarSlot: i,
              item: initItemInstance(item), selectSlot: 0))
      self.lastLinkedSlots[i] = self.getSupplies().getLinkedSlot(i)
  let held {.cursor.} = self.getSupplies().getSelectedItem()[]
  let heldSlot = self.getSupplies().getSelectedSlot()
  if self.lastSentItem != held or self.unk12d8 != heldSlot.slot:
    discard self.lastSentItem.assign(held)
    self.unk12d8 = heldSlot.slot
    let runtimeId = self.getRuntimeID()
    let linked = self.getSupplies().getLinkedSlot(heldSlot.slot)
    let slot = self.unk12d8
    let container = uint8(int32(heldSlot.containerId) and 0xff)
    self.packetSender.send(MobEquipmentPacket(unk4: 2, unk8: 1, runtimeId: runtimeId, item: initItemInstance(self.lastSentItem), slot: linked,
      selectedSlot: slot, unk48: false, containerId: container, slotByte: uint8(linked and 0xff),
      selectedSlotByte: uint8(slot and 0xff), containerIdByte: container))
  self.updateArmorTypeHash()
  let showingMenu = self.clientInstance.isShowingMenu()
  checkContainerState(self, showingMenu)
  if not showingMenu:
    if self.getContainerManager() != nil and not LocalPlayer.containerErrorPosted:
      self.clientInstance.getGuiData().postError(1)
      LocalPlayer.containerErrorPosted = true
  if not self.framewiseStopped:
    self.unk125c = 1'f32
  self.framewiseStopped = false
  if 0 < self.itemActivationTicks:
    dec self.itemActivationTicks
    if self.itemActivationTicks == 0:
      self.activatedItem.setNull()

proc checkIfAchievedSuperSonic(self: LocalPlayer, a0: float32) {.impl: "localplayer_checkIfAchievedSuperSonic".} =
  let lead = a0 * -0.05'f32
  let other = self.getInterpolatedPosition(lead)
  let pos = self.pos
  let dx = other.x - pos.x
  let dy = other.y - pos.y
  let dz = other.z - pos.z
  let ix = ftoi(abs(dx))
  let iy = ftoi(abs(dy))
  let iz = ftoi(abs(dz))
  var direction = Vec3(x: 0, y: 0, z: 0)
  var axis: int32
  if ix > iy and ix > iz:
    direction.x = signOf(dx)
    axis = 0
  elif iy > ix and iy > iz:
    direction.y = signOf(dy)
    axis = 1
  else:
    direction.z = signOf(dz)
    axis = 2
  let step = initBlockPos(direction)
  var probe = initBlockPos(Vec3(x: pos.x, y: pos.y + self.getHeadHeight(), z: pos.z))
  let reach = abs(lead)
  var count = ftoi(reach)
  if zfNe(float32(count), reach):
    inc count
  var i: int32 = 0
  while i < count:
    if self.checkSuperSonic(probe, LocalPlayerMovementAxis(axis)):
      MinecraftEventing.fireEventAwardAchievement(self, MinecraftEventingAchievementIds(0x41))
      return
    probe = BlockPos(x: probe.x +% step.x, y: probe.y +% step.y, z: probe.z +% step.z)
    inc i

proc sendPosition(self: LocalPlayer) {.impl: "localplayer_sendPosition".} =
  let mode = self.positionMode
  let packet = MovePlayerPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), pos: self.getPos(), rot: self.rot,
    yHeadRot: self.yHeadRot, mode: uint8(int32(mode) and 0xff), onGround: self.onGround)
  if self.ride != nil:
    packet.ridingId = self.ride.getRuntimeID()
  self.packetSender.send(packet)
  var data: MoveEntityPacketData
  construct(data, self)
  self.sentPacketData[] = data

proc sendInput(self: LocalPlayer) {.impl: "localplayer_sendInput".} =
  let moveX = self.xxa
  let moveY = self.yya
  let jumping = self.jumping
  self.packetSender.send(PlayerInputPacket(unk4: 2, unk8: 1, move: Vec2(x: moveX, y: moveY), jumping: jumping,
    sneaking: self.isSneaking()))

proc updateArmorTypeHash(self: LocalPlayer) {.impl: "localplayer_updateArmorTypeHash".} =
  if not (self.armorSnapshot[0].isEquivalentArmor(self.armor[0]) and self.armorSnapshot[1].isEquivalentArmor(self.armor[1]) and
      self.armorSnapshot[2].isEquivalentArmor(self.armor[2]) and self.armorSnapshot[3].isEquivalentArmor(self.armor[3])):
    self.packetSender.send(newMobArmorEquipmentPacket(self))
  discard self.armorSnapshot[0].assign(self.armor[0])
  discard self.armorSnapshot[1].assign(self.armor[1])
  discard self.armorSnapshot[2].assign(self.armor[2])
  discard self.armorSnapshot[3].assign(self.armor[3])

proc rideTick(self: LocalPlayer) {.impl: "localplayer_rideTick".} =
  var notController = true
  var analog = true
  if not self.clientInstance.currentInputModeIsGamePadOrMotionController():
    analog = self.clientInstance.isHoloRealityMode()
  if self.ride != nil:
    notController = self.getUniqueID() != self.ride.riderIDs[0]
  var magnitude = 0'f32
  if analog and self.clientInstance.isInGame():
    let input = self.clientInstance.getInput().getMoveTurnInput()
    var x = Vec2.ZERO.x
    var y = Vec2.ZERO.y
    if self.clientInstance.currentInputModeIsGamePadOrMotionController():
      x = input.strafe
      y = input.forward
    else:
      let paddles = self.unk12ec
      if (paddles and 3) == 3:
        x = 0'f32
        y = 1'f32
      elif (paddles and 2) == 0:
        if (paddles and 1) != 0:
          x = -1'f32
          y = 0'f32
      else:
        x = 1'f32
        y = 0'f32
    var forward = if y > 0'f32: y else: 0'f32
    if 1'f32 < y:
      forward = 1'f32
    magnitude = sqrt(forward * forward + x * x)
    if self.clientInstance.isHoloRealityMode():
      if self.ride != nil and self.ride.hasCategory(EntityCategory(0x20100)):
        var gaze = self.clientInstance.getHoloInput().getTransformZDir(TransformSpace(0x10), TransformSpace(2),
          TransformSpace(0xe))
        Boat(self.ride).computePaddleForcesBasedOnGaze(gaze, LocalPlayer.paddleForceLeft, LocalPlayer.paddleForceRight,
          magnitude, x)
    else:
      var right = 1'f32
      if not (x > 0'f32):
        right = (if x > -1'f32: x else: -1'f32) + 1'f32
      LocalPlayer.paddleForceRight = right * magnitude
      var left = if 0'f32 < x: 1'f32 - x else: 1'f32
      if 1'f32 < x:
        left = 0'f32
      LocalPlayer.paddleForceLeft = left * magnitude
  elif self.clientInstance.isHoloRealityMode():
    LocalPlayer.paddleForceLeft = 0'f32
    LocalPlayer.paddleForceRight = 0'f32
  if self.loadingState != 0x10:
    return
  if self.ride != nil:
    if not self.ride.hasCategory(EntityCategory(0x20100)):
      notController = true
    if not notController:
      discard self.getSupplies().getSelectedItem()
      let boat = Boat(self.ride)
      self.unkfac = false
      if self.getUniqueID() == boat.getControllingPlayer():
        if analog:
          if boat.setPaddleForce(Side(0), LocalPlayer.paddleForceLeft):
            self.unkfac = true
          if boat.setPaddleForce(Side(1), LocalPlayer.paddleForceRight):
            self.unkfac = true
        else:
          if boat.setPaddleState(Side(0), (self.unk12ec and 1) != 0):
            self.unkfac = true
          if boat.setPaddleState(Side(1), (self.unk12ec and 2) != 0):
            self.unkfac = true
      let holo = self.clientInstance.isHoloRealityMode()
      if not (magnitude >= 0.1'f32) and holo:
        self.unkfac = false
  Player_rideTick(self)

proc isPaddle(self: LocalPlayer, itemInstance: ItemInstance): bool {.impl: "localplayer_isPaddle".} =
  true

proc sendAdventureSettings(self: LocalPlayer) =
  let settings = self.getLevel().getAdventureSettings()
  var flags = uint32(settings.immutableWorld)
  if settings.noPvM:
    flags = flags or 2
  if settings.noMvP:
    flags = flags or 4
  if settings.showNameTags:
    flags = flags or 0x10
  else:
    flags = flags and 0xef
  if settings.autoJump:
    flags = flags or 0x20
  else:
    flags = flags and 0xdf
  if self.abilities.getBool(Abilities.MAYFLY):
    flags = flags or 0x40
  else:
    flags = flags and 0xbf
  if self.abilities.getBool(Abilities.NOCLIP):
    flags = flags or 0x80
  else:
    flags = flags and 0x7f
  if self.abilities.getBool(Abilities.WORLDBUILDER):
    flags = flags or 0x100
  if self.abilities.getBool(Abilities.FLYING):
    flags = flags or 0x200
  else:
    flags = flags and 0xfffffdff'u32
  if self.abilities.getBool(Abilities.MUTED):
    flags = flags or 0x400
  else:
    flags = flags and 0xfffffbff'u32
  let permissions = uint8(int32(self.abilities.getCommandPermissions()) and 0xff)
  self.packetSender.send(AdventureSettingsPacket(unk4: 2, unk8: 1, flags: flags, userPermissions: permissions))

proc elytraUsable(self: LocalPlayer): bool =
  let chest = self.getArmor(ArmorSlot(1))
  chest.valid and chest.item != nil and not chest[].isNull() and ArmorItem.isFlyEnabled(chest[])

proc aiStep(self: LocalPlayer) {.impl: "localplayer_aiStep".} =
  if 0 < self.unk1298:
    dec self.unk1298
  self.oPortalEffectTime = self.portalEffectTime
  if self.unk1272:
    self.portalEffectTime = self.portalEffectTime + 0.0125'f32
    if 1'f32 <= self.portalEffectTime:
      self.portalEffectTime = 1'f32
  elif self.hasEffect(MobEffect.CONFUSION) and self.getEffect(MobEffect.CONFUSION)[].getDuration() > 0x3c:
    self.portalEffectTime = self.portalEffectTime + cast[float32](0x3bda740e'u32)
    if 1'f32 < self.portalEffectTime:
      self.portalEffectTime = 1'f32
  else:
    if not (0'f32 >= self.portalEffectTime):
      self.portalEffectTime = self.portalEffectTime + -0.05'f32
    if not (self.portalEffectTime >= 0'f32):
      self.portalEffectTime = 0'f32
  if self.insideBlockId.value != Block.mPortal.blockId.value and not self.leavingLevel:
    self.unk1272 = false
    self.clientInstance.getGameRenderer().unk268 = 0'f32
  let input = self.clientInstance.getInput().getMoveTurnInput()
  dec self.unk1240
  dec self.unk1244
  dec self.unk1248
  var riding = self.isRiding()
  let wasJumping = input.jumping
  let wasSneaking = input.unk3c
  let oldForward = input.forward
  self.clientInstance.getInput().updatePlayerState(self)
  input.tick(self)
  if self.isUsingItem():
    input.strafe = input.strafe * 0.35'f32
    input.forward = 0.35'f32 * input.forward
    self.unk1298 = 0
  let inGame = self.clientInstance.isInGame()
  let moveX = if inGame: input.strafe else: 0'f32
  let moveY = if inGame: input.forward else: 0'f32
  var canSprint = true
  if not (self.getAttribute(Player.HUNGER).getCurrentValue() > FoodConstants.FOOD_SPRINT_LEVEL):
    canSprint = self.abilities.getBool(Abilities.MAYFLY)
  var autoJump = false
  if self.autoJumpEnabled:
    let flying = self.abilities.getBool(Abilities.FLYING)
    autoJump = not flying
    if not wasJumping and not flying:
      autoJump = true
      if not input.jumping and self.onGround:
        autoJump = self.unk129c > 0
  let mode = self.clientInstance.getInput().getCurrentInputMode()
  let autoSprint = Options.mOptions[OptionID.autoSprint].getBool(mode)
  let sprintHeld = input.unk3d or (autoSprint and not input.unk3c and
    abs(moveX) <= 0.8'f32 and (autoJump or not self.unkd8))
  var trySprint = false
  if self.onGround:
    if not (wasSneaking or riding) and not (oldForward >= 0.8'f32):
      trySprint = moveY >= 0.8'f32
  else:
    let flying = self.abilities.getBool(Abilities.FLYING)
    let wasForward = oldForward >= 0.8'f32
    if moveY >= 0.8'f32:
      if not (wasSneaking or not flying or riding) and not wasForward:
        trySprint = true
  if trySprint:
    if not self.isSprinting() and canSprint and not self.isUsingItem() and not self.hasEffect(MobEffect.BLINDNESS):
      if self.unk1298 > 0 or sprintHeld:
        self.setSprinting(true)
      else:
        self.unk1298 = 7
  if not self.isSprinting() and moveY >= 0.8'f32 and canSprint and not self.isUsingItem() and
      not self.hasEffect(MobEffect.BLINDNESS):
    if sprintHeld and not riding:
      self.setSprinting(true)
  if self.isSprinting():
    var stop = true
    if (not autoSprint or moveY > 0'f32) and sqrt(moveY * moveY + moveX * moveX) >= 0.8'f32:
      riding = riding or abs(moveX) > 0.8'f32
      if not riding:
        if canSprint and (autoJump or not self.unkd8):
          stop = false
    if stop:
      self.setSprinting(false)
  self.unke8c = 1'f32
  if self.abilities.getBool(Abilities.MAYFLY):
    let notJumpingBefore = not wasJumping
    let ridingNow = self.isRiding()
    if input.jumping and notJumpingBefore and not ridingNow:
      if self.unk1240 <= 0:
        self.unk1240 = 7
      else:
        let ability = self.abilities.getAbility(Abilities.FLYING)
        ability[].setBool(not ability[].getBool())
        if self.getLevel().isClientSide():
          self.sendAdventureSettings()
        self.fallDistance = 0'f32
        self.unk1240 = 0
  var jumpingNow: bool
  if self.abilities.isFlying():
    let absX = if moveX < 0'f32: -moveX else: moveX
    let absY = if moveY < 0'f32: -moveY else: moveY
    let strongest = if absY > absX: absY else: absX
    if not (strongest >= 0.01'f32):
      self.unke8c = 0.75'f32
    if input.unk3e:
      self.velocity.y = self.velocity.y + 0.15'f32
    if input.flyUpSlow:
      self.velocity.y = self.velocity.y + 0.05'f32
    if input.unk3f:
      self.velocity.y = self.velocity.y + -0.15'f32
    if input.flyDownSlow:
      self.velocity.y = self.velocity.y + -0.05'f32
    jumpingNow = input.jumping
  else:
    jumpingNow = input.jumping
  if not wasJumping and jumpingNow and not self.onGround and 0'f32 > self.velocity.y and not self.isGliding() and
      not self.abilities.isFlying():
    if self.elytraUsable():
      self.startGliding()
      if self.level.isClientSide():
        self.packetSender.send(PlayerActionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0), face: 0, action: 0xf,
          runtimeId: self.getRuntimeID()))
  if self.isGliding():
    let noElytra = not self.elytraUsable()
    let ladder = self.onLadder(true)
    var stop = if self.isInWater(): true else: noElytra
    if ladder:
      stop = true
    if not wasJumping:
      if input.jumping:
        if self.getGlidingTicks() > 10:
          stop = true
    if stop:
      self.stopGliding()
      if self.level.isClientSide():
        self.packetSender.send(PlayerActionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0), face: 0, action: 0x10,
          runtimeId: self.getRuntimeID()))
  let jumpTicks = self.unk12a4
  if jumpTicks < 0:
    self.unk12a4 = jumpTicks + 1
    if not (jumpTicks < -1):
      self.jumpRidingScale = 0'f32
  if wasJumping and self.isRiding() and self.ride.isWASDControlled() and
      self.ride.getControllingSeat() == self.ride.getRiderIndex(self):
    if input.jumping:
      let ticks = self.unk12a4 + 1
      self.unk12a4 = ticks
      if ticks > 9:
        self.jumpRidingScale = 0.2'f32 / float32(ticks - 9) + 0.8'f32
      else:
        self.jumpRidingScale = float32(ticks) * 0.1'f32
    else:
      self.unk12a4 = -10
      if self.ride.onGround:
        var scaled = self.jumpRidingScale * 100'f32
        var power = ftoi(scaled)
        if float32(power) > scaled:
          power = power -% 1
        Mob(self.ride).onPlayerJump(power)
        scaled = 100'f32 * self.jumpRidingScale
        power = ftoi(scaled)
        if float32(power) > scaled:
          power = power -% 1
        self.packetSender.send(RiderJumpPacket(unk4: 2, unk8: 1, jumpStrength: power))
  Mob_aiStep(self)
  Player_aiStep(self)
  self.applyRidingRotationLimits()
  self.yHeadRot = self.rot.y
  let bobX = self.headBob.x
  self.headBobOld.y = self.headBob.y
  self.headBobOld.x = bobX
  self.headBob.x = (self.rot.x - bobX) * 0.4'f32 + bobX
  self.headBob.y = (self.rot.y - self.headBob.y) * 0.4'f32 + self.headBob.y
  if self.onGround and self.abilities.getBool(Abilities.FLYING):
    self.abilities.setAbility(Abilities.FLYING, false)
    if self.getLevel().isClientSide():
      self.sendAdventureSettings()
  if self.getLevel().isClientSide():
    self.updateAi()

proc isAutoJumpEnabled(self: LocalPlayer): bool {.impl: "localplayer_isAutoJumpEnabled".} =
  self.autoJumpEnabled

proc deleteContainerManager(self: LocalPlayer) {.impl: "localplayer_deleteContainerManager".} =
  let manager = self.getContainerManager()
  let clientSide = self.getLevel().isClientSide()
  if manager != nil and clientSide:
    let id = manager.getContainerId()
    self.packetSender.send(ContainerClosePacket(unk4: 2, unk8: 1, containerId: uint8(int32(id) and 0xff)))
  Player_deleteContainerManager(self)

proc closeScreen(self: LocalPlayer) {.impl: "localplayer_closeScreen".} =
  self.clientInstance.getScreenChooser().schedulePopScreen(1)

proc modifyDeltaByHMDPosition(self: LocalPlayer, vec3: var Vec3, a1: float32) {.impl: "localplayer_modifyDeltaByHMDPosition".} =
  let input = self.clientInstance.getInput().getMoveTurnInput()
  let delta = Vec3(x: input.gazePositionDelta.x * a1, y: input.gazePositionDelta.y * a1, z: a1 * input.gazePositionDelta.z)
  input.gazePositionDelta.x = input.gazePositionDelta.x - delta.x
  input.gazePositionDelta.y = input.gazePositionDelta.y - delta.y
  input.gazePositionDelta.z = input.gazePositionDelta.z - delta.z
  let m = self.clientInstance.getHoloInput().getTransform(TransformSpace(0xf), TransformSpace(1), TransformSpace(0xe))
  vec3.x = ((m.m[8] * delta.z + m.m[0] * delta.x) + m.m[4] * delta.y) + vec3.x
  vec3.y = ((m.m[9] * delta.z + m.m[1] * delta.x) + m.m[5] * delta.y) + vec3.y
  vec3.z = ((delta.z * m.m[10] + delta.x * m.m[2]) + delta.y * m.m[6]) + vec3.z
  let collided = self.unkd8
  let holo = self.clientInstance.getHoloInput()
  if collided:
    holo.addToHMDPositionSpring(LocalPlayer.lastHmdDelta)
  else:
    holo.removeFromHMDPositionSpring(delta)
  self.clientInstance.getHoloInput().resetBaseFrameOfReference(1'f32, true)
  LocalPlayer.lastHmdDelta = delta

proc computeBowOverride(self: LocalPlayer, vec3: var Vec3) {.impl: "localplayer_computeBowOverride".} =
  let hit = self.clientInstance.getGameRenderer().level.getHitResult()
  var dx = hit.pos.x - self.pos.x
  var dy = hit.pos.y - self.pos.y
  var dz = hit.pos.z - self.pos.z
  let length = sqrt((dz * dz + dx * dx) + dy * dy)
  if not (length >= cast[float32](0x34000000'u32)):
    vec3 = Vec3(x: 0'f32, y: 1'f32, z: 0'f32)
    return
  if length >= cast[float32](0x38d1b717'u32):
    let inv = 1'f32 / length
    dx = dx * inv
    dy = dy * inv
    dz = dz * inv
  else:
    dx = Vec3.ZERO.x
    dy = Vec3.ZERO.y
    dz = Vec3.ZERO.z
  vec3 = Vec3(x: -dx, y: -dy, z: -dz)

proc move(self: LocalPlayer, vec3: Vec3) {.impl: "localplayer_move".} =
  if 0 < self.unk129c:
    dec self.unk129c
    self.clientInstance.getInput().getMoveTurnInput().setJumping(true)
  self.unkd7 = self.onGround
  Entity_move(self, vec3)
  if not self.unkd7 and self.onGround:
    self.sendPosition()
  self.updateAutoJump(vec3.x, vec3.z)

proc updateAutoJump(self: LocalPlayer, dx: float32, dz: float32) {.impl: "localplayer_updateAutoJump".} =
  if not self.autoJumpEnabled:
    return
  if not self.getLevel().getAdventureSettings().autoJump:
    return
  if self.unk129c > 0 or not self.onGround or self.isSneaking() or self.isRiding():
    return
  let input = self.clientInstance.getInput().getMoveTurnInput()
  if not self.clientInstance.isInGame():
    return
  if feq(input.strafe, 0'f32) and feq(input.forward, 0'f32):
    return
  let startX = self.pos.x
  let minY = self.aabb.min.y
  let startZ = self.pos.z
  let speed = self.getSpeed()
  var moveX = dx
  var moveZ = dz
  var lengthSq = dz * dz + dx * dx
  if not (lengthSq > 0.001'f32):
    let strafe = speed * input.strafe
    let forward = speed * input.forward
    let angle = Math.DEGRAD * self.rot.y
    let s = sin(angle)
    let c = cos(angle)
    moveX = c * strafe - forward * s
    moveZ = strafe * s + c * forward
    lengthSq = moveZ * moveZ + moveX * moveX
    if not (lengthSq > 0.001'f32):
      return
  let length = sqrt(lengthSq)
  let inv = 1'f32 / length
  let dirX = moveX * inv
  let dirZ = inv * moveZ
  let facing = self.buildForward()
  if not (facing.z * dirZ + facing.x * dirX >= -0.15'f32):
    return
  let region = self.getRegion()
  var shape = initAABB()
  var headPos = initBlockPos(self.pos.x, self.aabb.max.y, self.pos.z)
  if region.getBlock(headPos).getCollisionShape(shape, region, headPos, self):
    return
  inc headPos.y
  if region.getBlock(headPos).getCollisionShape(shape, region, headPos, self):
    return
  let reach = if length > speed * 7'f32: length else: speed * 7'f32
  var fromPoint = Vec3(x: startX, y: minY, z: startZ)
  var toPoint = Vec3(x: dirX * reach + (dx + startX), y: minY, z: reach * dirZ + (dz + startZ))
  var sweep = initAABB()
  sweep.fromPoints(fromPoint, toPoint)
  let width = self.aabb.max.x - self.aabb.min.x
  sweep.min.x = sweep.min.x - width
  sweep.min.z = sweep.min.z - width
  sweep.max.x = sweep.max.x + width
  sweep.max.z = sweep.max.z + width
  sweep.max.y = (self.aabb.max.y - self.aabb.min.y) + sweep.max.y
  let shapes = region.fetchCollisionShapes(region, sweep, nil, true, self)
  fromPoint.y = fromPoint.y + 0.51'f32
  toPoint.y = 0.51'f32 + toPoint.y
  let half = width * 0.5'f32
  let sideX = dirZ * half
  let sideZ = half * dirX
  let leftFrom = Vec3(x: fromPoint.x + sideX, y: fromPoint.y, z: fromPoint.z - sideZ)
  let leftTo = Vec3(x: toPoint.x + sideX, y: toPoint.y, z: toPoint.z - sideZ)
  let rightFrom = Vec3(x: fromPoint.x - sideX, y: fromPoint.y, z: fromPoint.z + sideZ)
  let rightTo = Vec3(x: toPoint.x - sideX, y: toPoint.y, z: sideZ + toPoint.z)
  var i = 0
  while i < shapes[].len:
    let box = shapes[][i]
    if box.intersects(leftFrom, leftTo) or box.intersects(rightFrom, rightTo):
      var top = box.max.y
      let blockPos = initBlockPos(box.getCenter())
      let above = BlockPos(x: blockPos.x, y: blockPos.y + 1, z: blockPos.z)
      if region.getBlock(above).getCollisionShape(shape, region, above, self):
        top = shape.max.y
        if top - self.aabb.min.y > 1.2'f32:
          return
      let above2 = BlockPos(x: blockPos.x, y: blockPos.y + 2, z: blockPos.z)
      if region.getBlock(above2).getCollisionShape(shape, region, above2, self):
        top = shape.max.y
        if top - self.aabb.min.y > 1.2'f32:
          return
      if not (top < cast[float32](0x00800000'u32) or top > cast[float32](0x00800000'u32)):
        return
      let height = top - self.aabb.min.y
      if not (height > 0.5'f32):
        return
      if float64(height) > 1.2:
        return
      self.unk129c = 1
      return
    inc i

proc localPlayerTurn(self: LocalPlayer, vec2: Vec2) {.impl: "localplayer_localPlayerTurn".} =
  let options = self.clientInstance.getOptions()
  var turn = vec2
  let lean = self.clientInstance.getGameRenderer().unk254
  let holoReality = self.clientInstance.isHoloRealityMode()
  if self.clientInstance.isShowingMenu() or abs(lean) >= cast[float32](0x38d1b717'u32) or not holoReality:
    self.clientInstance.getGameRenderer().unk25c = 0'f32
    self.vrMoveAngle = 0'f32
  else:
    let head = self.clientInstance.getHoloInput().getTransform(TransformSpace(0x14), TransformSpace(0xf), TransformSpace(0))
    var tilt = Matrix.IDENTITY
    let angle = self.clientInstance.getGameRenderer().unk260 * cast[float32](0xbc8efa35'u32)
    let c = cos(angle)
    let s = sin(angle)
    let negS = -s
    let i = tilt.m
    tilt.m[4] = i[8] * s + i[4] * c
    tilt.m[5] = s * i[9] + c * i[5]
    tilt.m[6] = s * i[10] + c * i[6]
    tilt.m[7] = s * i[11] + c * i[7]
    tilt.m[8] = c * i[8] + negS * i[4]
    tilt.m[9] = i[9] * c - i[5] * s
    tilt.m[10] = i[10] * c - i[6] * s
    tilt.m[11] = i[11] * c - i[7] * s
    let view = glmMul(head, tilt)
    var yaw = MceMathUtility.getBestHorizDirFromViewMatrix(view)
    var pitchSource = view.m[9]
    var aimOffset = 0'f32
    let selected = self.getSelectedItem()
    var aiming = false
    if selected.valid and selected.item != nil and not selected[].isNull():
      if selected[].isThrowable() or selected.item == Item.mFishingRod or selected.item == Item.mSign or
          selected.item == Item.mSkull:
        aiming = true
    if not aiming:
      if self.isUsingItem() and self.getItemInUse().item == Item.mBow:
        aiming = true
    if not aiming:
      self.vrMoveAngle = 0'f32
    else:
      var aim: Vec3
      self.computeBowOverride(aim)
      let r = self.clientInstance.getHoloInput().getRotation(TransformSpace(2), TransformSpace(0xf), TransformSpace(10)).m
      let aimX = ((r[8] * aim.z + r[0] * aim.x) + r[12]) + r[4] * aim.y
      let aimY = ((r[9] * aim.z + r[1] * aim.x) + r[13]) + r[5] * aim.y
      let aimZ = ((aim.z * r[10] + aim.x * r[2]) + r[14]) + aim.y * r[6]
      let raddeg = Math.RADDEG
      let headYaw = arctan2(view.m[8], view.m[10]) * raddeg
      yaw = raddeg * arctan2(aimX, aimZ) + 180'f32
      aimOffset = (-180'f32 - headYaw) + yaw
      var k = 1'f32
      if not options.getVRHeadSteering():
        k = k - self.unk125c
      pitchSource = aimY
      self.vrMoveAngle = (k * aimOffset - self.vrMoveAngle) * k + self.vrMoveAngle
    let newAngle = -yaw
    var negPitch = -pitchSource
    if not (negPitch > -1'f32):
      negPitch = -1'f32
    var drift = (newAngle - self.lastHmdAngle) + self.unk126c
    self.unk126c = drift
    self.lastHmdAngle = newAngle
    if not self.unk1270:
      self.unk126c = 0'f32
      self.unk1270 = true
    else:
      while not (drift >= -180'f32):
        drift = drift + 360'f32
      while drift > 180'f32:
        drift = drift + -360'f32
      var dead = 0'f32
      if not options.getVRHeadSteering():
        dead = 180'f32
      let steer = self.unk125c
      if steer < 1'f32:
        dead = dead * steer
      var delta = 0'f32
      if abs(drift) > dead:
        if drift >= 0'f32:
          delta = drift - dead
        else:
          delta = dead + drift
      if self.isRiding() and int32(self.getRide().getEntityTypeId()) == 0x5a:
        self.rot.y = -90'f32
        delta = delta - turn.y
        turn.y = 0'f32
      else:
        turn.y = turn.y + delta
      self.unk126c = self.unk126c - delta
    self.clientInstance.getGameRenderer().unk25c = aimOffset + self.unk126c
    let pitchArg = if pitchSource < -1'f32: -1'f32 else: -negPitch
    let pitch = arcsin(pitchArg) * Math.RADDEG
    let rotX = self.rot.x
    var turnX = rotX - pitch
    whileRot(turn.y < -180'f32, not (turn.y >= -180'f32)):
      turn.y = turn.y + 360'f32
    let over = pitch - rotX
    while turn.y > 180'f32:
      turn.y = turn.y + -360'f32
    if over > 90'f32:
      while true:
        turnX = turnX + 180'f32
        if turnX >= -90'f32:
          break
    while turnX > 90'f32:
      turnX = turnX + -180'f32
    turn.x = turnX
  if not self.clientInstance.getOptions().getStutterTurn() or not self.clientInstance.isRealityFullVRMode():
    self.clientInstance.getGameRenderer().adjustVRRotationSmoothTurningMode(vec2.y)
  self.turn(turn, false)

proc RotationVec2Modulus(self: LocalPlayer, vec2: var Vec2) {.impl: "localplayer_RotationVec2Modulus".} =
  var yaw = vec2.y
  if yaw < -180.0'f32:
    while true:
      yaw = yaw + 360.0'f32
      if yaw >= -180.0'f32:
        break
    vec2.y = yaw
  if 180.0'f32 < yaw:
    while true:
      yaw = yaw + -360.0'f32
      if not (180.0'f32 < yaw):
        break
    vec2.y = yaw
  var pitch = vec2.x
  if pitch < -90.0'f32:
    while true:
      pitch = pitch + 180.0'f32
      if pitch >= -90.0'f32:
        break
    vec2.x = pitch
  if 90.0'f32 < pitch:
    while true:
      pitch = pitch + -180.0'f32
      if not (90.0'f32 < pitch):
        break
    vec2.x = pitch

proc localPlayerRenderFrequencyMove(self: LocalPlayer, a0: float32) {.impl: "localplayer_localPlayerRenderFrequencyMove".} =
  if self.clientInstance.getHoloInput().deviceHasPositionalTracking():
    if self.clientInstance.getOptions().getHMDPositionDisplacement():
      var delta = Vec3(x: 0, y: 0, z: 0)
      self.modifyDeltaByHMDPosition(delta, a0)
      self.move(delta)

proc travel(self: LocalPlayer, a0: float32, a1: float32) {.impl: "localplayer_travel".} =
  if self.clientInstance.isRealityFullVRMode() and not self.abilities.isFlying() and self.isInWater() and
      not self.unkd8 and not (0'f32 >= self.velocity.y):
    var box = self.getHandleWaterAABB()
    let bounds = box.getBounds()
    box.move(0'f32, bounds.y * 0.55'f32 + self.velocity.y, 0'f32)
    if not self.getLevel().checkMaterial(box, MaterialType(5), self):
      self.velocity.y = 0'f32
  if self.clientInstance.getHoloInput().isVRMode() and self.abilities.isFlying():
    let flySpeed = self.abilities.getFloat(Abilities.FLYSPEED)
    self.abilities.setAbility(Abilities.FLYSPEED, 10'f32 * flySpeed)
    Player_travel(self, a0 * 5'f32, a1 * 5'f32)
    self.abilities.setAbility(Abilities.FLYSPEED, flySpeed)
  else:
    Player_travel(self, a0, a1)

proc applyFinalFriction(self: LocalPlayer, a0: float32) {.impl: "localplayer_applyFinalFriction".} =
  if not self.clientInstance.getHoloInput().isVRMode() or not self.abilities.isFlying():
    Mob_applyFinalFriction(self, a0)
    return
  self.velocity.x = 0'f32
  self.velocity.z = 0'f32

proc isFlying(self: LocalPlayer): bool {.impl: "localplayer_isFlying".} =
  self.abilities.isFlying()

proc updateAi(self: LocalPlayer) {.impl: "localplayer_updateAi".} =
  Player_updateAi(self)
  let input = self.clientInstance.getInput().getMoveTurnInput()
  let inGame = self.clientInstance.isInGame()
  var moveX = input.strafe
  if not inGame:
    moveX = 0.0'f32
  var moveY = 0.0'f32
  if inGame:
    moveY = input.forward
  var jump = true
  if not input.jumping:
    jump = 0 < self.unk129c
  self.jumping = jump
  if self.clientInstance.isRealityFullVRMode():
    let rotated = MceMathUtility.rotateVec2(Vec2(x: moveX, y: moveY), self.vrMoveAngle)
    moveX = rotated.x
    moveY = rotated.y
  self.xxa = moveX
  self.yya = moveY
  if not (abs(moveX) > 0.1'f32):
    self.unkf14 = 0.1'f32 < abs(moveY)
    if not (abs(moveY) > 0.1'f32) and not self.framewiseStopped:
      if not (0.1'f32 > self.unk125c):
        discard self.clientInstance.getOptions().getVRHeadSteering()
      self.unk125c = 0
      self.framewiseStopped = true
  else:
    self.unkf14 = true
  var jumpAgain = true
  if not input.jumping:
    jumpAgain = 0 < self.unk129c
  self.setJumping(jumpAgain)
  self.setSneaking(input.unk3c)

proc registerFramewiseActionOrStop(self: LocalPlayer) {.impl: "localplayer_registerFramewiseActionOrStop".} =
  if not self.framewiseStopped:
    if not (0.1'f32 > self.unk125c):
      discard self.clientInstance.getOptions().getVRHeadSteering()
    self.unk125c = 0
    self.framewiseStopped = true

proc clearMovementState(self: LocalPlayer) {.impl: "localplayer_clearMovementState".} =
  self.clientInstance.getInput().getMoveTurnInput().clearMovementState()

proc getFieldOfViewModifier(self: LocalPlayer): float32 {.impl: "localplayer_getFieldOfViewModifier".} =
  var modifier = 0.5'f32
  if self.abilities.isFlying():
    if not self.clientInstance.getHoloInput().isVRMode():
      modifier = 0.55'f32
  let speed = self.getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue()
  let walkSpeed = self.abilities.getFloat(abilityWalkSpeed)
  modifier = (speed / walkSpeed + 1.0'f32) * modifier
  if self.isUsingItem() and self.getItemInUse()[].item == Item.mBow:
    let pull = float32(self.getTicksUsingItem()) * 0.05'f32
    var factor: float32
    if 1.0'f32 < pull:
      factor = 0.85'f32
    else:
      factor = pull * pull * -0.15'f32 + 1.0'f32
    modifier = modifier * factor
  modifier * self.fieldOfViewModifier

proc chat(T: typedesc[LocalPlayer], a0: string) {.impl: "localplayer_chat".} =
  discard

proc addAdditionalSaveData(self: LocalPlayer, compoundTag: CompoundTag) {.impl: "localplayer_addAdditionalSaveData".} =
  Player_addAdditionalSaveData(self, compoundTag)
  compoundTag.putInt("Score", self.score)

proc readAdditionalSaveData(self: LocalPlayer, compoundTag: CompoundTag) {.impl: "localplayer_readAdditionalSaveData".} =
  Player_readAdditionalSaveData(self, compoundTag)
  self.score = compoundTag.getInt("Score")

proc hurtImpl(self: LocalPlayer, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "localplayer_hurtImpl".} =
  if self.unkf98 == 0:
    Player_hurtImpl(self, source, damage, knock, ignite)
  else:
    false

proc hurtTo(self: LocalPlayer, a0: int32) {.impl: "localplayer_hurtTo".} =
  let health = self.getHealth()
  let diff = health - a0
  if diff <= 0:
    self.getMutableAttribute(SharedAttributes.HEALTH).addBuff(newInstantaneousAttributeBuff(float32(diff), AttributeBuffType(8)))
  else:
    self.unkec8 = diff
    self.unkcf4 = self.getHealth()
    if self.unk1131:
      self.invulnerableTime = 20
    let source = newEntityDamageSource(EntityDamageCause(0))
    self.actuallyHurt(diff, source, true)
    if self.unk1131:
      self.hurtDuration = 10
      self.hurtTime = 10

proc actuallyHurt(self: LocalPlayer, a0: int32, entityDamageSource: EntityDamageSource, a2: bool) {.impl: "localplayer_actuallyHurt".} =
  if not self.isInvulnerableTo(entityDamageSource):
    self.unk1420 = true
    Player_actuallyHurt(self, a0, entityDamageSource, a2)

proc respawn(self: LocalPlayer) {.impl: "localplayer_respawn".} =
  self.clientInstance.getGameRenderer().unk268 = 0'f32
  self.hurtTime = 0
  self.deathTime = 0
  if self.getDimensionId() == self.respawnDimensionId:
    if self.hasTeleportDestination:
      self.positionMode = PlayerPositionMode(1)
      self.portalEffectTime = 0'f32
      self.unk1272 = false
      if self.unk1129:
        self.displayLocalizableMessage("tile.bed.notValid", @[], false)
      Player_respawn(self)
  elif self.getLevel().isClientSide():
    self.packetSender.send(PlayerActionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0), face: 0, action: 0xd,
      runtimeId: self.getRuntimeID()))
    self.unkf98 = 2
  else:
    let serverData = self.clientInstance.getServerData()
    let fromDimension = self.getDimensionId()
    let request = (ref ChangeDimensionRequest)(state: 0, serverData: cast[pointer](serverData), fromDimension: fromDimension,
      toDimension: self.respawnDimensionId, position: self.teleportDestination, usePortal: false, respawn: true)
    self.getLevel().requestPlayerChangeDimension(self, request)

proc setPos(self: LocalPlayer, vec3: Vec3) {.impl: "localplayer_setPos".} =
  Entity_setPos(self, vec3)
  if self.chunkSource != nil:
    self.chunkSource.centerAt(vec3, 16.0'f32)

proc resetRot(self: LocalPlayer) {.impl: "localplayer_resetRot".} =
  Player_resetRot(self)
  self.lastHmdAngle = 0'f32
  self.unk1268 = Vec2.ZERO.x
  self.unk126c = 180'f32
  self.clientInstance.getHoloInput().resetBaseFrameOfReference(1'f32, false)
  self.clientInstance.getHoloInput().holoUITimeout = 2
  self.clientInstance.getGameRenderer().unk25c = 0'f32
  self.clientInstance.getGameRenderer().unk276 = true

proc resetPos(self: LocalPlayer, a0: bool) {.impl: "localplayer_resetPos".} =
  Player_resetPos(self, a0)
  if self.clientInstance.getHoloInput().isVRMode():
    self.resetRot()

proc swing(self: LocalPlayer) {.impl: "localplayer_swing".} =
  Mob_swing(self)
  self.registerFramewiseActionOrStop()
  if self.swingTime == -1:
    self.packetSender.send(AnimatePacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), action: 1, data: 0'f32))

proc setSneaking(self: LocalPlayer, a0: bool) {.impl: "localplayer_setSneaking".} =
  if self.isSneaking() != a0:
    Mob_setSneaking(self, a0)
    if not a0:
      self.clientInstance.getInput().getMoveTurnInput().setSneakDown(false)
    if self.getLevel().isClientSide():
      self.packetSender.send(PlayerActionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0), face: 0,
        action: (if a0: 0xb'i32 else: 0xc'i32), runtimeId: self.getRuntimeID()))

proc setSprinting(self: LocalPlayer, a0: bool) {.impl: "localplayer_setSprinting".} =
  if self.isSprinting() != a0:
    Mob_setSprinting(self, a0)
    if self.getLevel().isClientSide():
      self.packetSender.send(PlayerActionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0), face: 0,
        action: (if a0: 9'i32 else: 10'i32), runtimeId: self.getRuntimeID()))

proc destroyRegion(self: LocalPlayer) {.impl: "localplayer_destroyRegion".} =
  var i = 0
  while i < self.regionListeners.len:
    let listener = self.regionListeners[i]
    if listener.onRegionDestroyed != nil:
      listener.onRegionDestroyed()
    inc i
  self.regionListeners.setLen(0)
  Player_destroyRegion(self)

proc startCrafting(self: LocalPlayer, blockPos: BlockPos, a1: bool) {.impl: "localplayer_startCrafting".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushWorkbenchScreen(blockPos, a1)

proc openFurnace(self: LocalPlayer, blockPos: BlockPos) {.impl: "localplayer_openFurnace".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushFurnaceScreen(self, blockPos)

proc openBrewingStand(self: LocalPlayer, blockPos: BlockPos) {.impl: "localplayer_openBrewingStand".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushBrewingStandScreen(self, blockPos)

proc openEnchanter(self: LocalPlayer, blockPos: BlockPos) {.impl: "localplayer_openEnchanter".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushEnchantingScreen(self, blockPos)

proc openAnvil(self: LocalPlayer, blockPos: BlockPos) {.impl: "localplayer_openAnvil".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushAnvilScreen(self, blockPos)

proc openContainer(self: LocalPlayer, blockPos: BlockPos) {.impl: "localplayer_openContainer".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushChestScreen(self, blockPos)

proc openContainer(self: LocalPlayer, entityUniqueID: EntityUniqueID) {.impl: "localplayer_openContainerV2".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushChestScreen(self, entityUniqueID)

proc openHopper(self: LocalPlayer, blockPos: BlockPos) {.impl: "localplayer_openHopper".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushHopperScreen(self, blockPos)

proc openHopper(self: LocalPlayer, entityUniqueID: EntityUniqueID) {.impl: "localplayer_openHopperV2".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushHopperScreen(self, entityUniqueID)

proc openDispenser(self: LocalPlayer, blockPos: BlockPos, a1: bool) {.impl: "localplayer_openDispenser".} =
  if self.canOpenContainerScreen():
    let chooser = self.clientInstance.getScreenChooser()
    if a1:
      chooser.pushDispenserScreen(self, blockPos)
    else:
      chooser.pushDropperScreen(self, blockPos)

proc openCommandBlock(self: LocalPlayer, blockPos: BlockPos) {.impl: "localplayer_openCommandBlock".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushCommandBlockScreen(self, blockPos)

proc openCommandBlockMinecart(self: LocalPlayer, entityUniqueID: EntityUniqueID) {.impl: "localplayer_openCommandBlockMinecart".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushCommandBlockMinecartScreen(self, entityUniqueID)

proc openPortfolio(self: LocalPlayer) {.impl: "localplayer_openPortfolio".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushPortfolioScreen()

proc openHorseInventory(self: LocalPlayer, entityUniqueID: EntityUniqueID) {.impl: "localplayer_openHorseInventory".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushHorseScreen(self, entityUniqueID)

proc openTrading(self: LocalPlayer, entityUniqueID: EntityUniqueID) {.impl: "localplayer_openTrading".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushTradeScreen(self, entityUniqueID)

proc openChalkboard(self: LocalPlayer, chalkboardBlockEntity: ChalkboardBlockEntity) {.impl: "localplayer_openChalkboard".} =
  if self.isWorldBuilder():
    self.clientInstance.getScreenChooser().pushChalkboardScreen(chalkboardBlockEntity)

proc openNpcInteractScreen(self: LocalPlayer, entity: Entity) {.impl: "localplayer_openNpcInteractScreen".} =
  let chooser = self.clientInstance.getScreenChooser()
  chooser.pushNpcInteractScreen(self, entity, self.isWorldBuilder())

proc openBeacon(self: LocalPlayer, blockPos: BlockPos) {.impl: "localplayer_openBeacon".} =
  self.clientInstance.getScreenChooser().pushBeaconScreen(self, blockPos)

proc openInventory(self: LocalPlayer) {.impl: "localplayer_openInventory".} =
  self.clientInstance.getScreenChooser().pushInventoryScreen(CraftingType(0))

proc openStructureEditor(self: LocalPlayer, blockPos: BlockPos) {.impl: "localplayer_openStructureEditor".} =
  if self.canOpenContainerScreen():
    self.clientInstance.getScreenChooser().pushStructureEditor(blockPos)

proc tryLocalDrop*(self: LocalPlayer, itemInstance: ItemInstance, randomly: bool): bool =
  if itemInstance.valid and (itemInstance.item != nil or itemInstance.blockObj != nil):
    self.swing()
    if not self.getLevel().isClientSide():
      if not self.tryDrop(itemInstance, randomly): return false
    else:
      self.packetSender.send(DropItemPacket(unk4: 2, unk8: 1, dropType: 0, item: initItemInstance(itemInstance)))
    MinecraftEventing.fireEventItemDropped(self, itemInstance)
    result = true

proc drop(self: LocalPlayer, itemInstance: ItemInstance, a1: bool) {.impl: "localplayer_drop".} =
  discard self.tryLocalDrop(itemInstance, a1)

proc startPaddling(self: LocalPlayer, side: Side) {.impl: "localplayer_startPaddling".} =
  let bit = 1'i32 shl (int32(side) and 0x1f)
  if (self.unk12ec and bit) == 0:
    self.unk12ec = self.unk12ec or bit

proc stopPaddling(self: LocalPlayer, side: Side) {.impl: "localplayer_stopPaddling".} =
  self.unk12ec = self.unk12ec and not (1'i32 shl (int32(side) and 0x1f))

proc displayClientMessage(self: LocalPlayer, a0: string) {.impl: "localplayer_displayClientMessage".} =
  self.clientInstance.getGuiData().displayClientMessage(a0)

proc displayLocalizableMessage(self: LocalPlayer, a0: string, a1: seq[string], a2: bool) {.impl: "localplayer_displayLocalizableMessage".} =
  self.clientInstance.getGuiData().displayLocalizableMessage(a0, a1, a2)

proc displayWhisperMessage(self: LocalPlayer, a0: string, a1: string) {.impl: "localplayer_displayWhisperMessage".} =
  self.clientInstance.getGuiData().displayWhisperMessage(a0, a1)

proc startSleepInBed(self: LocalPlayer, blockPos: BlockPos): int32 {.impl: "localplayer_startSleepInBed".} =
  result = Player_startSleepInBed(self, blockPos)
  if result == 0:
    self.clientInstance.getInput().updateInputMode(GamePlayInputMode(3))
    self.clientInstance.getScreenChooser().pushInBedScreen(self)
  self.clientInstance.getGameRenderer().captureHeadsetDirForSleeping()

proc stopSleepInBed(self: LocalPlayer, a0: bool, a1: bool) {.impl: "localplayer_stopSleepInBed".} =
  if self.getLevel().isClientSide():
    self.packetSender.send(PlayerActionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0), face: 0, action: 6,
      runtimeId: self.getRuntimeID()))
  self.clientInstance.getInput().updateInputMode(GamePlayInputMode(0))
  Player_stopSleepInBed(self, a0, a1)

proc canStartSleepInBed(self: LocalPlayer): bool {.impl: "localplayer_canStartSleepInBed".} =
  if not Player_canStartSleepInBed(self):
    false
  else:
    self.clientInstance.isInGame()

proc handleInsidePortal(self: LocalPlayer, blockPos: BlockPos) {.impl: "localplayer_handleInsidePortal".} =
  if self.portalCooldown == 0:
    self.unk1272 = true
    if self.clientInstance.isRealityFullVRMode():
      if int32(self.getLevel().getLevelData().getGameType()) == 1:
        self.clientInstance.getGameRenderer().unk268 = 1'f32
        self.clientInstance.getGameRenderer().unk264 = 1'f32
  Entity_handleInsidePortal(self, blockPos)

proc openSign(self: LocalPlayer, blockPos: BlockPos) {.impl: "localplayer_openSign".} =
  let blockEntity = self.getRegion().getBlockEntity(blockPos)
  if blockEntity != nil and int32(blockEntity.getType()) == 4:
    self.clientInstance.getScreenChooser().pushSignScreen(blockPos)

proc isLocalPlayer(self: LocalPlayer): bool {.impl: "localplayer_isLocalPlayer".} =
  true

proc getLoadingState(self: LocalPlayer): int32 {.impl: "localplayer_getLoadingState".} =
  self.loadingState

proc setContainerData(self: LocalPlayer, iContainerManager: IContainerManager, a1: int32, a2: int32) {.impl: "localplayer_setContainerData".} =
  discard

proc slotChanged(self: LocalPlayer, iContainerManager: IContainerManager, a1: int32, itemInstance: ItemInstance, itemInstance2: ItemInstance, a4: bool) {.impl: "localplayer_slotChanged".} =
  let clientSide = self.getLevel().isClientSide()
  if a4 or not clientSide:
    return
  if self.inventoryMenu.containerManager == iContainerManager:
    self.packetSender.send(ContainerSetSlotPacket(unk4: 2, unk8: 1, containerId: 0, slot: a1, hotbarSlot: 0,
      item: initItemInstance(itemInstance2), selectSlot: 0))
  else:
    let id = iContainerManager.getContainerId()
    self.packetSender.send(ContainerSetSlotPacket(unk4: 2, unk8: 1, containerId: uint8(id), slot: a1, hotbarSlot: 0,
      item: initItemInstance(itemInstance2), selectSlot: 0))

proc refreshContainer(self: LocalPlayer, iContainerManager: IContainerManager, a1: seq[ItemInstance]) {.impl: "localplayer_refreshContainer".} =
  discard

proc stopRiding(self: LocalPlayer, a0: bool, a1: bool) {.impl: "localplayer_stopRiding".} =
  self.clientInstance.getInput().updateInputMode(GamePlayInputMode(int32(self.abilities.isFlying()) * 2))
  self.unkfac = false
  MinecraftEventing.fireEventVehicleExited(self, uint32(ftoi64(self.rideDistance) and 0xffffffff'i64),
    (self.getRegion().getLevel2().getCurrentTick().t - self.rideStartTick) div 20'u64)
  if not a1:
    MinecraftEventing.fireEventVehicleExited(self, uint32(ftoi64(self.rideDistance) and 0xffffffff'i64),
      (self.getLevel().getCurrentTick().t - self.rideStartTick) div 20'u64)
  self.unk12a4 = 0
  self.jumpRidingScale = 0
  Mob_stopRiding(self, a0, a1)
  self.clientInstance.getGameRenderer().unk276 = true

proc portalTriggerPitch(self: LocalPlayer): float32 =
  float32(float64(self.random.genrand_int32()) * 2.3283064365386963e-10) * 0.4'f32 + 0.8'f32

proc changeDimension(self: LocalPlayer, dimensionId: DimensionId) {.impl: "localplayer_changeDimension".} =
  let fromDimension = self.getDimensionId()
  let request = (ref ChangeDimensionRequest)(state: 0, serverData: cast[pointer](self.clientInstance.getServerData()),
    fromDimension: fromDimension, toDimension: dimensionId, position: Vec3.ZERO, usePortal: true, respawn: false)
  if int32(dimensionId) == 1 or int32(fromDimension) == 1:
    let portal = self.getRegion().getBlockAndData(self.portalBlockPos)
    self.portalEntranceAxis = int32(PortalBlock.getAxis(int32(portal.data)))
    self.portalBlockPos = BlockPos.MAX
  self.preloadingProgress = 0'f32
  self.clientInstance.playUI("portal.trigger", 0.25'f32, self.portalTriggerPitch())
  self.clientInstance.getScreenChooser().pushNetherProgressScreen(not self.getLevel().isClientSide())
  self.getLevel().requestPlayerChangeDimension(self, request)
  self.loadingState = 4

proc changeDimension(self: LocalPlayer, changeDimensionPacket: ChangeDimensionPacket) {.impl: "localplayer_changeDimensionV2".} =
  let fromDimension = self.getDimensionId()
  let toDimension = changeDimensionPacket.dimension
  if int32(fromDimension) == 1 or toDimension == 1:
    self.portalCooldown = self.getPortalCooldown()
  let request = (ref ChangeDimensionRequest)(state: 0, serverData: cast[pointer](self.clientInstance.getServerData()),
    fromDimension: fromDimension, toDimension: DimensionId(toDimension), position: changeDimensionPacket.pos,
    usePortal: false, respawn: false)
  self.preloadingProgress = 0'f32
  self.clientInstance.getScreenChooser().pushNetherProgressScreen(not self.getLevel().isClientSide())
  self.clientInstance.playUI("portal.trigger", 0.25'f32, self.portalTriggerPitch())
  self.getLevel().requestPlayerChangeDimension(self, request)
  self.clientInstance.getHoloInput().resetBaseFrameOfReference(1'f32, false)
  self.resetLastHmdAngle()
  self.loadingState = 4
  self.lerpMotion(Vec3(x: 0, y: 0, z: 0))
  self.immobile = true

proc resetLastHmdAngle(self: LocalPlayer) {.impl: "localplayer_resetLastHmdAngle".} =
  let view = self.clientInstance.getHoloInput().getTransform(TransformSpace(0x14), TransformSpace(0xf), TransformSpace(0))
  self.lastHmdAngle = -MceMathUtility.getBestHorizDirFromViewMatrix(view)

proc changeDimensionWithCredits(self: LocalPlayer, dimensionId: DimensionId) {.impl: "localplayer_changeDimensionWithCredits".} =
  let self {.cursor.} = self
  if self.getLevel().isPlayerSuspended(self):
    return
  self.getLevel().suspendPlayer(self)
  self.clientInstance.getScreenChooser().pushCreditsScreen(proc () {.closure, raises: [].} =
    self.getLevel().resumePlayer(self)
    self.changeDimension(dimensionId))

proc setPlayerGameType(self: LocalPlayer, gameType: GameType) {.impl: "localplayer_setPlayerGameType".} =
  if int32(self.gameType) != int32(gameType):
    if self.getLevel().isClientSide():
      if (int32(self.getPermissions()) and 0xff) != 0:
        self.packetSender.send(SetPlayerGameTypePacket(unk4: 2, unk8: 1, gameType: int32(gameType)))
  Player_setPlayerGameType(self, gameType)

proc getControllingPlayer(self: LocalPlayer): EntityUniqueID {.impl: "localplayer_getControllingPlayer".} =
  self.getUniqueID()

proc fireDimensionChanged(self: LocalPlayer) {.impl: "localplayer_fireDimensionChanged".} =
  Player_fireDimensionChanged(self)
  self.clientInstance.onDimensionChanged()
  self.clientInstance.getGameRenderer().unk268 = 0'f32
  self.rideID = EntityUniqueID(id: -1)

proc checkFallDamage(self: LocalPlayer, a0: float32, a1: bool) {.impl: "localplayer_checkFallDamage".} =
  let vr = self.clientInstance.getHoloInput().isVRMode()
  if a1:
    if vr:
      self.PostJumpFrameOfReferenceAdjustCheck(true)
    if self.abilities.getBool(Abilities.FLYING):
      self.fallDistance = 0'f32
  Entity_checkFallDamage(self, a0, a1)

proc PostJumpFrameOfReferenceAdjustCheck(self: LocalPlayer, a0: bool) {.impl: "localplayer_PostJumpFrameOfReferenceAdjustCheck".} =
  if not a0:
    return
  if 0'f32 >= self.fallDistance:
    return
  var scale = (self.fallDistance + -2'f32) * 0.1'f32
  if not (scale < 1'f32):
    scale = 1'f32
  if scale > 0.05'f32:
    if not self.clientInstance.isLivingroomMode():
      self.clientInstance.getHoloInput().resetBaseFrameOfReference(scale, true)
      self.clientInstance.getGameRenderer().unk276 = true

proc causeFallDamage(self: LocalPlayer, a0: float32) {.impl: "localplayer_causeFallDamage".} =
  let jump = self.getEffect(MobEffect.JUMP)
  var boost = 0'f32
  if jump != nil:
    boost = float32(jump[].getAmplifier() + 1)
  let damage = ceil((-3'f32 - boost) + self.getAttribute(SharedAttributes.FALL_DAMAGE).getCurrentValue() * a0)
  if not (damage > 0'f32):
    return
  let sound = if not (damage > 4'f32): 0x18'i32 else: 0x17'i32
  self.playSynchronizedSound(LevelSoundEvent(sound), self.getAttachPos(EntityLocation(0)), -1, false)
  let y = self.pos.y
  self.packetSender.send(EntityFallPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), fallDistance: a0,
    inVoid: 0'f32 > y))
  let source = newEntityDamageSource(EntityDamageCause(5))
  if not (y >= 0'f32):
    source.cause = EntityDamageCause(0xc)
  discard self.hurt(source, ftoi(damage), true, false)
  if not self.isSilent():
    let region = self.getRegion()
    let x = ftoiFloor(self.pos.x)
    let below = ftoiFloor((self.pos.y + -0.2'f32) - self.heightOffset)
    let z = ftoiFloor(self.pos.z)
    let blockId = region.getBlockID(x, below, z)
    self.playSynchronizedSound(LevelSoundEvent(8), self.getAttachPos(EntityLocation(0)), int32(blockId.value), false)

proc setRideInputFor(self: LocalPlayer, entity: Entity) {.impl: "localplayer_setRideInputFor".} =
  if entity.hasCategory(EntityCategory(0x20000)):
    if not self.clientInstance.isInGame():
      self.pendingBoatInput = true
    else:
      self.clientInstance.getInput().updateInputMode(GamePlayInputMode(1))
  elif entity.hasCategory(EntityCategory(0x10000)):
    if not self.clientInstance.isInGame():
      self.pendingMinecartInput = true
    else:
      self.clientInstance.getInput().updateInputMode(GamePlayInputMode(4))

proc crit(self: LocalPlayer, entity: Entity) {.impl: "localplayer_crit".} =
  self.clientInstance.getLevelRenderer().particleEngine[].createTrackingEmitter(entity, ParticleType(2))
  Player_crit(self, entity)

proc checkSuperSonic(self: LocalPlayer, blockPos: BlockPos, localPlayerMovementAxis: LocalPlayerMovementAxis): bool {.impl: "localplayer_checkSuperSonic".} =
  let region = self.region
  if region.getBlock(blockPos).isSolid():
    return false
  let west = region.getBlock(BlockPos(x: blockPos.x -% 1, y: blockPos.y, z: blockPos.z))
  let east = region.getBlock(BlockPos(x: blockPos.x +% 1, y: blockPos.y, z: blockPos.z))
  let south = region.getBlock(BlockPos(x: blockPos.x, y: blockPos.y, z: blockPos.z +% 1))
  let north = region.getBlock(BlockPos(x: blockPos.x, y: blockPos.y, z: blockPos.z -% 1))
  let above = region.getBlock(BlockPos(x: blockPos.x, y: blockPos.y +% 1, z: blockPos.z))
  let below = region.getBlock(BlockPos(x: blockPos.x, y: blockPos.y -% 1, z: blockPos.z))
  case int32(localPlayerMovementAxis)
  of 2:
    east.isSolid() and west.isSolid() and above.isSolid() and below.isSolid()
  of 1:
    east.isSolid() and west.isSolid() and north.isSolid() and south.isSolid()
  of 0:
    north.isSolid() and south.isSolid() and above.isSolid() and below.isSolid()
  else:
    false

proc checkMovementStats(self: LocalPlayer, vec3: Vec3) {.impl: "localplayer_checkMovementStats".} =
  let step = sqrt(vec3.z * vec3.z + vec3.x * vec3.x + vec3.y * vec3.y)
  let travelled = self.travelledDistance + step
  self.travelledDistance = travelled
  if travelled > Player.DISTANCE_TO_TRAVELLED_EVENT:
    self.clientInstance.getEventing().fireEventPlayerTravelled(self, self.travelledDistance)
    self.travelledDistance = 0
  if not self.level.isClientSide():
    let moved = step + self.transformDistance
    self.transformDistance = moved
    if moved > Player.DISTANCE_TO_TRANSFORM_EVENT:
      MinecraftEventing.fireEventPlayerTransform(self)
      self.transformDistance = 0
  Player_checkMovementStats(self, vec3)

proc getCurrentStructureFeature(self: LocalPlayer): int32 {.impl: "localplayer_getCurrentStructureFeature".} =
  int32(self.structureFeature)

proc isTeacher(self: LocalPlayer): bool {.impl: "localplayer_isTeacher".} =
  self.teacher

proc setTeacher(self: LocalPlayer) {.impl: "localplayer_setTeacher".} =
  self.teacher = true

proc displayItemActivation(self: LocalPlayer, itemInstance: ItemInstance) {.impl: "localplayer_displayItemActivation".} =
  discard self.activatedItem.assign(itemInstance)
  self.itemActivationTicks = 40
  let first = float32(float64(self.random.genrand_int32()) * 2.3283064365386963e-10)
  self.activationOffsetX = first + -1.0'f32 + first
  let second = float32(float64(self.random.genrand_int32()) * 2.3283064365386963e-10)
  self.activationOffsetY = -1.0'f32 + second + second

proc getActivatedItem(self: LocalPlayer): ptr ItemInstance {.impl: "localplayer_getActivatedItem".} =
  addr self.activatedItem

proc getItemActivationTicks(self: LocalPlayer): int32 {.impl: "localplayer_getItemActivationTicks".} =
  self.itemActivationTicks

proc getItemActivationOffsetX(self: LocalPlayer): int32 {.impl: "localplayer_getItemActivationOffsetX".} =
  ftoi(self.activationOffsetX)

proc getItemActivationOffsetY(self: LocalPlayer): int32 {.impl: "localplayer_getItemActivationOffsetY".} =
  ftoi(self.activationOffsetY)

proc chorusFruitTeleport(self: LocalPlayer) {.impl: "localplayer_chorusFruitTeleport".} =
  let origin = self.pos
  let baseX = origin.x + -8.0'f32
  let baseY = origin.y + -8.0'f32
  let baseZ = -8.0'f32 + self.pos.z
  var attempt = 0
  while true:
    let x = float32(float64(self.random.genrand_int32()) * 2.3283064365386963e-10) * 16.0'f32 + baseX
    var y = float32(float64(self.random.genrand_int32()) * 2.3283064365386963e-10) * 16.0'f32 + baseY
    let top = float32(int32(self.region.maxHeight) - 1)
    y = if top < y: top else: maxss(y, 0.0'f32)
    let z = float32(float64(self.random.genrand_int32()) * 2.3283064365386963e-10) * 16.0'f32 + baseZ
    if self.tryTeleportTo(Vec3(x: x, y: y, z: z), true, true, 2, 1):
      break
    inc attempt
    if 0xf < attempt:
      return
  self.level.broadcastDimensionEvent(self.region, LevelEvent(0x3fa), origin, 0, nil)
  if not self.isSilent():
    return
  self.level.broadcastDimensionEvent(self.region, LevelEvent(0x3fa), self.pos, 0, nil)

proc die(self: LocalPlayer, entityDamageSource: EntityDamageSource) {.impl: "localplayer_die".} =
  self.clientInstance.onGameEventNotification(UiGameEventNotification(1))
  Player_die(self, entityDamageSource)
  self.clientInstance.getInput().updateInputMode(GamePlayInputMode(0))

proc onGameEventNotification(self: LocalPlayer, uiGameEventNotification: UiGameEventNotification) {.impl: "localplayer_onGameEventNotification".} =
  self.clientInstance.onGameEventNotification(uiGameEventNotification)

proc getBob(self: LocalPlayer): ptr Vec2 {.impl: "localplayer_getBob".} =
  addr self.headBob

proc getBobOld(self: LocalPlayer): ptr Vec2 {.impl: "localplayer_getBobOld".} =
  addr self.headBobOld

proc setItemSlot(self: LocalPlayer, slot: EquipmentSlot, item: var ItemInstance): bool {.impl: "localplayer_setItemSlot".} =
  Mob_setItemSlot(self, slot, item)

proc setOffhandSlot(self: LocalPlayer, itemInstance: ItemInstance) {.impl: "localplayer_setOffhandSlot".} =
  Mob_setOffhandSlot(self, itemInstance)
  if not itemInstance.isNull():
    MinecraftEventing.fireEventItemEquipped(self, itemInstance, 1)
  let runtimeId = self.getRuntimeID()
  let selectedSlot = self.getSelectedItemSlot()
  self.level.getPacketSender().send(MobEquipmentPacket(unk4: 2, unk8: 1, runtimeId: runtimeId, item: initItemInstance(self.hand[1]), slot: 0,
    selectedSlot: selectedSlot, unk48: false, containerId: 0x77, slotByte: 0,
    selectedSlotByte: uint8(selectedSlot and 0xff), containerIdByte: 0x77))

proc setArmor(self: LocalPlayer, armorSlot: ArmorSlot, itemInstance: ItemInstance) {.impl: "localplayer_setArmor".} =
  Mob_setArmor(self, armorSlot, itemInstance)
  if not itemInstance.isNull():
    MinecraftEventing.fireEventItemUsed(self, itemInstance, MinecraftEventingUseMethod(0))
    MinecraftEventing.fireEventItemEquipped(self, itemInstance, int32(armorSlot) + 2)
    if self.armor[0].getId() == int32(Item.mHelmet_iron.id):
      if self.armor[1].getId() == int32(Item.mChestplate_iron.id):
        if self.armor[2].getId() == int32(Item.mLeggings_iron.id):
          if self.armor[3].getId() == int32(Item.mBoots_iron.id):
            MinecraftEventing.fireEventAwardAchievement(self, MinecraftEventingAchievementIds(0x15))

proc startRiding(self: LocalPlayer, ride: Entity): bool {.impl: "localplayer_startRiding".} =
  if not Entity_startRiding(self, ride):
    return false
  self.clientInstance.getInput().updateInputMode(GamePlayInputMode(5))
  self.setRideInputFor(ride)
  let rideName = GlobalScope.entityTypeToString(EntityType(ride.getEntityTypeId()), EntityTypeNamespaceRules(0))
  self.clientInstance.getGuiData().showTipMessage(I18n.get("action.hint.exit." & rideName))
  self.rideStartPos = ride.getPos()
  self.rideDistance = 0
  self.rideStartTick = self.getRegion().getLevel2().getCurrentTick().t
  self.abilities.setAbility(abilityFlying, false)
  if self.clientInstance.getHoloInput().isVRMode():
    self.clientInstance.getHoloInput().resetBaseFrameOfReference(1'f32, false)
    self.clientInstance.getHoloInput().holoUITimeout = 2
    self.clientInstance.getGameRenderer().unk25c = 0'f32
    self.clientInstance.getGameRenderer().unk276 = true
  true

proc stopLoading(self: LocalPlayer) {.impl: "localplayer_stopLoading".} =
  self.unk1131 = true
  self.loadingState = 0x10
  self.resetPos(false)

proc getPreloadingProgress(self: LocalPlayer): float32 {.impl: "localplayer_getPreloadingProgress".} =
  self.preloadingProgress

proc getEventing(self: LocalPlayer): MinecraftEventing {.impl: "localplayer_getEventing".} =
  self.clientInstance.getEventing()

proc isInTrialMode(self: LocalPlayer): bool {.impl: "localplayer_isInTrialMode".} =
  false

proc addRegionListener(self: LocalPlayer, a0: ptr LocalPlayerRegionListener) {.impl: "localplayer_addRegionListener".} =
  self.regionListeners.add(a0)

proc removeRegionListener(self: LocalPlayer, a0: ptr LocalPlayerRegionListener) {.impl: "localplayer_removeRegionListener".} =
  var count = 0
  for i in 0 ..< self.regionListeners.len:
    if self.regionListeners[i] != a0:
      self.regionListeners[count] = self.regionListeners[i]
      inc count
  self.regionListeners.setLen(count)

proc pickBlockCreative(self: LocalPlayer, hitResult: HitResult, a1: bool) {.impl: "localplayer_pickBlockCreative".} =
  if (int32(self.getSupplies().getSelectedSlot().containerId) and 0xff) == 0x7b:
    return
  let kind = int32(hitResult.kind)
  if (kind and not 1'i32) == 2:
    return
  var picked = initItemInstance()
  if kind == 1:
    let entity = hitResult.entity
    if entity.hasCategory(EntityCategory(2)):
      if Entity.isSpawnableInCreative(EntityType(entity.getEntityTypeId())):
        picked = initItemInstance(Item.mMobPlacer, 1,
          int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(entity.getEntityTypeId()))))
    else:
      let entityType = int32(entity.getEntityTypeId())
      case entityType
      of 0x47:
        picked = initItemInstance(Item.mEndCrystal)
      of 0x5a:
        picked = initItemInstance(Item.mBoat, 1, int32(Boat(entity).getWoodID()))
      of 0x80054:
        picked = initItemInstance(Item.mMinecart)
      of 0x80060:
        picked = initItemInstance(Item.mHopperMinecart)
      of 0x80061:
        picked = initItemInstance(Item.mTNTMinecart)
      of 0x80062:
        picked = initItemInstance(Item.mChestMinecart)
      of 0x80064:
        picked = initItemInstance(Item.mCommandBlockMinecart)
      of 0x400053:
        picked = initItemInstance(Item.mPainting)
      else:
        discard
  elif kind == 0:
    let region = self.getRegion()
    let full = region.getBlockAndData(hitResult.blockPos)
    let blk = Block.mBlocks[full.id.value]
    if blk.getMaterial().isType(MaterialType(0)):
      return
    if blk.getMaterial().isLiquid():
      return
    picked = blk.asItemInstance(region, hitResult.blockPos, int32(full.data))
    if a1 and int32(blk.getBlockEntityType()) != 0:
      if region.getLevel2().isClientSide():
        let slot = self.getSupplies().getSelectedSlot().slot
        region.getLevel2().getPacketSender().send(BlockPickRequestPacket(unk4: 2, unk8: 1, pos: hitResult.blockPos,
          slot: uint8(slot and 0xff)))
        return
      picked.addCustomUserData(region.getBlockEntity(hitResult.blockPos), region)
  if not picked.isNull():
    self.addItemCreative(picked)

proc addItemCreative(self: LocalPlayer, itemInstance: ItemInstance) {.impl: "localplayer_addItemCreative".} =
  let supplies = self.getSupplies()
  let linked = supplies.getLinkedSlotForExactItem(itemInstance)
  let numSlots = self.clientInstance.getGuiData().getNumSlots()
  let selected = supplies.getSelectedSlot()
  if int32(selected.containerId) != 0:
    return
  var slot = selected.slot
  if linked >= 0 and linked < numSlots:
    let picked = initItemInstance(itemInstance)
    var previous = initItemInstance()
    let current = addr supplies.getLinked(slot)
    if current[].valid and current[].item != nil and not current[].isNull():
      previous = initItemInstance(supplies.getLinked(slot))
    let pickedInventorySlot = supplies.getLinkedSlot(linked)
    let previousInventorySlot = supplies.getLinkedSlot(slot)
    if not previous.isNull():
      supplies.setItem(previousInventorySlot, previous, ContainerID(0))
      discard supplies.linkSlot(linked, previousInventorySlot)
      supplies.setItem(linked, previous, ContainerID(0))
    else:
      supplies.unlinkSlot(linked)
    supplies.setItem(pickedInventorySlot, picked, ContainerID(0))
    discard supplies.linkSlot(slot, pickedInventorySlot)
    supplies.setItem(slot, picked, ContainerID(0))
    supplies.selectSlot(slot, ContainerID(0))
    if self.getLevel().isClientSide():
      self.packetSender.send(ContainerSetSlotPacket(unk4: 2, unk8: 1, containerId: 0x7a, slot: pickedInventorySlot,
        hotbarSlot: slot, item: initItemInstance(picked), selectSlot: 0))
      self.packetSender.send(ContainerSetSlotPacket(unk4: 2, unk8: 1, containerId: 0x7a, slot: previousInventorySlot,
        hotbarSlot: linked, item: initItemInstance(previous), selectSlot: 0))
  else:
    let picked = initItemInstance(itemInstance)
    var offset = 0'i32
    while offset < 9:
      let candidate = (slot + offset) mod 9
      if supplies.getItem(candidate, ContainerID(0)).isNull():
        slot = candidate
        break
      inc offset
    var inventorySlot = supplies.getLinkedSlotsCount()
    while true:
      if supplies.getLinkedSlotsCount() + 8 < inventorySlot:
        break
      var i = 0'i32
      var taken = false
      while true:
        if supplies.getLinkedSlotsCount() <= i:
          break
        if i != slot and supplies.getLinkedSlot(i) == inventorySlot:
          taken = true
          break
        inc i
      if not taken:
        break
      inc inventorySlot
    supplies.setItem(inventorySlot, picked, ContainerID(0))
    discard supplies.linkSlot(slot, inventorySlot)
    supplies.setItem(slot, picked, ContainerID(0))
    supplies.selectSlot(slot, ContainerID(0))
  let held {.cursor.} = supplies.getSelectedItem()[]
  if held.valid and held.item != nil and not held.isNull():
    self.clientInstance.getGuiData().showPopupNotice(held.getName(), held.getEffectName())
  self.clientInstance.getGuiData().flashSlot(supplies.getSelectedSlot().slot)

proc getInventoryMenu(self: LocalPlayer): InventoryMenu {.impl: "localplayer_getInventoryMenu".} =
  self.inventoryMenu

proc getPortalEffectTime(self: LocalPlayer): float32 {.impl: "localplayer_getPortalEffectTime".} =
  self.portalEffectTime

proc setPortalEffectTime(self: LocalPlayer, value: float32) {.impl: "localplayer_setPortalEffectTime".} =
  self.portalEffectTime = value

proc getOPortalEffectTime(self: LocalPlayer): float32 {.impl: "localplayer_getOPortalEffectTime".} =
  self.oPortalEffectTime

proc setOPortalEffectTime(self: LocalPlayer, value: float32) {.impl: "localplayer_setOPortalEffectTime".} =
  self.oPortalEffectTime = value

proc onEffectRemoved(self: LocalPlayer, mobEffectInstance: var MobEffectInstance) {.impl: "localplayer_onEffectRemoved".} =
  if mobEffectInstance.getId() == MobEffect.CONFUSION.getId() and self.insideBlockId.value != Block.mPortal.blockId.value:
    self.portalEffectTime = 0
    self.unk1272 = false
  Mob_onEffectRemoved(self, mobEffectInstance)

proc getInventoryOptions(self: LocalPlayer): var InventoryOptions {.impl: "localplayer_getInventoryOptions".} =
  self.inventoryOptions

proc setInventoryOptions(self: LocalPlayer, inventoryOptions: InventoryOptions) {.impl: "localplayer_setInventoryOptions".} =
  self.inventoryOptions = inventoryOptions

proc getJumpRidingScale(self: LocalPlayer): float32 {.impl: "localplayer_getJumpRidingScale".} =
  self.jumpRidingScale

proc playSynchronizedSound(self: LocalPlayer, levelSoundEvent: LevelSoundEvent, vec3: Vec3, a2: int32, a3: bool) {.impl: "localplayer_playSynchronizedSound".} =
  if not self.getLevel().isClientSide():
    Entity_playSynchronizedSound(self, levelSoundEvent, vec3, a2, a3)
  else:
    let typeId = self.getEntityTypeId()
    let baby = self.isBaby()
    self.packetSender.send(LevelSoundEventPacket(unk4: 2, unk8: 1, sound: uint8(int32(levelSoundEvent) and 0xff), pos: vec3,
      extraData: a2, pitch: int32(typeId), unk24: baby, unk25: a3))

proc hasBossRegistered(self: LocalPlayer, entityUniqueID: EntityUniqueID): bool {.impl: "localplayer_hasBossRegistered".} =
  entityUniqueID in self.trackedBosses

proc addExperience(self: LocalPlayer, a0: int32) {.impl: "localplayer_addExperience".} =
  self.clientInstance.onGameEventNotification(UiGameEventNotification(8))
  Player_addExperience(self, a0)

proc addLevels(self: LocalPlayer, a0: int32) {.impl: "localplayer_addLevels".} =
  self.clientInstance.onGameEventNotification(UiGameEventNotification(8))
  Player_addLevels(self, a0)

proc setLeavingLevel(self: LocalPlayer, value: bool) {.impl: "localplayer_setLeavingLevel".} =
  self.leavingLevel = value

proc handleEntityEvent(self: LocalPlayer, entityEvent: EntityEvent, a1: int32) {.impl: "localplayer_handleEntityEvent".} =
  if int32(entityEvent) != 0x42:
    if int32(entityEvent) == 0x41:
      self.clientInstance.getLevelRenderer().particleEngine[].createTrackingEmitter(self, ParticleType(0x2b))
      discard self.activatedItem.assign(self.getEquippedTotem()[])
      self.itemActivationTicks = 40
      let first = float32(float64(self.random.genrand_int32()) * 2.3283064365386963e-10)
      self.activationOffsetX = first + -1.0'f32 + first
      let second = float32(float64(self.random.genrand_int32()) * 2.3283064365386963e-10)
      self.activationOffsetY = -1.0'f32 + second + second
      discard self.consumeTotem()
      MinecraftEventing.fireEventPlayerSaved(self)
      return
    if int32(entityEvent) != 0x23:
      Player_handleEntityEvent(self, entityEvent, a1)
      return
    self.clientInstance.getLevelRenderer().particleEngine[].addCustomParticle(MiningFatigueParticle(unk4: 0, removed: false))
    self.playSound(LevelSoundEvent(0x56), self.getPos(), -1)
    return
  self.structureFeature = cast[int8](uint8(a1 and 0xff))
  self.checkForTreasureHunter()

proc checkForTreasureHunter(self: LocalPlayer) {.impl: "localplayer_checkForTreasureHunter".} =
  let selected = self.getSelectedItem()
  if selected[].getId() != int32(Item.mFilledMap.id):
    return
  if self.structureFeature == 4:
    if int16(selected[].getAuxValue()) == 3:
      MinecraftEventing.fireEventAwardAchievement(self, MinecraftEventingAchievementIds(0x43))
      return
  if self.structureFeature != 8:
    return
  if int16(selected[].getAuxValue()) != 4:
    return
  MinecraftEventing.fireEventAwardAchievement(self, MinecraftEventingAchievementIds(0x43))

proc isEntityRelevant(self: LocalPlayer, entity: Entity): bool {.impl: "localplayer_isEntityRelevant".} =
  true
