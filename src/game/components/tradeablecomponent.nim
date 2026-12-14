import api
import game/components/componentstypes
import game/mobs/gamemobsutil

proc construct(self: TradeableComponent, entity: Entity) {.impl: "tradeablecomponent_construct".} =
  self.entity = entity
  self.offers = nil
  self.displayName = ""
  self.deprecatedRecipes = @[]
  defineInt64Data(entity.entityData, 0x44'u16, 0'i64)

proc initFromDefinition(T: typedesc[TradeableComponent]) {.impl: "tradeablecomponent_initFromDefinition".} = discard

proc newServerAiStep(self: TradeableComponent) {.impl: "tradeablecomponent_newServerAiStep".} =
  if self.entity.isTrading():
    return
  let timer = self.updateTimer
  if timer <= 0:
    return
  self.updateTimer = timer - 1
  if timer >= 2:
    return
  if self.needsUpdate:
    var i = 0
    while i < self.offers.recipes.len:
      if self.offers.recipes[i].isDeprecated() and int32(i) notin self.deprecatedRecipes:
        let a = self.entity.random.genrand_int32()
        let b = self.entity.random.genrand_int32()
        self.offers.recipes[i].increaseMaxUses(cast[int32](a mod 6 + 2 + b mod 6))
      inc i
    self.tradeTier = self.tradeTier +% 1
    self.needsUpdate = false
    if self.entity.hasType(EntityType(0x30f)):
      let village = Mob(self.entity).village.lock()
      if village != nil and self.tradingPlayer != nil:
        self.entity.getLevel().broadcastEntityEvent(self.entity, EntityEvent(0x17), 0)
        discard village.modifyStanding(self.tradingPlayer.getUniqueID(), 1)
  Mob(self.entity).addEffect(initMobEffectInstance(MobEffect.REGENERATION.getId(), 200, 0))

proc getInteraction(self: TradeableComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "tradeablecomponent_getInteraction".} =
  if self.entity.isBaby():
    return false
  if not player.getSelectedItem()[].isNull() and player.getSelectedItem().item == Item.mMobPlacer:
    return false
  if not self.entity.isAlive():
    return false
  if self.entity.isTrading():
    return false
  if interaction.shouldCapture():
    let component {.cursor.} = self
    let who = player
    interaction.capture(proc () {.closure, raises: [].} =
      component.entity.setTradingPlayer(who)
      who.openTrading(component.entity.getUniqueID()))
  interaction.setInteractText("action.interact.trade")
  true

