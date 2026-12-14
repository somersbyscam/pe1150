import api

proc construct(self: var BossComponent, mob: Mob, darkenSky: bool) {.impl: "bosscomponent_construct".} =
  self.mob = mob
  self.healthBarVisible = true
  self.healthPercent = 1.0
  self.shouldDarkenSky = darkenSky
  self.createWorldFog = false
  self.color = BossBarColor(5)
  self.overlay = BossBarOverlay(0)
  self.unk18 = false
  self.unk1c = 0
  self.unk20 = mob.getHealth()
  self.rangeSqr = 3000
  self.unk28 = systemClockNowNs() -% 900000000'i64
  self.playerParty = initHashMap[MceUUID, int32](10)

proc tick(self: var BossComponent) {.impl: "bosscomponent_tick".} =
  let health = self.mob.getHealth()
  if self.unk20 != health:
    self.unk20 = health
    let current = float32(health)
    var percent = current / float32(self.mob.getMaxHealth())
    percent = minss(percent, 1'f32)
    self.healthPercent = percent
    self.broadcastBossEvent(BossEventUpdateType(4))
  let next = self.unk28 +% 1000000000'i64
  if next < systemClockNowNs():
    self.handleRegisterPlayers()
    self.unk28 = systemClockNowNs()

proc broadcastBossEvent(self: var BossComponent, kind: BossEventUpdateType) {.impl: "bosscomponent_broadcastBossEvent".} =
  if self.unk1c < 1:
    self.mob.getLevel().broadcastBossEvent(kind, self.mob)
    return
  for uuid in self.mob.getLevel().getPlayerList().keys:
    let player = self.mob.getLevel().getPlayer(uuid)
    if player != nil and player.getTrackedBosses().len != 0:
      self.sendBossEvent(kind, player)

proc handleRegisterPlayers(self: var BossComponent) {.impl: "bosscomponent_handleRegisterPlayers".} =
  for uuid in self.mob.getLevel().getPlayerList().keys:
    let player = self.mob.getLevel().getPlayer(uuid)
    if player == nil:
      continue
    var tracked = false
    for id in player.getTrackedBosses():
      if id.id == self.mob.getUniqueID().id:
        tracked = true
        break
    if player.getDimension().getId() != self.mob.getDimension().getId() or
        float32(self.rangeSqr) <= self.mob.distanceToSqr(Entity(player)):
      if tracked:
        self.sendBossEvent(BossEventUpdateType(2), player)
    elif not tracked and self.healthBarVisible:
      self.sendBossEvent(BossEventUpdateType(0), player)

proc setDarkenSky(self: var BossComponent, darken: bool) {.impl: "bosscomponent_setDarkenSky".} =
  if self.shouldDarkenSky != darken:
    self.shouldDarkenSky = darken
    self.broadcastBossEvent(BossEventUpdateType(6))

proc getShouldDarkenSky(self: var BossComponent): bool {.impl: "bosscomponent_getShouldDarkenSky".} = self.shouldDarkenSky

proc registerPlayer(self: var BossComponent, player: Player) {.impl: "bosscomponent_registerPlayer".} =
  if player != nil and self.healthBarVisible:
    self.unk1c = self.unk1c +% 1
    if self.mob.getLevel().getPrimaryLocalPlayer() != player:
      player.registerTrackedBoss(self.mob.getUniqueID())

proc unRegisterPlayer(self: var BossComponent, player: Player) {.impl: "bosscomponent_unRegisterPlayer".} =
  if player != nil:
    if self.mob.getLevel().getPrimaryLocalPlayer() == player:
      self.mob.getLevel().broadcastBossEvent(BossEventUpdateType(2), self.mob)
    else:
      player.unRegisterTrackedBoss(self.mob.getUniqueID())
    self.unk1c = self.unk1c -% 1

proc getOwnerUniqueID(self: var BossComponent): EntityUniqueID {.impl: "bosscomponent_getOwnerUniqueID".} = self.mob.getUniqueID()

proc setHealthBarVisible(self: var BossComponent, visible: bool) {.impl: "bosscomponent_setHealthBarVisible".} =
  if visible != self.healthBarVisible:
    self.healthBarVisible = visible
    self.broadcastBossEvent(BossEventUpdateType(if visible: 0 else: 2))

proc isHealthBarVisible(self: var BossComponent): bool {.impl: "bosscomponent_isHealthBarVisible".} = self.healthBarVisible

proc getName(self: var BossComponent): string {.impl: "bosscomponent_getName".} = self.mob.getNameTag()

proc setName(self: var BossComponent, name: string) {.impl: "bosscomponent_setName".} = self.mob.setNameTag(name)

proc setPercent(self: var BossComponent, percent: float32) {.impl: "bosscomponent_setPercent".} =
  if zfNe(self.healthPercent, percent):
    self.healthPercent = percent
    self.broadcastBossEvent(BossEventUpdateType(4))

proc getHealthPercent(self: var BossComponent): float32 {.impl: "bosscomponent_getHealthPercent".} = self.healthPercent

proc getColor(self: var BossComponent): BossBarColor {.impl: "bosscomponent_getColor".} = self.color

proc setColor(self: var BossComponent, color: BossBarColor) {.impl: "bosscomponent_setColor".} =
  if int32(self.color) != int32(color):
    self.color = color
    self.broadcastBossEvent(BossEventUpdateType(7))

proc setRangeSqr(self: var BossComponent, range: int32) {.impl: "bosscomponent_setRangeSqr".} = self.rangeSqr = range

proc getRangeSqr(self: BossComponent): int32 {.impl: "bosscomponent_getRangeSqr".} = self.rangeSqr

proc getOverlay(self: var BossComponent): BossBarOverlay {.impl: "bosscomponent_getOverlay".} = self.overlay

proc setOverlay(self: var BossComponent, overlay: BossBarOverlay) {.impl: "bosscomponent_setOverlay".} =
  if int32(self.overlay) != int32(overlay):
    self.overlay = overlay
    self.broadcastBossEvent(BossEventUpdateType(7))

proc getCreateWorldFog(self: var BossComponent): bool {.impl: "bosscomponent_getCreateWorldFog".} = self.createWorldFog

proc setCreateWorldFog(self: var BossComponent, fog: bool): BossComponent {.impl: "bosscomponent_setCreateWorldFog".} =
  if fog != self.createWorldFog:
    self.createWorldFog = fog
    self.broadcastBossEvent(BossEventUpdateType(6))
  self

proc isWithinRange(self: BossComponent, player: Player): bool {.impl: "bosscomponent_isWithinRange".} =
  not (self.mob.distanceToSqr(Entity(player)) >= float32(self.rangeSqr))

proc getPlayerParty(self: BossComponent): lent HashMap[MceUUID, int32] {.impl: "bosscomponent_getPlayerParty".} = self.playerParty

proc addPlayerToParty(self: var BossComponent, id: MceUUID, damage: int32) {.impl: "bosscomponent_addPlayerToParty".} =
  let total = self.playerParty.getOrDefault(id, 0'i32) +% damage
  self.playerParty[id] = total

proc sendDeathTelemetry(self: var BossComponent) {.impl: "bosscomponent_sendDeathTelemetry".} =
  let level = self.mob.getLevel()
  level.broadcastEntityEvent(Entity(self.mob), EntityEvent(3), 0)
  for uuid in self.playerParty.keys:
    let player = level.getPlayer(uuid)
    if player != nil:
      let packet = newEventPacket(player, int32(self.playerParty.len), Entity(self.mob))
      player.sendEventPacket(packet)

proc sendBossEvent(self: var BossComponent, kind: BossEventUpdateType, player: Player) {.impl: "bosscomponent_sendBossEvent".} =
  let sender = self.mob.getLevel().getPacketSender()
  let packet = BossEventPacket(unk4: 2, unk8: 1, unkc: 0x200000001'i64,
    bossId: self.mob.getUniqueID(), playerId: EntityUniqueID(id: -1), eventType: cast[uint32](int32(kind)),
    name: self.mob.getNameTag(), healthPercent: self.healthPercent,
    color: cast[uint32](int32(self.color)), overlay: cast[uint32](int32(self.overlay)),
    darkenSky: uint8(ord(self.shouldDarkenSky)), createWorldFog: self.createWorldFog)
  sender.send(player.clientId, packet)
