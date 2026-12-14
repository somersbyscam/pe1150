import gamemath
import api
import gfx/level/gfxleveltypes
from gfx/models/gfxmodelstypes import glmRotate
from gfx/entity/gfxentitytypes import nextGaussian

method levelEvent*(self: LevelRendererPlayerListener, event: LevelEvent, pos: Vec3, data: int32) =
  self.owner.levelEvent(event, pos, data)

method levelSoundEvent*(self: LevelRendererPlayerListener, sound: LevelSoundEvent, pos: Vec3, data: int32, entityType: EntityType, isBabyMob: bool, isGlobal: bool) =
  self.owner.levelSoundEvent(sound, pos, data, entityType, isBabyMob, isGlobal)

method makeLevelListener*(self: LevelRendererPlayer): LevelListener {.raises: [].} =
  LevelRendererPlayerListener(owner: self)

proc ticksF(self: LevelRendererPlayer): float32 =
  float32(cast[uint64](self.playerLevelRenderer.ticks))

proc sinTable(x: float32): float32 =
  Math.mSin[ftoi(x) and 0xffff]

proc soundRange(volume: float32): float32 =
  if 1.0'f32 < volume: volume * 16.0'f32 else: 16.0'f32

proc playInRange(self: LevelRendererPlayer, name: string, pos: Vec3, volume: float32, pitch: float32, range: float32) =
  let c = self.cameraPos
  if not ((pos.z - c.z) * (pos.z - c.z) + (pos.x - c.x) * (pos.x - c.x) + (pos.y - c.y) * (pos.y - c.y) >= range * range):
    self.soundPlayer.play(name, pos, volume, pitch)

proc construct(self: LevelRendererPlayer, client: ClientInstance, options: Options, level: Level, levelRenderer: LevelRenderer, localPlayer: LocalPlayer, soundPlayer: SoundPlayer, atlas: TextureAtlas, holographicPlatform: HolographicPlatform, soundMapping: SoundMapping) {.impl: "levelrendererplayer_construct".} =
  construct(LevelRendererCamera(self), levelRenderer, localPlayer.getRegion())
  self.comfortRenderAdj = Vec3()
  self.vrComfortMove = VrComfortMove(unk0: 3, enabled: true)
  self.destroyingBlocks = initHashMap[BlockPos, BlockDestructInfo](10)
  self.lastDestroyTime = 0.0
  self.fovModifier = 1.0'f32
  self.fovModifierO = 1.0'f32
  self.fovOffset = 0.0'f32
  self.fovOffsetO = 0.0'f32
  self.cameraDistTarget = 4.0'f32
  self.cameraDistTargetO = 4.0'f32
  self.fixedYaw = 0.0'f32
  self.fixedYawO = 0.0'f32
  self.fixedPitch = 0.0'f32
  self.fixedPitchO = 0.0'f32
  self.roll = 0.0'f32
  self.rollO = 0.0'f32
  self.cameraDist = 0.0'f32
  let common = MceRenderMaterialGroup.common
  self.overlayMaterials[0] = newMceMaterialPtr(common, "selection_overlay")
  self.overlayMaterials[1] = newMceMaterialPtr(common, "selection_overlay_opaque")
  self.overlayMaterials[2] = newMceMaterialPtr(common, "selection_overlay_double_sided")
  self.overlayMaterials[3] = newMceMaterialPtr(common, "cracks_overlay")
  self.overlayMaterials[4] = newMceMaterialPtr(common, "cracks_overlay_alpha_test")
  self.overlayMaterials[5] = newMceMaterialPtr(common, "cracks_overlay_tile_entity")
  self.soundMapping = soundMapping
  self.deferredSounds = @[]
  self.destroyTexture = TextureAtlasItem()
  self.client = client
  self.localPlayer = localPlayer
  self.playerLevelRenderer = levelRenderer
  self.soundPlayer = soundPlayer
  self.playerLevel = level
  self.holographicPlatform = holographicPlatform
  self.easing = nil
  let old = self.weatherRenderer
  self.weatherRenderer = newWeatherRenderer(localPlayer, options, levelRenderer.textures, levelRenderer)
  if old != nil:
    old.destruct()
  self.reinit(atlas)
  self.easing = Easing.getEasingFunc(EasingType(5))

proc reinit(self: LevelRendererPlayer, atlas: TextureAtlas) {.impl: "levelrendererplayer_reinit".} =
  self.destroyTexture = atlas.getTextureItem("destroy")

proc destruct(self: LevelRendererPlayer) {.impl: "levelrendererplayer_destruct".} =
  self.easing = nil
  self.destroyTexture = TextureAtlasItem()
  self.deferredSounds = @[]
  for i in countdown(5, 0):
    if self.overlayMaterials[i] != nil:
      self.overlayMaterials[i].destruct()
  self.destroyingBlocks.clear()
  LevelRendererCamera_destruct(self)

proc tick(self: LevelRendererPlayer) {.impl: "levelrendererplayer_tick".} =
  LevelRendererCamera_tick(self)
  self.fovOffsetO = self.fovOffset
  self.cameraDistTargetO = self.cameraDistTarget
  self.fixedYawO = self.fixedYaw
  self.fixedPitchO = self.fixedPitch
  self.rollO = self.roll
  let camera = self.client.getCameraEntity()
  if camera == Entity(self.localPlayer):
    self.fovModifierO = self.fovModifier
    self.fovModifier = (self.localPlayer.getFieldOfViewModifier() - self.fovModifier) * 0.5'f32 + self.fovModifier
  let target = self.client.getCameraTargetEntity()
  let velocity = target.velocity
  let pos = target.pos
  self.vrComfortMove.tick(velocity, pos, self.localPlayer.isFlying())

proc tickFov(self: LevelRendererPlayer) {.impl: "levelrendererplayer_tickFov".} =
  if self.client.getCameraEntity() == Entity(self.localPlayer):
    self.fovModifierO = self.fovModifier
    self.fovModifier = (self.localPlayer.getFieldOfViewModifier() - self.fovModifier) * 0.5'f32 + self.fovModifier