proc notifyTrade(self: TradeableComponent, index: int32) {.impl: "tradeablecomponent_notifyTrade".} =
  let recipe = addr self.offers.recipes[index]
  recipe[].increaseUses()
  Mob(self.entity).ambientSoundTime = truncInt32(-self.entity.getAmbientSoundInterval())
  let player = self.entity.getTradingPlayer()
  let sound = LevelSoundEvent(if player == nil: 0x5f else: 0x5c)
  self.entity.playSynchronizedSound(sound, self.entity.getAttachPos(EntityLocation(3)), -1, false)
  if self.entity.getLevel().isClientSide():
    let packet = EntityEventPacket(unk4: 2, unk8: 1, runtimeId: self.entity.getRuntimeID(),
      eventId: 0x3e'u8, data: index)
    self.entity.getLevel().getPacketSender().send(packet)
    return
  var xp = self.entity.random.genrand_int32()
  if recipe[].getUses() == 1 or self.entity.random.genrand_int32() mod 5 == 0:
    self.deprecatedRecipes.setLen(0)
    self.updateTimer = 40
    self.needsUpdate = true
    self.willing = true
    self.tradingPlayer = Entity(player)
    xp = (xp and 3) or 8
  else:
    xp = (xp and 3) + 3
  if recipe[].isDeprecated():
    self.deprecatedRecipes.add index
  if recipe[].getBuyAItem().item == Item.mEmerald:
    self.riches = self.riches +% int32(cast[uint8](recipe[].getBuyAItem().count))
  if recipe[].shouldRewardExp():
    ExperienceOrb.spawnOrbs(self.entity.getRegion(), self.entity.getPos(), cast[int32](xp),
      ExperienceOrbDropType(0), player)

proc notifyTradeUpdated(self: TradeableComponent, item: var ItemInstance) {.impl: "tradeablecomponent_notifyTradeUpdated".} =
  let time = float32(Mob(self.entity).ambientSoundTime)
  if time > 20'f32 - self.entity.getAmbientSoundInterval():
    Mob(self.entity).ambientSoundTime = truncInt32(-self.entity.getAmbientSoundInterval())
    let sound = LevelSoundEvent(if item.isNull(): 0x5e else: 0x5d)
    self.entity.playSound(sound, self.entity.getAttachPos(EntityLocation(3)), -1)

proc getOffers(self: TradeableComponent): MerchantRecipeList {.impl: "tradeablecomponent_getOffers".} =
  discard self.refreshTrades()
  self.offers

proc rollCount(self: TradeableComponent, item: TradeItem): int32 =
  result = item.minCount
  let span = cast[uint32](item.maxCount -% item.minCount)
  if span != 0:
    result = result +% cast[int32](self.entity.random.genrand_int32() mod span)

proc refreshTrades(self: TradeableComponent): bool {.impl: "tradeablecomponent_refreshTrades".} =
  if self.entity.getLevel().isClientSide():
    return false
  let description = self.entity.description.tradeTable
  if description.table.len == 0:
    return false
  self.displayName = description.displayName
  let tables = self.entity.getRegion().getLevel2().getTradeTables()
  if tables == nil:
    return false
  let table = tables[].fetchTable(description.table)
  if table == nil:
    return false
  if self.offers == nil:
    self.offers = newMerchantRecipeList()
  let last = int32(table.tiers.len) - 1
  if last <= self.tradeTier:
    self.tradeTier = last
  if self.tradeTier < 0:
    return true
  var index = 0'i32
  var tier = 0'i32
  while true:
    for trade in table.tiers[tier]:
      if index < int32(self.offers.recipes.len):
        inc index
        continue
      if trade.gives.len == 0 or trade.wants.len == 0:
        continue
      var buyA = initItemInstance(trade.wants[0].id, self.rollCount(trade.wants[0]), trade.wants[0].aux)
      var sell = initItemInstance(trade.gives[0].id, self.rollCount(trade.gives[0]), trade.gives[0].aux)
      var context = initLootTableContext(0'f32, self.entity.getLevel(), self.entity, nil, nil)
      for function in trade.gives[0].functions:
        let cost = function.apply(sell, self.entity.random, trade, context)
        if cost > 0:
          let maxStack = buyA.getMaxStackSize()
          let wanted = uint8(cast[uint32](cost) and 0xff)
          buyA.count = if maxStack < wanted: maxStack else: wanted
      var recipe: MerchantRecipe
      if trade.wants.len > 1:
        let buyB = initItemInstance(trade.wants[1].id, self.rollCount(trade.wants[1]), trade.wants[1].aux)
        recipe = initMerchantRecipe(buyA, buyB, sell)
      else:
        recipe = initMerchantRecipe(buyA, sell)
      recipe.setRewardExp(trade.rewardExp)
      recipe.setMaxUses(trade.maxUses)
      self.offers.recipes.add recipe
      inc index
    if self.tradeTier <= tier:
      return true
    inc tier

proc createDataPacket(self: TradeableComponent, id: ContainerID): UpdateTradePacket {.impl: "tradeablecomponent_createDataPacket".} =
  var trader = EntityUniqueID(id: -1)
  if self.tradingPlayer != nil:
    trader = self.tradingPlayer.getUniqueID()
  discard self.refreshTrades()
  let tag = self.offers.createTag()
  let entityId = self.entity.getUniqueID()
  UpdateTradePacket(unk4: 2, unk8: 1, containerId: cast[uint8](id), containerType: 0xf'u8,
    displayName: self.displayName, unk14: 0, unk18: self.updateTimer, unk1c: self.needsUpdate, willing: self.willing,
    entityId: entityId, playerId: trader, data: tag)

proc setDataFromPacket(self: TradeableComponent, packet: UpdateTradePacket) {.impl: "tradeablecomponent_setDataFromPacket".} =
  self.updateTimer = packet.unk18
  self.needsUpdate = packet.unk1c
  self.willing = packet.willing
  self.tradingPlayer = self.entity.getLevel().fetchEntity(packet.playerId, false)
  self.displayName = packet.displayName
  if self.offers == nil:
    self.offers = newMerchantRecipeList()
  self.offers.load(packet.data)

proc getRecipeChance(self: TradeableComponent, bonus: float32): float32 {.impl: "tradeablecomponent_getRecipeChance".} =
  result = self.recipeChance + bonus
  if 9'f32 < result:
    result = 1.8'f32 - result

proc handleEntityEvent(self: TradeableComponent, event: EntityEvent, data: int32) {.impl: "tradeablecomponent_handleEntityEvent".} =
  case int32(event) and 0xff
  of 0x17: self.addParticlesAroundSelf(ParticleType(0x21))
  of 0x16: self.addParticlesAroundSelf(ParticleType(0x20))
  of 0x15: self.addParticlesAroundSelf(ParticleType(0x11))
  else: discard

proc addParticlesAroundSelf(self: TradeableComponent, particle: ParticleType) {.impl: "tradeablecomponent_addParticlesAroundSelf".} =
  for i in 0 ..< 5:
    let gx = nextGaussian(self.entity.random)
    let gy = nextGaussian(self.entity.random)
    let gz = nextGaussian(self.entity.random)
    let px = self.entity.pos.x
    let fx = float32(float64(self.entity.random.genrand_int32()) * 2.3283064365386963e-10)
    let wx = self.entity.width
    let x = (px - wx) + (fx + fx) * wx
    let py = self.entity.pos.y
    let fy = float32(float64(self.entity.random.genrand_int32()) * 2.3283064365386963e-10)
    let y = (py + 1'f32) + fy * self.entity.height
    let pz = self.entity.pos.z
    let fz = float32(float64(self.entity.random.genrand_int32()) * 2.3283064365386963e-10)
    let wz = self.entity.width
    let z = (pz - wz) + (fz + fz) * wz
    discard self.entity.getLevel().addParticle(particle, Vec3(x: x, y: y, z: z),
      Vec3(x: gx * 0.02'f32, y: gy * 0.02'f32, z: gz * 0.02'f32), 0)

proc getDisplayName(self: TradeableComponent): string {.impl: "tradeablecomponent_getDisplayName".} = self.displayName

proc addAdditionalSaveData(self: TradeableComponent, tag: CompoundTag) {.impl: "tradeablecomponent_addAdditionalSaveData".} =
  tag.putInt("TradeTier", self.tradeTier)
  tag.putInt("Riches", self.riches)
  tag.putBoolean("Willing", self.willing)
  if self.offers != nil:
    tag.put("Offers", self.offers.createTag())

proc readAdditionalSaveData(self: TradeableComponent, tag: CompoundTag) {.impl: "tradeablecomponent_readAdditionalSaveData".} =
  self.tradeTier = tag.getInt("TradeTier")
  self.riches = tag.getInt("Riches")
  self.willing = tag.getBoolean("Willing")
  if tag.contains("Offers", TagType(10)):
    let offers = tag.getCompound("Offers")
    if self.offers == nil:
      self.offers = newMerchantRecipeList()
    self.offers.load(offers)
