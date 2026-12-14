import api

proc setRenderer(self: EntityRenderDispatcher, idx: int, renderer: EntityRenderer) =
  let old = self.renderers[idx]
  self.renderers[idx] = renderer
  if old != nil:
    old.destruct()

proc geometry(group: GeometryGroup, name: string): GeometryPtr =
  group.getGeometry(name)

proc buildRenderers(self: EntityRenderDispatcher, textures: MceTextureGroup, geometryGroup: GeometryGroup, skinGeometryGroup: SkinGeometryGroup) =
  var customGeo = geometryGroup.getGeometry("geometry.humanoid.custom")
  var capeGeo = geometryGroup.getGeometry("geometry.cape")
  let playerModel = newPlayerModel(customGeo, capeGeo)
  self.setRenderer(30, newPlayerRenderer(self, textures, skinGeometryGroup, playerModel, 0'f32))
  destruct(capeGeo)
  destruct(customGeo)
  self.setRenderer(4, newItemRenderer(self, textures))
  let humanoid0 = newHumanoidModel(0'f32, 0'f32, 0x40, 0x20)
  let humanoid1 = newHumanoidModel(1'f32, 0'f32, 0x40, 0x20)
  let humanoid2 = newHumanoidModel(0.5'f32, 0'f32, 0x40, 0x20)
  var zombieTex = textures.getTexture(ResourceLocation(path: "textures/entity/zombie/zombie"), false)
  self.setRenderer(3, newHumanoidMobRenderer(self, humanoid0, humanoid1, humanoid2, zombieTex, 0'f32))
  destruct(zombieTex)
  var pigGeo = geometryGroup.getGeometry("geometry.pig")
  self.setRenderer(8, newPigRenderer(self, textures, pigGeo, 0.7'f32))
  destruct(pigGeo)
  var cowGeo = geometryGroup.getGeometry("geometry.cow")
  let cowModel = newCowModel(cowGeo, false)
  var cowTex = textures.getTexture(ResourceLocation(path: "textures/entity/cow/cow"), false)
  self.setRenderer(6, newMobRenderer(self, cowModel, cowTex, 0'f32))
  destruct(cowTex)
  destruct(cowGeo)
  let tessellator = self.blockTessellator
  var mooshroomGeo = geometryGroup.getGeometry("geometry.mooshroom")
  let mooshroomModel = newCowModel(mooshroomGeo, true)
  self.setRenderer(7, newMushroomCowRenderer(self, textures, tessellator, mooshroomModel, 0'f32))
  destruct(mooshroomGeo)
  var chickenGeo = geometryGroup.getGeometry("geometry.chicken")
  let chickenModel = newChickenModel(chickenGeo)
  self.setRenderer(5, newChickenRenderer(self, textures, chickenModel, 0'f32))
  destruct(chickenGeo)
  var sheepGeo = geometryGroup.getGeometry("geometry.sheep")
  let sheepModel = newSheepModel(sheepGeo)
  var shearedGeo = geometryGroup.getGeometry("geometry.sheep.sheared")
  let shearedModel = newSheepModel(shearedGeo)
  self.setRenderer(9, newSheepRenderer(self, textures, sheepModel, shearedModel, 0'f32))
  destruct(shearedGeo)
  destruct(sheepGeo)
  var skeletonGeo = geometryGroup.getGeometry("geometry.skeleton")
  let skeletonModel = newSkeletonModel(skeletonGeo, false)
  var skeletonArmor1Geo = geometryGroup.getGeometry("geometry.humanoid.armor1")
  let skeletonArmor1 = newSkeletonModel(skeletonArmor1Geo, true)
  var skeletonArmor2Geo = geometryGroup.getGeometry("geometry.humanoid.armor2")
  let skeletonArmor2 = newSkeletonModel(skeletonArmor2Geo, true)
  self.setRenderer(21, newSkeletonRenderer(self, textures, skeletonModel, skeletonArmor1, skeletonArmor2, 0.5'f32))
  destruct(skeletonArmor2Geo)
  destruct(skeletonArmor1Geo)
  destruct(skeletonGeo)
  var zombieGeo = geometryGroup.getGeometry("geometry.zombie")
  let zombieModel = newZombieModel(zombieGeo)
  var zombieArmor1Geo = geometryGroup.getGeometry("geometry.humanoid.armor1")
  let zombieArmor1 = newZombieModel(zombieArmor1Geo)
  var zombieArmor2Geo = geometryGroup.getGeometry("geometry.humanoid.armor2")
  let zombieArmor2 = newZombieModel(zombieArmor2Geo)
  var zombieTex2 = textures.getTexture(ResourceLocation(path: "textures/entity/zombie/zombie"), false)
  self.setRenderer(16, newHumanoidMobRenderer(self, zombieModel, zombieArmor1, zombieArmor2, zombieTex2, 0.5'f32))
  destruct(zombieTex2)
  destruct(zombieArmor2Geo)
  destruct(zombieArmor1Geo)
  destruct(zombieGeo)
  var pigZombieGeo = geometryGroup.getGeometry("geometry.pigzombie")
  let pigZombieModel = newZombieModel(pigZombieGeo)
  var pigZombieArmor1Geo = geometryGroup.getGeometry("geometry.humanoid.armor1")
  let pigZombieArmor1 = newZombieModel(pigZombieArmor1Geo)
  var pigZombieArmor2Geo = geometryGroup.getGeometry("geometry.humanoid.armor2")
  let pigZombieArmor2 = newZombieModel(pigZombieArmor2Geo)
  var pigZombieBabyGeo = geometryGroup.getGeometry("geometry.pigzombie.baby")
  let pigZombieBaby = newZombieModel(pigZombieBabyGeo)
  var pigZombieTex = textures.getTexture(ResourceLocation(path: "textures/entity/pig/pigzombie"), false)
  self.setRenderer(17, newHumanoidMobRenderer(self, pigZombieModel, pigZombieArmor1, pigZombieArmor2, pigZombieBaby, pigZombieTex, 0.5'f32))
  destruct(pigZombieTex)
  destruct(pigZombieBabyGeo)
  destruct(pigZombieArmor2Geo)
  destruct(pigZombieArmor1Geo)
  destruct(pigZombieGeo)
  var blazeGeo = geometryGroup.getGeometry("geometry.blaze")
  let blazeModel = newBlazeModel(blazeGeo)
  self.setRenderer(20, newBlazeRenderer(self, textures, blazeModel))
  destruct(blazeGeo)
  var ghastGeo = geometryGroup.getGeometry("geometry.ghast")
  let ghastModel = newGhastModel(ghastGeo)
  self.setRenderer(19, newGhastRenderer(self, textures, ghastModel))
  destruct(ghastGeo)
  self.setRenderer(24, newCreeperRenderer(self, textures, geometryGroup))
  var spiderGeo = geometryGroup.getGeometry("geometry.spider")
  let spiderModel = newSpiderModel(spiderGeo)
  self.setRenderer(22, newSpiderRenderer(self, spiderModel, textures))
  destruct(spiderGeo)
  var slimeGeo = geometryGroup.getGeometry("geometry.slime")
  let slimeModel = newSlimeModel(slimeGeo)
  var slimeArmorGeo = geometryGroup.getGeometry("geometry.slime.armor")
  let slimeArmorModel = newSlimeModel(slimeArmorGeo)
  self.setRenderer(25, newSlimeRenderer(self, textures, slimeModel, slimeArmorModel))
  destruct(slimeArmorGeo)
  destruct(slimeGeo)
  var lavaSlimeGeo = geometryGroup.getGeometry("geometry.lavaslime")
  let lavaSlimeModel = newLavaSlimeModel(lavaSlimeGeo)
  self.setRenderer(18, newLavaSlimeRenderer(self, textures, lavaSlimeModel))
  destruct(lavaSlimeGeo)
  var endermanGeo = geometryGroup.getGeometry("geometry.enderman")
  self.setRenderer(26, newEnderManRenderer(self, textures, endermanGeo, self.blockTessellator))
  destruct(endermanGeo)
  var wolfGeo = geometryGroup.getGeometry("geometry.wolf")
  self.setRenderer(11, newWolfRenderer(self, textures, wolfGeo))
  destruct(wolfGeo)
  var polarBearGeo = geometryGroup.getGeometry("geometry.polarbear")
  let polarBearModel = newPolarBearModel(polarBearGeo)
  self.setRenderer(13, newPolarBearRenderer(self, textures, polarBearModel, 0'f32))
  destruct(polarBearGeo)
  var ocelotGeo = geometryGroup.getGeometry("geometry.ocelot")
  self.setRenderer(49, newOcelotRenderer(self, textures, ocelotGeo))
  destruct(ocelotGeo)
  var batGeo = geometryGroup.getGeometry("geometry.bat")
  self.setRenderer(10, newBatRenderer(self, textures, batGeo))
  destruct(batGeo)
  self.setRenderer(2, newTntRenderer(self, textures, self.blockTessellator))
  self.setRenderer(27, newArrowRenderer(self, textures))
  let shulkerBulletModel = newShulkerBulletModel()
  self.setRenderer(28, newShulkerBulletRenderer(self, textures, shulkerBulletModel))
  self.setRenderer(29, newFishHookRenderer(self, textures))
  self.setRenderer(31, newItemSpriteRenderer(self, textures, Item.mEgg, false))
  self.setRenderer(32, newItemSpriteRenderer(self, textures, Item.mSnowBall, false))
  self.setRenderer(33, newItemSpriteRenderer(self, textures, Item.mEnderpearl, false))
  self.setRenderer(34, newThrownPotionRenderer(self, textures, Item.mSplash_potion))
  self.setRenderer(35, newThrownPotionRenderer(self, textures, Item.mLingering_potion))
  self.setRenderer(36, newPaintingRenderer(self, textures))
  self.setRenderer(37, newFallingBlockRenderer(self, textures, self.blockTessellator))
  self.setRenderer(38, newMinecartRenderer(self, textures, self.blockTessellator))
  self.setRenderer(39, newBoatRenderer(self, textures))
  var villagerGeo = geometryGroup.getGeometry("geometry.villager")
  self.setRenderer(14, newVillagerRenderer(self, textures, villagerGeo))
  destruct(villagerGeo)
  var guardianGeo = geometryGroup.getGeometry("geometry.guardian")
  self.setRenderer(62, newGuardianRenderer(self, textures, guardianGeo))
  destruct(guardianGeo)
  var silverfishGeo = geometryGroup.getGeometry("geometry.silverfish")
  let silverfishModel = newSilverfishModel(silverfishGeo)
  self.setRenderer(23, newSilverfishRenderer(self, textures, silverfishModel))
  destruct(silverfishGeo)
  var squidGeo = geometryGroup.getGeometry("geometry.squid")
  self.setRenderer(40, newSquidRenderer(self, textures, squidGeo, 0'f32))
  destruct(squidGeo)
  self.setRenderer(41, newFireballRenderer(self, textures, 2'f32, "textures/items/fireball"))
  self.setRenderer(42, newFireballRenderer(self, textures, 0.5'f32, "textures/items/fireball"))
  self.setRenderer(43, newFireballRenderer(self, textures, 2'f32, "textures/items/dragon_fireball"))
  var llamaSpitGeo = geometryGroup.getGeometry("geometry.llamaspit")
  let llamaSpitModel = newLlamaSpitModel(llamaSpitGeo)
  self.setRenderer(44, newLlamaSpitRenderer(self, llamaSpitModel, textures, 0.5'f32))
  destruct(llamaSpitGeo)
  var villagerZombieGeo1 = geometryGroup.getGeometry("geometry.zombie.villager")
  var villagerZombieGeo2 = geometryGroup.getGeometry("geometry.zombie.villager")
  var villagerZombieGeo3 = geometryGroup.getGeometry("geometry.zombie.villager")
  self.setRenderer(45, newVillagerZombieRenderer(self, textures, villagerZombieGeo1, villagerZombieGeo2, villagerZombieGeo3, 0.5'f32))
  destruct(villagerZombieGeo3)
  destruct(villagerZombieGeo2)
  destruct(villagerZombieGeo1)
  self.setRenderer(46, newExperienceOrbRenderer(self, textures, 0.3'f32))
  self.setRenderer(47, newLightningBoltRenderer(self, textures))
  var ironGolemGeo = geometryGroup.getGeometry("geometry.irongolem")
  self.setRenderer(48, newIronGolemRenderer(self, textures, ironGolemGeo, self.blockTessellator))
  destruct(ironGolemGeo)
  var snowGolemGeo = geometryGroup.getGeometry("geometry.snowgolem")
  self.setRenderer(50, newSnowGolemRenderer(self, textures, snowGolemGeo, self.blockTessellator))
  destruct(snowGolemGeo)
  var shulkerGeo = geometryGroup.getGeometry("geometry.shulker")
  self.setRenderer(51, newShulkerRenderer(self, textures, shulkerGeo, self.blockTessellator))
  destruct(shulkerGeo)
  self.setRenderer(52, newItemSpriteRenderer(self, textures, Item.mExperiencePotionItem, true))
  var horseGeo = geometryGroup.getGeometry("geometry.horse")
  let horseModel = newHorseModel(horseGeo)
  self.setRenderer(55, newHorseRenderer(self, horseModel, textures, 0.5'f32))
  destruct(horseGeo)
  var llamaGeo = geometryGroup.getGeometry("geometry.llama")
  let llamaModel = newLlamaModel(llamaGeo)
  self.setRenderer(56, newLlamaRenderer(self, textures, llamaModel, 0'f32))
  destruct(llamaGeo)
  var rabbitGeo = geometryGroup.getGeometry("geometry.rabbit")
  let rabbitModel = newRabbitModel(rabbitGeo)
  self.setRenderer(53, newRabbitRenderer(self, rabbitModel, textures, 0'f32))
  destruct(rabbitGeo)
  var witchGeo = geometryGroup.getGeometry("geometry.villager.witch")
  let witchModel = newWitchModel(witchGeo)
  var witchTex = textures.getTexture(ResourceLocation(path: "textures/entity/witch"), false)
  self.setRenderer(54, newWitchRenderer(self, witchModel, witchTex))
  destruct(witchTex)
  destruct(witchGeo)
  var guardianGeo2 = geometryGroup.getGeometry("geometry.guardian")
  self.setRenderer(62, newGuardianRenderer(self, textures, guardianGeo2))
  destruct(guardianGeo2)
  var dragonGeo = geometryGroup.getGeometry("geometry.dragon")
  self.setRenderer(12, newEnderDragonRenderer(self, textures, dragonGeo))
  destruct(dragonGeo)
  self.setRenderer(57, newTripodCameraRenderer(self, textures))
  self.setRenderer(59, newMapRenderer(self, textures, self.clientInstance.getFont()))
  self.setRenderer(65, newWitherBossRenderer(self, textures, geometryGroup))
  self.setRenderer(66, newWitherSkullRenderer(self, textures))
  let leashKnotModel = newLeashKnotModel()
  self.setRenderer(60, newLeashKnotRenderer(self, textures, leashKnotModel))
  self.setRenderer(61, newEmptyRenderer(self, textures))
  var huskGeo = geometryGroup.getGeometry("geometry.zombie.husk")
  let huskModel = newHuskModel(huskGeo)
  var huskArmor1Geo = geometryGroup.getGeometry("geometry.humanoid.armor1")
  let huskArmor1 = newZombieModel(huskArmor1Geo)
  var huskArmor2Geo = geometryGroup.getGeometry("geometry.humanoid.armor2")
  let huskArmor2 = newZombieModel(huskArmor2Geo)
  var huskTex = textures.getTexture(ResourceLocation(path: "textures/entity/zombie/husk"), false)
  self.setRenderer(68, newHumanoidMobRenderer(self, huskModel, huskArmor1, huskArmor2, huskTex, 0.5'f32))
  destruct(huskTex)
  destruct(huskArmor2Geo)
  destruct(huskArmor1Geo)
  destruct(huskGeo)
  var strayGeo = geometryGroup.getGeometry("geometry.skeleton.stray")
  let strayModel = newStrayModel(strayGeo, false, false)
  var strayArmor1Geo = geometryGroup.getGeometry("geometry.humanoid.armor1")
  let strayArmor1 = newStrayModel(strayArmor1Geo, true, false)
  var strayArmor2Geo = geometryGroup.getGeometry("geometry.humanoid.armor2")
  let strayArmor2 = newStrayModel(strayArmor2Geo, true, false)
  var strayOuterGeo = geometryGroup.getGeometry("geometry.stray.armor")
  let strayOuter = newStrayModel(strayOuterGeo, false, true)
  self.setRenderer(69, newStrayRenderer(self, textures, strayModel, strayArmor1, strayArmor2, strayOuter, 0.5'f32))
  destruct(strayOuterGeo)
  destruct(strayArmor2Geo)
  destruct(strayArmor1Geo)
  destruct(strayGeo)
  var witherSkeletonGeo = geometryGroup.getGeometry("geometry.skeleton.wither")
  let witherSkeleton = newSkeletonModel(witherSkeletonGeo, false)
  var witherArmor1Geo = geometryGroup.getGeometry("geometry.humanoid.armor1")
  let witherArmor1 = newSkeletonModel(witherArmor1Geo, true)
  var witherArmor2Geo = geometryGroup.getGeometry("geometry.humanoid.armor2")
  let witherArmor2 = newSkeletonModel(witherArmor2Geo, true)
  self.setRenderer(70, newSkeletonRenderer(self, textures, witherSkeleton, witherArmor1, witherArmor2, 0.5'f32))
  destruct(witherArmor2Geo)
  destruct(witherArmor1Geo)
  destruct(witherSkeletonGeo)
  var npcGeo = geometryGroup.getGeometry("geometry.npc")
  self.setRenderer(63, newNpcRenderer(self, textures, npcGeo, 0'f32))
  destruct(npcGeo)
  self.setRenderer(71, newItemSpriteRenderer(self, textures, Item.mEnderEye, false))
  self.setRenderer(72, newEnderCrystalRenderer(self, textures))
  self.setRenderer(73, newEndermiteRenderer(self, textures))
  self.setRenderer(75, newEvocationFangRenderer(self, textures))
  var evokerGeo = geometryGroup.getGeometry("geometry.evoker")
  let evokerModel = newEvocationIllagerModel(evokerGeo)
  self.setRenderer(74, newEvocationIllagerRenderer(self, textures, evokerModel))
  destruct(evokerGeo)
  var vexGeo = geometryGroup.getGeometry("geometry.vex")
  let vexModel = newVexModel(vexGeo)
  self.setRenderer(76, newVexRenderer(self, textures, vexModel))
  destruct(vexGeo)
  var agentGeo = geometryGroup.getGeometry("geometry.agent")
  self.setRenderer(64, newAgentRenderer(self, textures, agentGeo, self.blockTessellator))
  destruct(agentGeo)
  var vindicatorGeo = geometryGroup.getGeometry("geometry.vindicator")
  let vindicatorModel = newVindicationIllagerModel(vindicatorGeo)
  var vindicatorArmor1Geo = geometryGroup.getGeometry("geometry.humanoid.armor1")
  let vindicatorArmor1 = newVindicationIllagerModel(vindicatorArmor1Geo)
  var vindicatorArmor2Geo = geometryGroup.getGeometry("geometry.humanoid.armor2")
  let vindicatorArmor2 = newVindicationIllagerModel(vindicatorArmor2Geo)
  self.setRenderer(77, newVindicationIllagerRenderer(self, textures, vindicatorModel, vindicatorArmor1, vindicatorArmor2))
  destruct(vindicatorArmor2Geo)
  destruct(vindicatorArmor1Geo)
  destruct(vindicatorGeo)
  self.itemInHandRenderer.onActiveResourcePacksChanged()

proc createInstance(T: typedesc[EntityRenderDispatcher], game: MinecraftGame, client: ClientInstance) {.impl: "entityrenderdispatcher_createInstance".} =
  let dispatcher = newEntityRenderDispatcher(game, client)
  let old = EntityRenderDispatcher.instance
  EntityRenderDispatcher.instance = dispatcher
  if old != nil:
    old.destruct()

proc getInstance(T: typedesc[EntityRenderDispatcher]): EntityRenderDispatcher {.impl: "entityrenderdispatcher_getInstance".} =
  EntityRenderDispatcher.instance

proc destroyInstance(T: typedesc[EntityRenderDispatcher]) {.impl: "entityrenderdispatcher_destroyInstance".} =
  let old = EntityRenderDispatcher.instance
  EntityRenderDispatcher.instance = nil
  if old != nil:
    old.destruct()

proc getOffset(T: typedesc[EntityRenderDispatcher]): Vec3 {.impl: "entityrenderdispatcher_getOffset".} =
  EntityRenderDispatcher.offset

proc setCameraTargetPos(T: typedesc[EntityRenderDispatcher], pos: Vec3) {.impl: "entityrenderdispatcher_setCameraTargetPos".} =
  EntityRenderDispatcher.offset = pos

proc setCameraPos(T: typedesc[EntityRenderDispatcher], pos: Vec3) {.impl: "entityrenderdispatcher_setCameraPos".} =
  EntityRenderDispatcher.cameraPos = pos

proc construct(self: EntityRenderDispatcher, game: MinecraftGame, client: ClientInstance) {.impl: "entityrenderdispatcher_construct".} =
  construct(AppPlatformListener(self))
  self.minecraftGame = game
  self.clientInstance = client
  self.blockTessellator = newBlockTessellator(Tessellator.instance, nil)
  self.itemInHandRenderer = newItemInHandRenderer(game, client, self.blockTessellator)

proc updateEntityRenderers(self: EntityRenderDispatcher) {.impl: "entityrenderdispatcher_updateEntityRenderers".} =
  self.blockTessellator.clearBlockCache()
  let geometryGroup = self.minecraftGame.getGeometryGroup()
  let skinGeometryGroup = self.minecraftGame.getSkinGeometryGroup()
  let textures = self.minecraftGame.getTextures()
  self.buildRenderers(textures, geometryGroup, skinGeometryGroup)

proc destruct(self: EntityRenderDispatcher) {.impl: "entityrenderdispatcher_destruct".} =
  for i in countdown(77, 0):
    let r = self.renderers[i]
    if r != nil:
      r.destruct()
    self.renderers[i] = nil
  if self.itemInHandRenderer != nil:
    self.itemInHandRenderer.destruct()
  self.itemInHandRenderer = nil
  if self.blockTessellator != nil:
    self.blockTessellator.destruct()
  self.blockTessellator = nil
  AppPlatformListener_destruct(self)

proc prepare(self: EntityRenderDispatcher, level: Level, font: Font, options: Options, partialTicks: float32) {.impl: "entityrenderdispatcher_prepare".} =
  self.level = level
  self.options = options
  self.font = font
  let levelRendererPlayer = self.clientInstance.getLevelRenderer().getLevelRendererPlayer()
  self.cameraRot = levelRendererPlayer.getEntityDispatcherRotation(self.clientInstance.getCameraEntity(), partialTicks)

proc render(self: EntityRenderDispatcher, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "entityrenderdispatcher_render".} =
  var id = entity.unkf4
  if id == 1:
    id = entity.queryEntityRenderer()
  let renderer = self.renderers[id]
  if renderer != nil and not entity.isRemoved():
    if self.clientInstance.isVRClient() and not self.clientInstance.isLivingroomMode() and
        not self.clientInstance.isVRTransitioning():
      let maxDist = renderer.unk54
      if not (0'f32 >= maxDist) and not (pos.z * pos.z + pos.x * pos.x + pos.y * pos.y >= maxDist * maxDist):
        return
    renderer.render(entity, pos, yaw, partialTicks)
    renderer.renderLeash(entity, pos, yaw, partialTicks)
    renderer.renderTrading(entity, partialTicks, pos, 0'f32)

proc getRenderer(self: EntityRenderDispatcher, entity: Entity): EntityRenderer {.impl: "entityrenderdispatcher_getRenderer".} =
  var id = entity.unkf4
  if id == 1:
    id = entity.queryEntityRenderer()
  self.renderers[id]

proc render(self: EntityRenderDispatcher, entity: Entity, partialTicks: float32) {.impl: "entityrenderdispatcher_renderV2".} =
  let ridingPos = entity.getInterpolatedRidingPosition(partialTicks)
  let rot = entity.getInterpolatedRotation(partialTicks)
  entity.unk9c = ridingPos
  let pos = Vec3(
    x: ridingPos.x - EntityRenderDispatcher.offset.x,
    y: ridingPos.y - EntityRenderDispatcher.offset.y,
    z: ridingPos.z - EntityRenderDispatcher.offset.z)
  self.render(entity, pos, rot.y, partialTicks)

proc renderDebug(self: EntityRenderDispatcher, entity: Entity) {.impl: "entityrenderdispatcher_renderDebug".} =
  var id = entity.unkf4
  if id == 1:
    id = entity.queryEntityRenderer()
  let renderer = self.renderers[id]
  if renderer != nil:
    renderer.renderDebug(entity, self.options)

proc getRenderer(self: EntityRenderDispatcher, id: EntityRendererId): EntityRenderer {.impl: "entityrenderdispatcher_getRendererV2".} =
  self.renderers[ord(id)]

proc setLevel(self: EntityRenderDispatcher, level: Level) {.impl: "entityrenderdispatcher_setLevel".} =
  self.level = level

proc getFont(self: EntityRenderDispatcher): Font {.impl: "entityrenderdispatcher_getFont".} =
  self.font

proc onAppSuspended(self: EntityRenderDispatcher) {.impl: "entityrenderdispatcher_onAppSuspended".} =
  self.blockTessellator.clearBlockCache()

proc getItemInHandRenderer(self: EntityRenderDispatcher): ItemInHandRenderer {.impl: "entityrenderdispatcher_getItemInHandRenderer".} =
  self.itemInHandRenderer

proc getCameraRot(self: EntityRenderDispatcher): Vec2 {.impl: "entityrenderdispatcher_getCameraRot".} =
  self.cameraRot

proc getMinecraftGame(self: EntityRenderDispatcher): MinecraftGame {.impl: "entityrenderdispatcher_getMinecraftGame".} =
  self.minecraftGame

proc getClientInstance(self: EntityRenderDispatcher): ClientInstance {.impl: "entityrenderdispatcher_getClientInstance".} =
  self.clientInstance

proc getCameraPos(T: typedesc[EntityRenderDispatcher]): Vec3 {.impl: "entityrenderdispatcher_getCameraPos".} =
  EntityRenderDispatcher.cameraPos