proc tickRain(self: LevelRendererPlayer) {.impl: "levelrendererplayer_tickRain".} =
  LevelRendererCamera_tickRain(self)
  if 0 < self.rainSoundCount:
    let region = self.region
    let roll = region.getLevel2().getRandom().genrand_int32()
    let n = self.unk1b4
    self.unk1b4 = n +% 1
    if int32(roll mod 3) < n:
      self.unk1b4 = 0
      let top = region.getTopRainBlockPos(initBlockPos(self.cameraPos))
      let dy = float32(top.y) - self.cameraPos.y
      let rain = region.getDimension2().getWeather().getRainLevel(1.0'f32)
      let amount = (float32(self.rainSoundCount) * rain) / float32(self.rainCount)
      let p = self.rainPos
      if not (dy > 0.0'f32) or not (p.y > self.cameraPos.y + 1.0'f32):
        let volume = 0.2'f32 * amount
        let range = if 1.0'f32 < volume: amount * 3.2'f32 else: 16.0'f32
        self.playInRange("ambient.weather.rain", p, volume, 1.0'f32, range)
      else:
        var k = 0.1'f32
        if 0.0'f32 <= dy * 0.1'f32:

          if not (dy * 0.1'f32 > 1.0'f32):
            k = dy * -0.008'f32 + 0.1'f32
          else:
            k = 0.02'f32
        let volume = k * amount
        self.playInRange("ambient.weather.rain", p, volume, 0.5'f32, soundRange(volume))

proc playSound(self: LevelRendererPlayer, name: string, pos: Vec3, volume: float32, pitch: float32) {.impl: "levelrendererplayer_playSound".} =
  self.playInRange(name, pos, volume, pitch, soundRange(volume))

proc preRenderUpdate(self: LevelRendererPlayer, context: var RenderGraphContext, params: var LevelRenderPreRenderUpdateParameters) {.impl: "levelrendererplayer_preRenderUpdate".} =
  self.computeCameraPos(context, params)
  if context.camera != nil:
    let direction = context.camera[].getForward()
    self.cameraForward = Vec3(x: -direction.x, y: -direction.y, z: -direction.z)
  LevelRendererCamera_preRenderUpdate(self, context, params)
  for sound in self.deferredSounds:
    self.playInRange(sound.name, sound.position, sound.unk10, sound.unk14, soundRange(sound.unk10))
  self.deferredSounds.setLen(0)

proc computeCameraPos(self: LevelRendererPlayer, context: var RenderGraphContext, params: var LevelRenderPreRenderUpdateParameters) {.impl: "levelrendererplayer_computeCameraPos".} =
  let entity = self.client.getCameraEntity()
  let a = context.uiScreenContext.unkc
  var alpha = a
  if entity.getRide() != nil and entity.getLevel().isClientSide():
    alpha = 1.0'f32
  var cameraPos: Vec3
  var target: Vec3
  if self.client.isRealityFullVRMode():
    cameraPos = self.client.getHoloInput().getTransformTranslation(TransformSpace(0x10), TransformSpace(1), TransformSpace(0xe))
    let ip = entity.getInterpolatedPosition(alpha)
    let jump = if entity.getRide() == nil: self.client.getOptions().getVRLinearJump() else: false
    target = self.vrComfortMove.getRenderPosition(a, ip, self.client.getOptions().getVRLinearMotion(), jump)
    self.comfortRenderAdj = Vec3(x: target.x - ip.x, y: target.y - ip.y, z: target.z - ip.z)
  else:
    cameraPos = self.getCameraPosFromEntity(entity, a)
    let ip = entity.getInterpolatedPosition(alpha)
    target = Vec3(x: ip.x, y: ip.y + entity.getCameraOffset(), z: ip.z)
    self.comfortRenderAdj = Vec3()
  params.cameraPos = cameraPos
  params.cameraTargetPos = target
  context.camera[].setWorldSpacePosition(target)

proc blockCanHaveCracksOverlay(self: LevelRendererPlayer, blk: Block): bool {.impl: "levelrendererplayer_blockCanHaveCracksOverlay".} =
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  let layer = int32(blk.getRenderLayer())
  var candidate = false
  if graphics != nil and layer != 4:
    if int32(graphics.getBlockShape()) == -1:
      candidate = false
    else:
      candidate = int32(graphics.getBlockShape()) != 0x16
  let pos = self.playerLevel.getHitResult().blockPos
  if candidate:
    let player = self.localPlayer
    result = player.getRegion().checkBlockDestroyPermissions(player, pos, player.getSelectedItem(), false)
  if not self.localPlayer.isWorldBuilder():
    if blk.getMaterial().isType(MaterialType(0x21)):
      result = false

proc blockCanHaveHighlightOverlay(self: LevelRendererPlayer, blk: Block): bool {.impl: "levelrendererplayer_blockCanHaveHighlightOverlay".} =
  let hit = self.playerLevel.getHitResult()
  let region = self.localPlayer.getRegion()
  if int32(blk.getRenderLayer()) == 4:
    return false
  if (cast[uint32](int32(ord(hit.kind))) and 0xfffffffe'u32) == 2:
    return false
  if blk.isInteractiveBlock():
    return true
  let player = self.localPlayer
  if region.checkBlockPermissions(player, hit.blockPos, hit.face, player.getSelectedItem(), false):
    return true
  region.checkBlockDestroyPermissions(player, hit.blockPos, player.getSelectedItem(), false)

proc renderHitSelect(self: LevelRendererPlayer, region: BlockSource, pos: BlockPos, a: float32, a3: bool, a4: bool) {.impl: "levelrendererplayer_renderHitSelect".} =
  let fb = region.getBlockAndData(pos)
  let blk = Block.mBlocks[fb.id.value]
  if self.blockCanHaveHighlightOverlay(blk):
    ShaderColor.currentShaderColor.setColor(Color(r: 0.65'f32, g: 0.65'f32, b: 0.65'f32, a: 1.0'f32))
    self.renderBlockOverlay(region, blk, pos, a4)
    let blockEntity = region.getBlockEntity(pos)
    if blockEntity != nil:
      BlockEntityRenderDispatcher.getInstance()[].render(region, blockEntity, fb.data, false, a, self.overlayMaterials[0],
        MceTexturePtr.NONE, 0)
    if a3:
      var second = BlockPos()
      if blk.getSecondPart(region, pos, second):
        self.renderHitSelect(region, second, a, false, a4)

proc chunkOrigin(pos: BlockPos): BlockPos =
  BlockPos(x: pos.x and cast[int32](0xfffffff0'u32), y: pos.y and 0xfff0, z: pos.z and cast[int32](0xfffffff0'u32))

proc renderBlockOverlay(self: LevelRendererPlayer, region: BlockSource, blk: Block, pos: BlockPos, a3: bool) {.impl: "levelrendererplayer_renderBlockOverlay".} =
  let t = Tessellator.instance
  t.begin(0)
  t.noColor()
  var target = blk
  if target == nil:
    target = Block.mStone
  let renderer = self.playerLevelRenderer.getBlockRenderer()
  renderer.resetCache(chunkOrigin(pos), region)
  renderer.setRenderLayer(int32(target.getRenderLayer()))
  t.setOffset(Vec3(x: -self.cameraTargetPos.x, y: -self.cameraTargetPos.y, z: -self.cameraTargetPos.z))
  let data = region.getData(pos)
  discard renderer.tessellateInWorld(target, pos, data, false)
  let layer = target.getRenderLayer(region, pos)
  t.draw(self.chooseOverlayMaterial(a3, layer)[], self.playerLevelRenderer.texturePtrs[0])
  t.setOffset(Vec3())

proc renderVRHitFlash(self: LevelRendererPlayer, a0: float32) {.impl: "levelrendererplayer_renderVRHitFlash".} =
  let target = self.client.getCameraTargetEntity()
  if target.hasCategory(EntityCategory(2)):
    let mob = Mob(target)
    var f: float32
    if mob.getHealth() < 1:
      f = 1.0'f32
    else:
      if mob.hurtDuration < 1:
        return
      if mob.hurtTime < 1:
        return
      f = (float32(mob.hurtTime) - a0) / float32(mob.hurtDuration)
    let v = -2.0'f32 * f + 3.0'f32
    self.client.getHolosceneRenderer().renderRedHitEffect(v * f * f)

proc chooseOverlayMaterial(self: LevelRendererPlayer, a0: bool, layer: BlockRenderLayer): ptr MceMaterialPtr {.impl: "levelrendererplayer_chooseOverlayMaterial".} =
  let l = cast[uint32](int32(layer))
  if l == 5 and not a0:
    return addr self.overlayMaterials[1]
  if l < 9:
    if ((0x98'u32 shr (l and 0x1f)) and 1) != 0:
      return addr self.overlayMaterials[1]
    if ((0x41'u32 shr (l and 0x1f)) and 1) != 0:
      return addr self.overlayMaterials[2]
    if ((0x120'u32 shr (l and 0x1f)) and 1) != 0:
      return if a0: addr self.overlayMaterials[2] else: addr self.overlayMaterials[1]
  addr self.overlayMaterials[0]

proc clearDestroyProgress(self: LevelRendererPlayer) {.impl: "levelrendererplayer_clearDestroyProgress".} =
  self.destroyingBlocks.clear()

proc updateDestroyProgress(self: LevelRendererPlayer) {.impl: "levelrendererplayer_updateDestroyProgress".} =
  let now = getTimeS()
  var id = self.destroyingBlocks.firstNode()
  if id != 0:
    let dt = float32(now - self.lastDestroyTime) * 20.0'f32
    while id != 0:
      let info = addr self.destroyingBlocks.nodeVal(id)
      let progress = info.rate * dt + info.progress
      info.progress = progress
      if 1.0'f32 <= progress:
        id = self.destroyingBlocks.delNode(id)
      else:
        id = self.destroyingBlocks.nextNode(id)
  self.lastDestroyTime = getTimeS()

proc addDestroyBlock(self: LevelRendererPlayer, pos: BlockPos, progress: float32) {.impl: "levelrendererplayer_addDestroyBlock".} =
  self.destroyingBlocks.emplace(pos, BlockDestructInfo(rate: progress, progress: 0.0'f32))

proc removeDestroyBlock(self: LevelRendererPlayer, pos: BlockPos) {.impl: "levelrendererplayer_removeDestroyBlock".} =
  self.destroyingBlocks.del(pos)

proc renderBlockEntities(self: LevelRendererPlayer, a0: bool, a1: float32) {.impl: "levelrendererplayer_renderBlockEntities".} =
  LevelRendererCamera_renderBlockEntities(self, a0, a1)

proc renderNameTags(self: LevelRendererPlayer, a0: float32) {.impl: "levelrendererplayer_renderNameTags".} =
  for id, entity in self.entityQueue:
    if entity.isInvisible():
      continue
    if not entity.getStatusFlag(EntityFlags(0xf)):
      if not entity.canShowNameTag():
        continue
      if self.playerLevel.getHitResult().entity != entity:
        continue
    let renderer = EntityRenderDispatcher.getInstance().getRenderer(EntityRendererId(entity.unkf4))
    if renderer == nil:
      continue
    if entity.getFormattedNameTag().len == 0:
      continue
    if entity.riders.len != 0:
      continue
    renderer.renderText(entity, entity.getFormattedNameTag(), a0, 0.0'f32)

proc renderEntities(self: LevelRendererPlayer, a0: float32) {.impl: "levelrendererplayer_renderEntities".} =
  LevelRendererCamera_renderEntities(self, a0)

proc renderCracks(self: LevelRendererPlayer, a0: float32) {.impl: "levelrendererplayer_renderCracks".} =
  var id = self.destroyingBlocks.firstNode()
  while id != 0:
    let progress = self.destroyingBlocks.nodeVal(id).progress
    if not (0.0'f32 >= progress):
      let pos = self.destroyingBlocks.nodeKey(id)
      let region = self.region
      let fb = region.getBlockAndData(pos)
      let blk = Block.mBlocks[fb.id.value]
      if not self.blockCanHaveCracksOverlay(blk):
        let blockEntity = region.getBlockEntity(pos)
        if blockEntity != nil:
          let crack = blockEntity.getCrackEntity(region, pos)
          let stage = ftoi(progress * 10.0'f32)
          BlockEntityRenderDispatcher.getInstance()[].render(region, crack, fb.data, false, a0, self.overlayMaterials[5],
            self.playerLevelRenderer.destroyTextures[stage], stage +% 1)
      else:
        self.renderCracksOverlay(region, blk, pos, progress)
        var second = BlockPos()
        if blk.getSecondPart(region, pos, second):
          self.renderCracksOverlay(region, region.getBlock(second), second, progress)
    id = self.destroyingBlocks.nextNode(id)

proc renderCracksOverlay(self: LevelRendererPlayer, region: BlockSource, blk: Block, pos: BlockPos, a3: float32) {.impl: "levelrendererplayer_renderCracksOverlay".} =
  let t = Tessellator.instance
  t.begin(0)
  t.noColor()
  let stage = a3 * 10.0'f32
  let renderer = self.playerLevelRenderer.getBlockRenderer()
  renderer.resetCache(chunkOrigin(pos), self.localPlayer.getRegion())
  t.setOffset(Vec3(x: -self.cameraTargetPos.x, y: -self.cameraTargetPos.y, z: -self.cameraTargetPos.z))
  let uv = BlockGraphics.chooseRandomTexture(pos.randomFloat(), self.destroyTexture.uvs[ftoi(stage)])
  let data = region.getData(pos)
  renderer.tessellateInWorld(blk, pos, data, uv)
  t.setOffset(Vec3())
  var material = self.overlayMaterials[3]
  if int32(blk.getRenderLayer()) != 3:
    if int32(blk.getRenderLayer()) != 7:
      material = self.overlayMaterials[4]
  t.draw(material, self.playerLevelRenderer.texturePtrs[0])

proc renderHolographicCursor(self: LevelRendererPlayer, a0: float32) {.impl: "levelrendererplayer_renderHolographicCursor".} =
  let cursors = self.holographicPlatform.cursorWorldParams
  for cursor in cursors:
    self.client.getHolosceneRenderer().renderInWorldHoloCursor(cursor)
  self.holographicPlatform.cursorWorldParams.setLen(0)

proc getNightVisionScale(T: typedesc[LevelRendererPlayer], mob: Mob, a: float32): float32 {.impl: "levelrendererplayer_getNightVisionScale".} =
  let effect = mob.getEffect(MobEffect.NIGHT_VISION)
  if effect != nil:
    let duration = effect[].getDuration()
    if duration < 0xc9:
      result = sinTable((float32(duration) - a) * 0.2'f32 * Math.PI * Math.mSinScale) * 0.3'f32 + 0.7'f32
    else:
      result = 1.0'f32

proc getForceFog(self: LevelRendererPlayer, entity: Entity): bool {.impl: "levelrendererplayer_getForceFog".} =
  var force = true
  if not self.underLiquid:
    if not entity.hasCategory(EntityCategory(2)):
      force = false
    else:
      force = Mob(entity).hasEffect(MobEffect.BLINDNESS)
  let region = entity.getRegion()
  let foggy = 0.05'f32 < region.getDimension2().getWeather().getFogLevel()
  let natural = region.getDimension2().isNaturalDimension()
  foggy or force or not natural

proc setupFog(self: LevelRendererPlayer, context: var RenderGraphContext, a1: float32) {.impl: "levelrendererplayer_setupFog".} =
  let old = self.fogControl[0]
  let a = context.uiScreenContext.unkc
  LevelRendererCamera_setupFog(self, context, a1)
  let entity = self.client.getCameraEntity()
  if self.underWater:
    var level = 0'i32
    if entity.hasCategory(EntityCategory(2)):
      let maxLevel = Enchant.mEnchants[6].getMaxLevel()
      let best = EnchantUtils.getBestEnchantLevel(6, Mob(entity), EquipmentFilter(3))
      level = 0
      if -1 < best:
        level = best
      if maxLevel < best:
        level = maxLevel
      if Mob(entity).hasEffect(MobEffect.WATER_BREATHING) and level < 2:
        level = 2
    let k = float32(level) * 0.15'f32
    self.fogStartScale = self.getFogStartDistance() * k + self.fogStartScale
    let fogEnd = self.getFogEndDistance()
    let inv = 1.0'f32 - self.fogColor.a
    self.fogStartScale = inv * self.fogStartScale
    self.fogEndScale = (k * fogEnd + self.fogEndScale) * inv
  if entity.hasCategory(EntityCategory(2)):
    let mob = Mob(entity)
    let y = entity.pos.y
    let yPrev = entity.posPrev.y
    let scale = self.dimension.getClearColorScale()
    if mob.hasEffect(MobEffect.BLINDNESS):
      let duration = mob.getEffect(MobEffect.BLINDNESS)[].getDuration()
      var v: float32
      var darken = true
      if duration < 0x14:
        let t = float32(duration) * -0.05'f32 + 1.0'f32
        v = ((y - yPrev) * a + yPrev) * scale * t
        let fogEnd = (self.renderDistance + -5.0'f32) * t + 5.0'f32
        self.fogStartScale = 0.25'f32 * fogEnd
        self.fogEndScale = fogEnd
        if 1.0'f32 <= v:
          darken = false
      else:
        self.fogStartScale = 1.25'f32
        self.fogEndScale = 5.0'f32
        v = 0.0'f32
      if darken:

        var c = maxss(0.0'f32, v)
        c = c * c
        self.fogColor.r = self.fogColor.r * c
        self.fogColor.g = self.fogColor.g * c
        self.fogColor.b = c * self.fogColor.b
    if mob.hasEffect(MobEffect.NIGHT_VISION):
      var nv = LevelRendererPlayer.getNightVisionScale(mob, a)
      let r = self.fogColor.r
      let g = self.fogColor.g
      let b = self.fogColor.b
      var peak = maxss(b, r)
      peak = maxss(peak, g)
      if self.underWater:
        nv = nv * 0.35'f32
      let f = (1.0'f32 / peak) * nv + (1.0'f32 - nv)
      self.fogColor.r = f * r
      self.fogColor.g = f * g
      self.fogColor.b = f * b
      self.fogColor.a = f * self.fogColor.a
      if int32(self.dimension.getId()) == 2:
        let luma = (0.0722'f32 * self.fogColor.b + 0.2126'f32 * self.fogColor.r + 0.7152'f32 * self.fogColor.g) * 0.24499999'f32
        let ng = self.fogColor.g * 0.3'f32
        let nb = self.fogColor.b * 0.3'f32
        let na = 0.7'f32 + 0.3'f32 * self.fogColor.a
        self.fogColor.r = self.fogColor.r * 0.3'f32 + luma
        self.fogColor.g = ng + luma
        self.fogColor.b = nb + luma
        self.fogColor.a = na
  let unit = 1.0'f32 / self.renderDistance
  let start = self.fogStartScale * unit
  self.fogControl[0] = start
  self.fogControl[1] = unit * self.fogEndScale
  self.unk32c = 1.1920929e-07'f32 < abs(old - start)
  self.fogDistance = self.fogEndScale

proc getCurrentCameraDist(self: LevelRendererPlayer): float32 {.impl: "levelrendererplayer_getCurrentCameraDist".} =
  self.cameraDist

proc getFov(self: LevelRendererPlayer, a0: float32, a1: bool): float32 {.impl: "levelrendererplayer_getFov".} =
  var fov: float32
  if a1:
    let option = Options.mOptions[OptionID.fieldOfView]
    var value = option.getFloat()
    let hi = option.getFloatMax()
    let lo = option.getFloatMin()
    let over = hi < value
    value = maxss(value, lo)
    fov = ((self.fovModifier - self.fovModifierO) * a0 + self.fovModifierO) * (if over: hi else: value)
  else:
    fov = 70.0'f32
  if self.underWater:
    fov = fov * cast[float32](0x3f5b6db7'u32)
  let entity = self.client.getCameraEntity()
  if entity.hasCategory(EntityCategory(1)) and Mob(entity).getHealth() < 1:
    fov = fov / (-1000.0'f32 / (500.0'f32 + a0 + float32(Mob(entity).deathTime)) + 3.0'f32)
  let value = (self.fovOffset - self.fovOffsetO) * a0 + fov + self.fovOffsetO
  var clamped = value

  if not (value > 30.0'f32):
    clamped = 30.0'f32
  if 130.0'f32 < value: 130.0'f32 else: clamped

proc bobHurt(self: LevelRendererPlayer, matrix: var Matrix, a1: float32) {.impl: "levelrendererplayer_bobHurt".} =
  if self.client.getCameraTargetEntity().hasCategory(EntityCategory(1)):
    let mob = Mob(self.client.getCameraTargetEntity())
    let hurtTime = mob.hurtTime
    if mob.getHealth() < 1:
      glmRotate(matrix, -8000.0'f32 / (200.0'f32 + a1 + float32(mob.deathTime)) + 40.0'f32, 0.0'f32, 0.0'f32, 1.0'f32)
    if 0 < mob.hurtTime:
      var f = (float32(hurtTime) - a1) / float32(mob.hurtDuration)
      f = f * f
      let s = sinTable(Math.mSinScale * Math.PI * f * f)
      let dir = mob.hurtDir
      glmRotate(matrix, -dir, 0.0'f32, 1.0'f32, 0.0'f32)
      glmRotate(matrix, s * -14.0'f32, 0.0'f32, 0.0'f32, 1.0'f32)
      glmRotate(matrix, dir, 0.0'f32, 1.0'f32, 0.0'f32)

proc bobView(self: LevelRendererPlayer, matrix: var Matrix, a1: float32) {.impl: "levelrendererplayer_bobView".} =
  if self.client.getCameraEntity().hasCategory(EntityCategory(1)):
    let player = Player(self.client.getCameraEntity())
    var geometry = self.client.getSkinGeometryGroup().getGeometry(player.getSkin().getGeometryName())
    if geometry.geometry == nil or (cast[uint32](geometry.geometry.skinAdjustments.unk0) and 0x80) == 0:
      let bob = (player.bob - player.bobOld) * a1 + player.bobOld
      let tiltO = cast[float32](player.unkd10)
      let tilt = cast[float32](player.unkd14)
      let walk = ((player.walkDistOld - player.walkDist) * a1 - player.walkDist) * Math.PI
      let scale = Math.mSinScale
      let x = walk * scale
      let s = sinTable(x)
      let tx = 0.5'f32 * bob * s
      let ty = -abs(sinTable(x + 16384.0'f32) * bob)
      for i in 0 .. 3:
        matrix.m[12 + i] = tx * matrix.m[i] + matrix.m[12 + i] + ty * matrix.m[4 + i]
      glmRotate(matrix, 3.0'f32 * bob * s, 0.0'f32, 0.0'f32, 1.0'f32)
      glmRotate(matrix, abs(bob * sinTable((walk + -0.2'f32) * scale + 16384.0'f32)) * 5.0'f32, 1.0'f32, 0.0'f32, 0.0'f32)
      glmRotate(matrix, (tilt - tiltO) * a1 + tiltO, 1.0'f32, 0.0'f32, 0.0'f32)
    geometry.destruct()

proc getProjectionAspectRatio(self: LevelRendererPlayer): float32 {.impl: "levelrendererplayer_getProjectionAspectRatio".} =
  if not self.client.isLivingroomMode():
    float32(self.client.getScreenWidth()) / float32(self.client.getScreenHeight())
  else:
    self.holographicPlatform.getPreferredLivingRoomLevelAspectRation()

proc getComfortRenderAdj(self: LevelRendererPlayer): Vec3 {.impl: "levelrendererplayer_getComfortRenderAdj".} =
  self.comfortRenderAdj

proc playSound(self: LevelRendererPlayer, entity: Entity, location: EntityLocation, name: string, volume: float32, pitch: float32) {.impl: "levelrendererplayer_playSoundV2".} =
  self.playInRange(name, entity.getAttachPos(location), volume, pitch, soundRange(volume))

proc stopSound(self: LevelRendererPlayer, name: string) {.impl: "levelrendererplayer_stopSound".} =
  self.soundPlayer.stop(name)

proc stopSounds(self: LevelRendererPlayer) {.impl: "levelrendererplayer_stopSounds".} =
  self.soundPlayer.stopAllSounds()

proc playDeferredSound(self: LevelRendererPlayer, name: string, pos: Vec3, volume: float32, pitch: float32) {.impl: "levelrendererplayer_playDeferredSound".} =
  self.deferredSounds.add(initDeferredSound(name, pos, volume, pitch))

proc levelSoundEvent(self: LevelRendererPlayer, sound: LevelSoundEvent, pos: Vec3, data: int32, entityType: EntityType, isBabyMob: bool, isGlobal: bool) {.impl: "levelrendererplayer_levelSoundEvent".} =
  let random = addr self.playerLevel.getRandom()
  let event = int32(cast[int8](uint8(int32(sound) and 0xff)))
  var s: Sound
  case event
  of 10:
    s = self.soundMapping.getEntitySound(LevelSoundEvent(10), entityType)
    if s.name.len == 0:
      s = self.soundMapping.getEntitySound(LevelSoundEvent(9), entityType)
    let pitch = s.getPitch(random[])
    let volume = s.getVolume(random[])
    self.playInRange(s.name, pos, volume, pitch + 0.5'f32, soundRange(volume))
  of 0x19:
    s = self.soundMapping.getEntitySound(LevelSoundEvent(0x19), entityType)
    var volume: float32
    if int32(entityType) == 0x4d:
      volume = s.getVolume(random[])
    else:
      volume = float32(data) * cast[float32](0x30000000'u32)
    let pitch = s.getPitch(random[])
    self.playInRange(s.name, pos, volume, pitch, soundRange(volume))
  of 0x1c:
    s = self.soundMapping.getEntitySound(LevelSoundEvent(0x1c), entityType)
    let pitch = s.getPitch(random[])
    let volume = cast[float32](0x30000000'u32) * float32(data)
    let range = if 1.0'f32 < volume: float32(data) * cast[float32](0x32000000'u32) else: 16.0'f32
    self.playInRange(s.name, pos, volume, pitch, range)
  of 0x48:
    s = self.soundMapping.getEventSound(LevelSoundEvent(0x48))
    let note = NoteBlock(Block.mNote)
    let name = note.getSoundName(data)
    let pitch = note.getPitch(int32(entityType))
    let volume = s.getVolume(random[])
    self.playInRange(name, pos, volume, pitch, soundRange(volume))
  of 0x37:
    s = self.soundMapping.getEventSound(LevelSoundEvent(0x37))
    let pitch = s.getPitch(random[])
    let volume = float32(data) / 3.4028235e38'f32
    let range = if 1.0'f32 < volume: float32(data) * cast[float32](0x01800001'u32) else: 16.0'f32
    self.playInRange(s.name, pos, volume, pitch, range)
  else:
    var soundType = BlockSoundType(0x10)
    if cast[uint32](data) < 0x100:
      soundType = BlockGraphics.mBlocks[data].getSoundType()
    s = self.soundMapping.getSound(sound, entityType, soundType, random[], isBabyMob)
    if not isGlobal:
      let volume = s.getVolume(random[])
      let pitch = s.getPitch(random[])
      self.playInRange(s.name, pos, volume, pitch, soundRange(volume))
    else:
      var p = pos
      let dx = pos.x - self.cameraPos.x
      let dy = pos.y - self.cameraPos.y
      let dz = pos.z - self.cameraPos.z
      let length = sqrt(dz * dz + dx * dx + dy * dy)
      if 0.0'f32 < length:
        var k = 1.0'f32 / length
        k = k + k
        p = Vec3(x: dx * k + self.cameraPos.x, y: dy * k + self.cameraPos.y, z: dz * k + self.cameraPos.z)
      let volume = s.getVolume(random[])
      let pitch = s.getPitch(random[])
      self.playInRange(s.name, p, volume, pitch, soundRange(volume))

proc unit(u: uint32): float32 =
  float32(float64(u) * 2.3283064365386963e-10)

proc blockFromData(data: int32): FullBlock =
  FullBlock(id: BlockID(value: uint8(data and 0xff)), data: uint8(ashr(data, 8) and 0xff))

proc levelEvent(self: LevelRendererPlayer, event: LevelEvent, pos: Vec3, data: int32) {.impl: "levelrendererplayer_levelEvent".} =
  let ev = int32(cast[int16](uint16(int32(event) and 0xffff)))
  let level = self.playerLevel
  template rng: var Random = level.getRandom()
  let defaultPitch = unit(rng.genrand_int32()) * 0.1'f32 + 0.9'f32
  let amount = float32(data)
  var pitch = defaultPitch
  if data != 0:
    pitch = 0.001'f32 * amount
  template spreadPitch(scale, base: float32): float32 =
    let a = rng.genrand_int32()
    let b = rng.genrand_int32()
    (-unit(b) + unit(a)) * scale + base
  if ev < 2000:
    case ev
    of 1000, 1001: self.playSound("random.click", pos, 1.0'f32, pitch)
    of 1002: self.playSound("random.bow", pos, 1.0'f32, amount * cast[float32](0x37800000'u32))
    of 1003:
      if 0.5'f32 <= Math.random():
        self.playSound("random.door_close", pos, 1.0'f32, pitch)
      else:
        self.playSound("random.door_open", pos, 1.0'f32, pitch)
    of 1004: self.playSound("random.fizz", pos, 0.5'f32, pitch)
    of 1005: self.playSound("random.fuse", pos, 1.0'f32, 1.0'f32)
    of 1007:
      let p = spreadPitch(0.2'f32, 1.0'f32)
      self.playSound("mob.ghast.charge", pos, 10.0'f32, p)
    of 1008:
      let p = spreadPitch(0.2'f32, 1.0'f32)
      self.playSound("mob.ghast.fireball", pos, 10.0'f32, p)
    of 1009:
      let p = spreadPitch(0.2'f32, 1.0'f32)
      self.playSound("mob.ghast.fireball", pos, 2.0'f32, p)
    of 1010:
      let p = spreadPitch(0.2'f32, 1.0'f32)
      self.playSound("mob.zombie.wood", pos, 2.0'f32, p)
    of 1012:
      let p = spreadPitch(0.2'f32, 1.0'f32)
      self.playSound("mob.zombie.woodbreak", pos, 2.0'f32, p)
    of 1018: self.playSound("mob.endermen.portal", pos, 1.0'f32, 1.0'f32)
    of 1020:
      let p = unit(rng.genrand_int32()) * 0.1'f32 + 0.9'f32
      self.playSound("random.anvil_break", pos, 1.0'f32, p)
    of 1021:
      let p = unit(rng.genrand_int32()) * 0.1'f32 + 0.9'f32
      self.playSound("random.anvil_use", pos, 1.0'f32, p)
    of 1022:
      let p = unit(rng.genrand_int32()) * 0.1'f32 + 0.9'f32
      self.playSound("random.anvil_land", pos, 0.3'f32, p)
    of 1030: self.playSound("random.pop", pos, 0.2'f32, pitch)
    of 1032: self.playDeferredSound("mob.endermen.portal", pos, 1.0'f32, 1.0'f32)
    of 1040: self.playSound("block.itemframe.add_item", pos, 1.0'f32, 1.0'f32)
    of 1041: self.playSound("block.itemframe.break", pos, 1.0'f32, 1.0'f32)
    of 1042: self.playSound("block.itemframe.place", pos, 1.0'f32, 1.0'f32)
    of 1043: self.playSound("block.itemframe.remove_item", pos, 1.0'f32, 1.0'f32)
    of 1044: self.playSound("block.itemframe.rotate_item", pos, 1.0'f32, 1.0'f32)
    of 1051:
      let a = rng.genrand_int32()
      let b = rng.genrand_int32()
      let p = (float32(float64(b) * -2.3283064365386963e-10) + unit(a)) * 0.35'f32 + 0.9'f32
      self.playSound("random.orb", pos, 0.1'f32, p)
    of 1052: self.playSound("random.totem", pos, 1.0'f32, 1.0'f32)
    else: discard
    return
  if 3499 < ev:
    case ev
    of 3500: self.playSound("random.click", pos, 0.3'f32, pitch)
    of 3501:
      let p = spreadPitch(0.14'f32, 0.7'f32)
      self.playSound("cauldron.explode", pos, 1.0'f32, p)
      for i in 0 ..< 10:
        let u1 = rng.genrand_int32()
        let u2 = rng.genrand_int32()
        let u3 = rng.genrand_int32()
        let u4 = rng.genrand_int32()
        let u5 = rng.genrand_int32()
        let at = Vec3(x: unit(u1) + -0.5'f32 + pos.x, y: pos.y, z: unit(u2) + -0.5'f32 + pos.z)
        let dir = Vec3(x: unit(u3) * 0.02'f32, y: unit(u4) * 0.02'f32, z: unit(u5) * 0.02'f32)
        discard level.addParticle(ParticleType(5), at, dir, 0)
    of 3502:
      self.playSound("cauldron.dyearmor", pos, 1.0'f32, defaultPitch)
      CauldronBlock.spawnSplashParticles(level, pos, rng, data, 5)
    of 3503:
      self.playSound("cauldron.cleanarmor", pos, 1.0'f32, defaultPitch)
      CauldronBlock.spawnBubbleParticles(level, pos, rng, data, 5)
    of 3504:
      self.playSound("cauldron.fillpotion", pos, 1.0'f32, defaultPitch)
      CauldronBlock.spawnPotionParticles(level, pos, rng, data, 5)
    of 3505:
      self.playSound("cauldron.takepotion", pos, 1.0'f32, defaultPitch)
      CauldronBlock.spawnPotionParticles(level, pos, rng, data, 5)
    of 3506:
      self.playSound("cauldron.fillwater", pos, 1.0'f32, defaultPitch)
      CauldronBlock.spawnBubbleParticles(level, pos, rng, data, 5)
    of 3507:
      self.playSound("cauldron.takewater", pos, 1.0'f32, defaultPitch)
      CauldronBlock.spawnSplashParticles(level, pos, rng, data, 5)
    of 3508:
      self.playSound("cauldron.adddye", pos, 1.0'f32, defaultPitch)
      CauldronBlock.spawnSplashParticles(level, pos, rng, data, 5)
    of 3600:
      self.destroyingBlocks.emplace(initBlockPos(pos), BlockDestructInfo(rate: amount * cast[float32](0x37800080'u32),
        progress: 0.0'f32))
    of 3601:
      self.destroyingBlocks.del(initBlockPos(pos))
    else: discard
    return
  case ev
  of 2000:
    let xd = float32((data -% 1) +% (data div 3) *% -3)
    let zd = float32((data div 3) mod 3 -% 1)
    let y = pos.y + 0.2'f32
    let zSpread = zd * 0.5'f32
    let xSpread = xd * 0.5'f32
    let xBase = xd * -0.19'f32 + pos.x
    let zBase = -0.19'f32 * zd + pos.z
    for i in 0 ..< 10:
      let speed = unit(rng.genrand_int32()) * 0.2'f32 + 0.01'f32
      let u1 = rng.genrand_int32()
      let u2 = rng.genrand_int32()
      let u3 = rng.genrand_int32()
      let g1 = rng.nextGaussian()
      let g2 = rng.nextGaussian()
      let g3 = rng.nextGaussian()
      let dir = Vec3(x: speed * xd + g1 * 0.01'f32, y: g2 * 0.01'f32 + -0.03'f32, z: g3 * 0.01'f32 + speed * zd)
      let at = Vec3(x: (unit(u1) + -0.5'f32) * zSpread + xBase, y: (unit(u2) + -0.5'f32) * 0.5'f32 + y,
        z: (unit(u3) + -0.5'f32) * xSpread + zBase)
      discard level.addParticle(ParticleType(4), at, dir, 0)
  of 2001:
    level.destroyEffect(initBlockPos(pos), blockFromData(data), Vec3.ZERO, -1)
    let graphics = BlockGraphics.mBlocks[data and 0xff]
    if graphics == nil:
      return
    let sound = self.soundMapping.getBlockSound(LevelSoundEvent(4), graphics.getSoundType())
    let at = Vec3(x: pos.x + 0.5'f32, y: pos.y + 0.5'f32, z: 0.5'f32 + pos.z)
    let volume = sound.getVolume(rng)
    let p = sound.getPitch(rng)
    self.playInRange(sound.name, at, volume, p, soundRange(volume))
  of 2002:
    let bottle = int32(cast[uint32](cast[uint16](Item.mGlass_bottle.id)) shl 16)
    for i in 0 ..< 8:
      discard level.addParticle(ParticleType(0xc), pos, Vec3(), bottle)
    let scale = cast[float32](0x3b808081'u32)
    let r = float32((cast[uint32](data) shr 16) and 0xff) * scale
    let g = float32((cast[uint32](data) shr 8) and 0xff) * scale
    let b = float32(cast[uint32](data) and 0xff) * scale
    let range = ThrownPotion.SPLASH_RANGE
    for i in 0 ..< 100:
      let u1 = rng.genrand_int32()
      let u2 = rng.genrand_int32()
      let k = unit(u2) * 0.25'f32 + 0.75'f32
      let color = Color(r: r * k, g: g * k, b: b * k, a: k)
      let kind = if 0 < ashr(data, 24): ParticleType(0x1c) else: ParticleType(0x1a)
      let particle = level.addParticle(kind, pos, Vec3.ZERO, color.toARGB())
      if particle != nil:
        particle.setPower(unit(u1) * range)
  of 2003:
    for i in 0 ..< 10:
      let u = rng.genrand_int32()
      let g1 = rng.nextGaussian()
      let base = unit(u) * 0.2'f32 + 0.01'f32
      let g2 = rng.nextGaussian()
      let x = g1 * 0.01'f32 + base
      let y = g2 * 0.01'f32 + -0.03'f32
      let g3 = rng.nextGaussian()
      let z = g3 * 0.01'f32 + base
      discard level.addParticle(ParticleType(5), pos, Vec3(x: x, y: y, z: z), 0)
      discard level.addParticle(ParticleType(5), pos, Vec3(x: -x, y: y, z: -z), 0)
      discard level.addParticle(ParticleType(5), pos, Vec3(x: -x, y: y, z: z), 0)
      discard level.addParticle(ParticleType(5), pos, Vec3(x: x, y: y, z: -z), 0)
  of 2004:
    let radius = float32(data and 0xff)
    let spread = cast[float32](0xbe4ccccc'u32)
    for i in 0 ..< 20:
      let g1 = rng.nextGaussian()
      let g2 = rng.nextGaussian()
      let g3 = rng.nextGaussian()
      let u1 = rng.genrand_int32()
      let u2 = rng.genrand_int32()
      let u3 = rng.genrand_int32()
      var at: Vec3
      at.z = (g3 * spread - radius) + pos.z + unit(u3) * (radius + radius)
      at.x = (g1 * spread - radius) + unit(u1) * (radius + radius) + pos.x
      at.y = g2 * spread + unit(u2) * float32(ashr(data, 8)) + pos.y
      discard level.addParticle(ParticleType(5), at, Vec3(x: g1 * 0.02'f32, y: g2 * 0.02'f32, z: g3 * 0.02'f32), 0)
  of 2005:
    let blk = self.localPlayer.getRegion().getBlock(initBlockPos(pos))
    if not blk.getMaterial().isType(MaterialType(0)):
      for i in 0 ..< 15:
        let g1 = rng.nextGaussian()
        let g2 = rng.nextGaussian()
        let g3 = rng.nextGaussian()
        let u1 = rng.genrand_int32()
        let u2 = rng.genrand_int32()
        let u3 = rng.genrand_int32()
        discard level.addParticle(ParticleType(0x21), Vec3(x: unit(u1) + pos.x, y: unit(u2) + pos.y, z: unit(u3) + pos.z),
          Vec3(x: g1 * 0.02'f32, y: g2 * 0.02'f32, z: g3 * 0.02'f32), 0)
  of 2006:
    self.playerLevelRenderer.particleEngine[].addCustomParticle(MiningFatigueParticle(unk4: 0, removed: false))
    self.playSound("mob.elderguardian.curse", self.localPlayer.getPos(), 1.0'f32, 1.0'f32)
  of 2008:
    discard level.addParticle(ParticleType(3), pos, Vec3(), cast[int32](BlockForceFieldParticle.generateParticleData(0.6'f32, true, 10)))
  of 2009:
    let kind = cast[uint32](data) and 0xffff
    if kind - 1 < 0x2c:
      discard level.addParticle(ParticleType(int32(kind)), pos, Vec3(), cast[int32](cast[uint32](data) and 0xffff0000'u32))
  of 2010:
    let bits = cast[uint32](data)
    let sx = cast[int32](((not (bits shr 0x17) and 2) - 1) * ((bits shr 0x10) and 0xff))
    let sy = cast[int32](((not (bits shr 0x18) and 2) - 1) * ((bits shr 8) and 0xff))
    let sz = cast[int32](((not (bits shr 0x19) and 2) - 1) * (bits and 0xff))
    let source = initBlockPos(pos.x - float32(sx), pos.y - float32(sy), pos.z - float32(sz))
    for i in 0 ..< 0x80:
      var at: Vec3
      var dir: Vec3
      let t = unit(rng.genrand_int32())
      dir.x = (unit(rng.genrand_int32()) + -0.5'f32) * 0.2'f32
      let tx = float32(source.x)
      at.x = (pos.x - tx) * t + -0.5'f32 + unit(rng.genrand_int32()) + tx
      dir.y = (unit(rng.genrand_int32()) + -0.5'f32) * 0.2'f32
      let ty = float32(source.y)
      at.y = (pos.y - ty) * t + -0.5'f32 + unit(rng.genrand_int32()) + ty
      dir.z = (unit(rng.genrand_int32()) + -0.5'f32) * 0.2'f32
      let tz = float32(source.z)
      let u = rng.genrand_int32()
      at.x = at.x + 0.5'f32
      at.z = (pos.z - tz) * t + -0.5'f32 + unit(u) + 0.5'f32 + tz
      discard level.addParticle(ParticleType(0x14), at, dir, 0)
  of 2011:
    level.destroyEffect(initBlockPos(pos), blockFromData(data), Vec3.ZERO, 2)
  of 2012:
    var left = data
    if 0 < left:
      while true:
        let g = rng.nextGaussianVec3()
        let at = Vec3(x: g.x * 0.2'f32 + pos.x, y: g.y * 0.2'f32 + pos.y, z: g.z * 0.2'f32 + pos.z)
        discard level.addParticle(ParticleType(2), at, Vec3(x: 0.2'f32, y: 0.2'f32, z: 0.2'f32), 0)
        left = left -% 1
        if left == 0:
          break
  of 2013:
    for i in 0 ..< 0x20:
      var at = pos
      let f = unit(rng.genrand_int32())
      at.y = f + f + at.y
      let g1 = rng.nextGaussian()
      let g2 = rng.nextGaussian()
      discard level.addParticle(ParticleType(0x14), at, Vec3(x: g1, y: 0.0'f32, z: g2), 0)
  of 2014:
    self.playerLevelRenderer.particleEngine[].crack(blockFromData(data), initBlockPos(pos), cast[int8](uint8(ashr(data, 16) and 0xff)))
  of 2015:
    for i in 0 ..< 5:
      let u1 = rng.genrand_int32()
      let u2 = rng.genrand_int32()
      let u3 = rng.genrand_int32()
      discard level.addParticle(ParticleType(4), Vec3(x: unit(u1) + pos.x, y: unit(u2) * 0.5'f32 + pos.y, z: unit(u3) + pos.z),
        Vec3.ZERO, data)
  else: discard

proc getCameraPosFromEntity(self: LevelRendererPlayer, entity: Entity, a: float32): Vec3 {.impl: "levelrendererplayer_getCameraPosFromEntity".} =
  var view = entity.getViewVector(a)
  var p = entity.getInterpolatedPosition(a)
  p.y = p.y + entity.getHeadHeight()
  if self.client.getOptions().getPlayerViewPerspective() != 2:
    view = Vec3(x: -view.x, y: -view.y, z: -view.z)
  let d = self.cameraDist
  Vec3(x: view.x * d + p.x, y: view.y * d + p.y, z: view.z * d + p.z)

proc setupCamera(self: LevelRendererPlayer, camera: var MceCamera, a: float32) {.impl: "levelrendererplayer_setupCamera".} =
  let view = camera.viewMatrixStack.getTop()
  let proj = camera.projectionMatrixStack.getTop()
  let fov = self.getFov(a, true)
  let near = LevelRenderer.Z_NEAR
  let far = maxss(self.renderDistance * 1.9'f32, LevelRenderer.Z_FAR_MIN)
  var aspect: float32
  if not self.client.isLivingroomMode():
    aspect = float32(self.client.getScreenWidth()) / float32(self.client.getScreenHeight())
  else:
    aspect = self.holographicPlatform.getPreferredLivingRoomLevelAspectRation()
  let t = tan(fov * cast[float32](0x3c0efa35'u32))
  let range = 1.0'f32 / (far - near)
  proj.m = [1.0'f32 / (aspect * t), 0.0, 0.0, 0.0,
            0.0, 1.0'f32 / t, 0.0, 0.0,
            0.0, 0.0, -(near + far) * range, -1.0,
            0.0, 0.0, near * -2.0'f32 * far * range, 0.0]
  view[] = Matrix.IDENTITY
  if not (self.client.isRealityFullVRMode() and not self.client.getOptions().getVRUsesNormalHitEffect()):
    self.bobHurt(view[], a)
  if self.client.getOptions().getBobView():
    self.bobView(view[], a)
  let player = self.localPlayer
  let o = player.getOPortalEffectTime()
  let current = player.getPortalEffectTime()
  let o2 = player.getOPortalEffectTime()
  let portal = (current - o2) * a + o
  if 0.0'f32 < portal:
    let speed = if player.hasEffect(MobEffect.CONFUSION): 7.0'f32 else: 20.0'f32
    let s = portal * -0.04'f32 + 5.0'f32 / (portal * portal + 5.0'f32)
    let angle = (self.ticksF() + a) * speed
    glmRotate(view[], angle, 0.0'f32, 1.0'f32, 1.0'f32)
    let k = 1.0'f32 / (s * s)
    for i in 0 .. 3:
      view.m[i] = k * view.m[i]
    glmRotate(view[], -((self.ticksF() + a) * speed), 0.0'f32, 1.0'f32, 1.0'f32)
  self.moveCameraToPlayer(view[], a)
  camera.setWorldSpaceViewVectors()

proc moveCameraToPlayer(self: LevelRendererPlayer, matrix: var Matrix, a1: float32) {.impl: "levelrendererplayer_moveCameraToPlayer".} =
  let entity = self.client.getCameraEntity()
  let region = entity.getRegion()
  var heightOff = entity.heightOffset
  if entity.getRide() != nil and entity.getLevel().isClientSide():
    let ridePos = entity.getRide().getInterpolatedRidingPosition(a1)
    entity.getRide().unk9c = ridePos
    entity.getRide().positionRider(entity, a1)
  heightOff = heightOff - Player.DEFAULT_PLAYER_HEIGHT_OFFSET
  if entity.isSneaking():
    heightOff = heightOff + 0.125'f32
  let ip = entity.getInterpolatedPosition(a1)
  glmRotate(matrix, (self.roll - self.rollO) * a1 + self.rollO, 0.0'f32, 0.0'f32, 1.0'f32)
  let rot = entity.getInterpolatedRotation(a1)
  let options = self.client.getOptions()
  let perspective = options.getPlayerViewPerspective()
  if entity.hasCategory(EntityCategory(1)) and Mob(entity).isSleeping():
    heightOff = heightOff + 1.0'f32
    for i in 0 .. 3:
      matrix.m[12 + i] = matrix.m[4 + i] * 0.3'f32 + matrix.m[12 + i]
    if not self.client.getOptions().getFixedCamera():
      let fb = region.getBlockAndData(initBlockPos(ip))
      if fb.id.value == Block.mBed.blockId.value:
        var dir = int32(fb.data and 3)
        if self.client.isRealityFullVRMode():
          glmRotate(matrix, 30.0'f32, 1.0'f32, 0.0'f32, 0.0'f32)
          dir = dir +% 2
        else:
          let timer = Player(entity).getSleepTimer()
          let angle = self.easing(0.0'f32, 40.0'f32, float32(timer) * -0.01'f32 + 1.0'f32)
          glmRotate(matrix, angle, -1.0'f32, 0.0'f32, 0.0'f32)
        glmRotate(matrix, float32(dir) * 90.0'f32, 0.0'f32, 1.0'f32, 0.0'f32)
      glmRotate(matrix, rot.y + 180.0'f32, 0.0'f32, -1.0'f32, 0.0'f32)
      glmRotate(matrix, rot.x, -1.0'f32, 0.0'f32, 0.0'f32)
  elif perspective == 0:
    self.cameraDist = 0.0'f32
    for i in 0 .. 3:
      matrix.m[12 + i] = matrix.m[8 + i] * 0.05'f32 + matrix.m[12 + i]
  elif perspective == 1 and entity != Entity(self.localPlayer):
    var p1 = entity.getInterpolatedPosition(a1)
    p1.y = p1.y + entity.getHeadHeight()
    var p2 = self.localPlayer.getInterpolatedPosition(a1)
    p2.y = p2.y + self.localPlayer.getHeadHeight()
    let look = Vec3.rotationFromDirection(Vec3(x: p1.x - p2.x, y: p1.y - p2.y, z: p1.z - p2.z))
    glmRotate(matrix, look.y, 0.0'f32, 1.0'f32, 0.0'f32)
  else:
    self.cameraDist = (self.cameraDistTarget - self.cameraDistTargetO) * a1 + self.cameraDistTargetO
    if self.client.getOptions().getFixedCamera():
      let yaw = (self.fixedYaw - self.fixedYawO) * a1 + self.fixedYawO
      let pitch = (self.fixedPitch - self.fixedPitchO) * a1 + self.fixedPitchO
      let back = -self.cameraDist
      for i in 0 .. 3:
        matrix.m[12 + i] = back * matrix.m[8 + i] + matrix.m[12 + i]
      glmRotate(matrix, pitch, 1.0'f32, 0.0'f32, 0.0'f32)
      glmRotate(matrix, yaw, 0.0'f32, 1.0'f32, 0.0'f32)
    else:
      let y = ip.y - heightOff
      var pitch = rot.x
      let yaw = rot.y
      if perspective == 2:
        pitch = pitch + 180.0'f32
      let c = cast[float32](0x3bb60b61'u32)
      let pi = Math.PI
      let scale = Math.mSinScale
      let yawIndex = pi * scale * (yaw * c)
      let pitchIndex = c * pi * scale * pitch
      let cosPitch = sinTable(pitchIndex + 16384.0'f32)
      let sinYaw = sinTable(yawIndex)
      let dist = self.cameraDist
      let tx = sinYaw * cosPitch * dist + ip.x
      let ty = dist * sinTable(pitchIndex) + y
      let tz = ip.z - cosPitch * dist * sinTable(yawIndex + 16384.0'f32)
      for i in 0'i32 .. 7:
        let ox = float32(((i *% 2) and 2) -% 1) * 0.1'f32
        let oy = float32((i and 2) -% 1) * 0.1'f32
        let oz = float32((ashr(i, 1) and 2) -% 1) * 0.1'f32
        let origin = Vec3(x: ox + ip.x, y: oy + y, z: oz + ip.z)
        let target = Vec3(x: tx + ox + oz, y: ty + oy, z: oz + tz)
        let hit = region.clip(origin, target, true, true, 200, false)
        if (cast[uint32](int32(ord(hit.kind))) and 0xfffffffe'u32) != 2:
          let d = sqrt((ip.z - hit.pos.z) * (ip.z - hit.pos.z) + (ip.x - hit.pos.x) * (ip.x - hit.pos.x) +
            (y - hit.pos.y) * (y - hit.pos.y))
          if not (d >= self.cameraDist):
            self.cameraDist = d
      if perspective == 2:
        glmRotate(matrix, 180.0'f32, 0.0'f32, 1.0'f32, 0.0'f32)
      glmRotate(matrix, rot.x - pitch, 1.0'f32, 0.0'f32, 0.0'f32)
      glmRotate(matrix, rot.y - yaw, 0.0'f32, 1.0'f32, 0.0'f32)
      let back = -self.cameraDist
      for i in 0 .. 3:
        matrix.m[12 + i] = back * matrix.m[8 + i] + matrix.m[12 + i]
      glmRotate(matrix, yaw - rot.y, 0.0'f32, 1.0'f32, 0.0'f32)
      glmRotate(matrix, pitch - rot.x, 1.0'f32, 0.0'f32, 0.0'f32)
  if not self.client.getOptions().getFixedCamera():
    glmRotate(matrix, rot.x, 1.0'f32, 0.0'f32, 0.0'f32)
    glmRotate(matrix, rot.y + 180.0'f32, 0.0'f32, 1.0'f32, 0.0'f32)
  var kx = 0.0'f32
  var ky = heightOff
  var kz = 0.0'f32
  if self.holographicPlatform.isVRMode():
    let transform = self.holographicPlatform.getTransform(TransformSpace(0x10), TransformSpace(1), TransformSpace(0xe))
    kx = transform.m[4] * heightOff
    ky = transform.m[5] * heightOff
    kz = heightOff * transform.m[6]
  for i in 0 .. 3:
    matrix.m[12 + i] = kz * matrix.m[8 + i] + kx * matrix.m[i] + matrix.m[12 + i] + ky * matrix.m[4 + i]

proc clipDistance(self: LevelRendererPlayer, pos: Vec3): float32 =
  let m = addr self.playerLevelRenderer.gameRenderer.unk150.m
  let a = pos.x * m[2]
  let b = pos.y * m[6]
  let c = pos.z * m[10]
  (c + b) + (a + m[14])

proc checkPosForOneToOneClip(self: LevelRendererPlayer, pos: Vec3): bool {.impl: "levelrendererplayer_checkPosForOneToOneClip".} =
  not (-1.0'f32 < self.clipDistance(pos))

proc isPositionTooCloseToCamera(self: LevelRendererPlayer, pos: Vec3): bool {.impl: "levelrendererplayer_isPositionTooCloseToCamera".} =
  if self.client.isHoloRealityMode() and not self.client.isRealityFullVRMode():
    return -1.0'f32 < self.clipDistance(pos)
  false

proc getEntityDispatcherRotation(self: LevelRendererPlayer, entity: Entity, a: float32): Vec2 {.impl: "levelrendererplayer_getEntityDispatcherRotation".} =
  if entity != nil:
    if entity.hasCategory(EntityCategory(1)) and Mob(entity).isSleeping():
      let region = entity.getRegion()
      let p = entity.pos
      let x = ftoi(p.x) -% int32(ord(p.x < float32(ftoi(p.x))))
      let y = ftoi(p.y) -% int32(ord(p.y < float32(ftoi(p.y))))
      let z = ftoi(p.z) -% int32(ord(p.z < float32(ftoi(p.z))))
      if region.getBlockID(x, y, z).value == Block.mBed.blockId.value:
        let data = region.getData(x, y, z)
        result.y = float32((int32(data) and 3) *% 0x5a +% 0xb4)
        result.x = 0.0'f32
      return
    let rot = entity.getInterpolatedRotation(a)
    result = rot
    if self.client.getOptions().getPlayerViewPerspective() == 2:
      var yaw = (rot.y + 180.0'f32) mod 360.0'f32
      if not (yaw < 180.0'f32):
        yaw = -360.0'f32 + yaw
      if yaw < -180.0'f32:
        yaw = 360.0'f32 + yaw
      result = Vec2(x: -rot.x, y: yaw)

proc queueRenderEntities(self: LevelRendererPlayer, params: LevelRenderPreRenderUpdateParameters) {.impl: "levelrendererplayer_queueRenderEntities".} =
  LevelRendererCamera_queueRenderEntities(self, params)
  var i = 0
  while i < self.entityQueue.len:
    let entity = self.entityQueue.valAt(i)
    let viewer = self.playerLevelRenderer.client
    var hide = false
    if entity == viewer.getCameraTargetEntity() and self.client.getOptions().getPlayerViewPerspective() == 0 and
        viewer.getCameraTargetEntity().hasCategory(EntityCategory(1)):
      hide = not Mob(viewer.getCameraTargetEntity()).isSleeping()
    let holo = self.client.isHoloRealityMode() and not self.client.isRealityFullVRMode()
    let ride = self.localPlayer.getRide()
    var remove = hide
    if ride != nil and holo and entity == ride:
      remove = true
    var ridden = false
    if entity.isRide():
      for rider in entity.riders:
        if rider == viewer.getCameraTargetEntity():
          ridden = true
    var keep = true
    if not ridden and not self.levelBuilder.cullerIsVisible(entity.aabb):
      if entity.leashRopeSystem != nil:
        let holder = self.playerLevel.fetchEntity(entity.getRenderLeashHolder(), false)
        if holder != nil and not self.levelBuilder.cullerIsVisible(holder.aabb):
          remove = true
      else:
        keep = false
    if not keep or remove:
      self.entityQueue.delAt(i)
    else:
      i = i + 1

proc renderEntityEffects(self: LevelRendererPlayer, a0: float32) {.impl: "levelrendererplayer_renderEntityEffects".} =
  let target = self.client.getCameraTargetEntity()
  EntityRenderDispatcher.getInstance().prepare(self.playerLevel, self.playerLevelRenderer.font, self.client.getOptions(), a0)
  BlockEntityRenderDispatcher.getInstance()[].prepare(self.playerLevelRenderer.font)
  EntityRenderDispatcher.setCameraPos(self.cameraPos)
  EntityRenderDispatcher.setCameraTargetPos(self.cameraTargetPos)
  BlockEntityRenderDispatcher.setCameraTargetPos(self.cameraTargetPos)
  for id, entity in self.entityQueue:
    if entity != nil:
      let renderer = EntityRenderDispatcher.getInstance().getRenderer(entity)
      if renderer != nil:
        let p = entity.getInterpolatedPosition(a0)
        let offset = EntityRenderDispatcher.getOffset()
        let rel = Vec3(x: p.x - offset.x, y: p.y - offset.y, z: p.z - offset.z)
        let rot = entity.getInterpolatedRotation(a0)
        renderer.renderEffects(entity, rel, rot.y, a0)
  if not self.client.getOptions().getHideGui():
    let pos = self.playerLevel.getHitResult().blockPos
    let blockEntity = target.getRegion().getBlockEntity(pos)
    let name = if blockEntity == nil: "" else: blockEntity.getCustomName()
    if name.len != 0 and blockEntity.canRenderCustomName():
      BlockEntityRenderDispatcher.getInstance()[].getRenderer(blockEntity.getRendererId()).renderText(blockEntity, name, a0,
        0.0'f32)
