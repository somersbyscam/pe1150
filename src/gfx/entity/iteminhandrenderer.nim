import gamemath
import gfxentitytypes
import ../models/gfxmodelstypes
import api

template makeFullBlock(bits: uint32): float32 =
  cast[float32](bits)

const handMaterialOrder: array[8, tuple[index: int, name: string]] = [
  (2, "item_in_hand"),
  (0, "opaque_block"),
  (1, "entity_alphatest"),
  (3, "entity_alphablend"),
  (6, "item_in_hand_glint"),
  (4, "entity_glint"),
  (5, "entity_alphatest_glint"),
  (7, "entity_flat_color_line")]

proc construct(self: ItemInHandRenderer, game: MinecraftGame, client: ClientInstance, blockTessellator: BlockTessellator) {.impl: "iteminhandrenderer_construct".} =
  construct(EntityShaderManager(self))
  self.listener = newAppPlatformListener()
  self.textureTessellator = newTextureTessellator(Tessellator.instance)
  construct(self.item)
  self.minecraftGame = game
  self.clientInstance = client
  self.height = 0'f32
  self.oldHeight = 0'f32
  self.blockTessellator = blockTessellator
  for i in 0 ..< 8:
    self.materials[i] = newMceMaterialPtr()
  self.unkd4 = newMceTexturePtr()
  self.unk104 = [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]
  self.initMaterials()

proc initMaterials(self: ItemInHandRenderer) {.impl: "iteminhandrenderer_initMaterials".} =
  let group = MceRenderMaterialGroup.switchable
  for entry in handMaterialOrder:
    var material = group.getMaterial(entry.name)
    self.materials[entry.index].assign(material)
    destruct(material)
  var glint = self.minecraftGame.getTextures().getTexture(EntityShaderManager.GLINT_TEXTURE_LOCATION, false)
  self.unkd4.assign(glint)
  destruct(glint)

proc destruct(self: ItemInHandRenderer) {.impl: "iteminhandrenderer_destruct".} =
  for call in self.renderCalls.mvalues:
    destruct(call.texture)
    destruct(call.mesh)
  self.renderCalls.clear()
  destruct(self.unkd4)
  for i in countdown(7, 0):
    destruct(self.materials[i])
  destruct(self.item)
  if self.textureTessellator != nil:
    self.textureTessellator.destruct()
  self.textureTessellator = nil
  AppPlatformListener_destruct(self.listener)
  EntityShaderManager_destruct(self)

proc tick(self: ItemInHandRenderer) {.impl: "iteminhandrenderer_tick".} =
  self.oldHeight = self.height
  let selected = self.clientInstance.getLocalPlayer().getSelectedItem()
  var target = 1'f32
  if not selected[].matches(self.item) and (selected.count != 0 or self.item.count != 0):
    target = 0'f32
  let delta = target - self.height
  let step = if 0.4'f32 < delta: 0.4'f32 else: maxss(delta, -0.4'f32)
  self.height = step + self.height
  if not (self.height > 0.1'f32):
    discard self.item.assign(selected[])

proc renderObject(self: ItemInHandRenderer, call: RenderCall, a1: bool) {.impl: "iteminhandrenderer_renderObject".} =
  var material: int
  if not call.unk80:
    if not a1:
      material = 0
      if call.unk81:
        material = 1
      if call.unk82:
        material = 3
      call.mesh.render(self.materials[material], call.texture, 0'u32, 0'u32)
      return
    material = 4
    if call.unk81:
      material = 5
  else:
    if not a1:
      call.mesh.render(self.materials[2], 0'u32, 0'u32)
      return
    material = 6
  call.mesh.render(self.materials[material], call.texture, self.unkd4, 0'u32, 0'u32)

proc getObjectMaterial(self: ItemInHandRenderer, call: RenderCall, a1: bool): MceMaterialPtr {.impl: "iteminhandrenderer_getObjectMaterial".} =
  if not call.unk80:
    var base = 0
    var alternate = 1
    if a1:
      base = 4
      alternate = 5
    elif call.unk82:
      return self.materials[3]
    if call.unk81:
      base = alternate
    return self.materials[base]
  if a1:
    return self.materials[6]
  self.materials[2]

proc getObjectTexture(self: ItemInHandRenderer, call: RenderCall, a1: bool): MceTexturePtr {.impl: "iteminhandrenderer_getObjectTexture".} =
  if call.unk80 and not a1:
    return MceTexturePtr.NONE
  call.texture

proc renderFishingLine(self: ItemInHandRenderer, entity: Entity, hook: Entity, partialTicks: float32) {.raises: [].}

proc renderItem(self: ItemInHandRenderer, entity: Entity, item: ItemInstance, a2: bool, a3: float32, a4: bool, a5: bool) {.impl: "iteminhandrenderer_renderItem".} =
  if item.count == 0:
    return
  let blockObj = item.blockObj
  var shape: int32
  if blockObj == nil:
    shape = item.item.getBlockShape()
  else:
    shape = int32(BlockGraphics.mBlocks[blockObj.blockId.value].getBlockShape())
  var skipLine = false
  if shape == 0x53:
    var mref = worldStack().push()
    if a4:
      self.renderItemRepositionByJSON(item, mref)
      matScale(mref.deref()[], item.item.unk60)
    let renderer = SkullBlockRenderer(BlockEntityRenderDispatcher.getInstance()[].getRenderer(BlockEntityRendererId(4)))
    EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, Color.WHITE, a3, false)
    renderer.renderSkull(Vec3.ZERO, 5'i32, 180'f32, SkullBlockEntitySkullType(item.getAuxValue()), a3, nil, nil, 0'i32, 0'f32)
    destruct(mref)
  elif blockObj != nil and shape == 0x16:
    if a2:
      return
    EntityBlockRenderer.getInstance()[].render(entity.getRegion(), blockObj, item.getAuxValue(), 1'f32)
    skipLine = true
  else:
    let isMob = entity.hasCategory(EntityCategory(2))
    var mob: Mob = nil
    if isMob:
      mob = Mob(entity)
    var call = self.getRenderCall(mob, item, 0'i32)
    if call == nil:
      call = self.rebuildItem(mob, item, 0'i32)
    if call.unk82 == a2:
      var mref = worldStack().push()
      self.unk104 = Matrix.IDENTITY.m
      if a5:
        let scale = if blockObj != nil: 1'f32 else: 1.5'f32
        matScale(mref.deref()[], scale)
        if not call.unk80:
          if a4:
            self.renderItemRepositionByJSON(item, mref)
            matScale(mref.deref()[], item.item.unk60)
        else:
          if a4 or item.item == nil:
            self.renderItemRepositionByJSON(item, mref)

            let itemScale = item.item.unk60
            let f = scale * itemScale
            matTranslate(mref.deref()[], 0.03125'f32 * f, f * 0.46875'f32, -0.46875'f32 * f)
            glmRotate(mref.deref()[], 45'f32, 1, 0, 0)
            glmRotate(mref.deref()[], 90'f32, 0, 0, 1)
            matScale(mref.deref()[], itemScale)
          else:
            glmRotate(mref.deref()[], 50'f32, 0, 1, 0)
            glmRotate(mref.deref()[], 335'f32, 0, 0, 1)
            matTranslate(mref.deref()[], makeFullBlock(0x3d999998'u32), -0.245'f32, -0.1'f32)
          matScale(mref.deref()[], 0.0625'f32)
          if not a4:
            glmRotate(mref.deref()[], 90'f32, 0, 0, 1)
            glmRotate(mref.deref()[], -90'f32, 1, 0, 0)
            glmRotate(mref.deref()[], -90'f32, 0, 1, 0)
            let m = mref.deref()
            for i in 0 .. 3:
              m.m[12 + i] = m.m[12 + i] - m.m[8 + i] * 16'f32
        matScale(mref.deref()[], call.unk68)
        let localPlayer = self.clientInstance.getLocalPlayer()
        if blockObj == nil and Entity(localPlayer) == entity:
          if self.clientInstance.getOptions().getPlayerViewPerspective() == 0:
            let width = self.clientInstance.getScreenWidth()
            let height = self.clientInstance.getScreenHeight()
            let aspect = float32(width) / float32(height)
            if not (aspect >= 1.5'f32):
              let m = mref.deref()
              let clamped = maxss(aspect, 0.5'f32)
              var shift = (clamped - 1.5'f32) * 12'f32 + -4'f32
              if 1.5'f32 < aspect:
                shift = -4'f32
              for i in 0 .. 3:
                m.m[12 + i] = shift * m.m[i] + m.m[12 + i]
        if blockObj != nil and (blockObj.isType(Block.mWoodButton) or blockObj.isType(Block.mStoneButton)):
          let m = mref.deref()
          for i in 0 .. 3:
            m.m[12 + i] = (m.m[4 + i] * -0.5'f32 + m.m[i] * 0.2'f32 + m.m[12 + i]) - m.m[8 + i] * 0.65'f32
        self.unk104 = mref.deref().m
      let tint = item.getColor()
      if item.isGlint():
        EntityShaderManager(self).setupFoilShaderParameters(entity, tint, Vec2(x: 0.5'f32, y: 0.5'f32), a3, call.unk83)
      elif isMob:
        EntityShaderManager(self).setupShaderParameters(mob, mob.unke4, tint, a3, call.unk83)
      else:
        EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, tint, a3, call.unk83)
      let tessellator = Tessellator.instance
      if tessellator.forceTessellateIntercept():

        self.tessellateAtFrame(tessellator, mob, item, 0'i32)
        if call.unk80:
          tessellator.triggerIntercept(self.materials[2], MceTexturePtr.NONE)
        elif call.unk82:
          tessellator.triggerIntercept(self.materials[3], call.texture)
        elif call.unk81:
          tessellator.triggerIntercept(self.materials[1], call.texture)
        else:
          tessellator.triggerIntercept(self.materials[0], call.texture)
      else:
        self.renderObject(call[], item.isGlint())
      destruct(mref)
  if not skipLine and a2:
    return
  if item.item == Item.mFishingRod:
    let hook = entity.unk1d4
    if hook != nil:
      self.renderFishingLine(entity, hook, a3)

proc renderFishingLine(self: ItemInHandRenderer, entity: Entity, hook: Entity, partialTicks: float32) {.raises: [].} =
  let hookPos = hook.getPos()
  let playerPos = entity.getLevel().getPrimaryLocalPlayer().getPosExtrapolated(partialTicks)
  var dx = hookPos.x - playerPos.x
  var dy = hookPos.y - playerPos.y
  var dz = hookPos.z - playerPos.z
  dy = dy + FishHookRenderer.BOBBER_SIZE
  let adjust = self.clientInstance.getLevelRenderer().getLevelRendererPlayer().getComfortRenderAdj()
  dx = dx - adjust.x
  dy = dy - adjust.y
  dz = dz - adjust.z
  let sx = (self.unk104[0] * 15'f32 + self.unk104[12]) + (self.unk104[8] - dx)
  let sz = (15'f32 * self.unk104[2] + self.unk104[14]) + (self.unk104[10] - dz)
  let tessellator = Tessellator.instance
  tessellator.begin(McePrimitiveMode(5), 15'i32)
  let sy = (self.unk104[13] + self.unk104[1] * 15'f32) + (self.unk104[9] - dy)
  for i in 0 .. 16:
    let t = float32(float64(uint32(i))) * 0.0625'f32
    tessellator.vertex(Vec3(x: t * sx + dx, y: t * t * sy + dy, z: t * sz + dz))
  var mesh = tessellator.`end`(nil, false)
  var mref = worldStack().push()
  mref.assign(Matrix.IDENTITY)
  ShaderColor.currentShaderColor.setColor(Color.BLACK)
  mesh.render(self.materials[7], 0'u32, 0'u32)
  destruct(mref)
  destruct(mesh)

proc renderItemRepositionByJSON(self: ItemInHandRenderer, item: ItemInstance, matrix: var MatrixStackMatrixStackRef) {.impl: "iteminhandrenderer_renderItemRepositionByJSON".} =
  let held = item.item
  let angleY = held.unk58
  let x = -held.unk48
  let y = held.unk4c
  let z = -held.unk50
  let angleZ = -held.unk5c
  let angleX = -held.unk54
  matTranslate(matrix.deref()[], x, y, z)
  glmRotate(matrix.deref()[], angleZ, 0, 0, 1)
  glmRotate(matrix.deref()[], angleX, 1, 0, 0)
  glmRotate(matrix.deref()[], angleY, 0, 1, 0)

proc getRenderCall(self: ItemInHandRenderer, mob: Mob, item: ItemInstance, frame: int32): ptr RenderCall {.impl: "iteminhandrenderer_getRenderCall".} =
  var key = self.getFrameID(mob, item, frame)
  self.renderCalls.getPtr(key)

proc renderCallSlot(self: ItemInHandRenderer, key: uint64): ptr RenderCall =
  result = self.renderCalls.getPtr(key)
  if result == nil:
    var fresh: RenderCall
    construct(fresh.mesh)
    fresh.texture = newMceTexturePtr()
    result = addr self.renderCalls.mgetOrPut(key, fresh)

proc rebuildItem(self: ItemInHandRenderer, mob: Mob, item: ItemInstance, frame: int32): ptr RenderCall {.impl: "iteminhandrenderer_rebuildItem".} =
  let key = self.getFrameID(mob, item, frame)
  var terrain = self.minecraftGame.getTextures().getTexture(ResourceLocation(path: "atlas.terrain"), false)
  var call = self.renderCallSlot(key)
  block:
    var emptyMesh: MceMesh
    construct(emptyMesh)
    var emptyTexture = newMceTexturePtr()
    call.unk0 = 0
    call.mesh.assign(emptyMesh)
    call.texture.assign(emptyTexture)
    call.unk80 = false
    call.unk81 = false
    call.unk82 = false
    call.unk83 = false
    destruct(emptyTexture)
    destruct(emptyMesh)
  let blockObj = item.blockObj
  var asBlock = false
  if blockObj == nil:
    discard item.item.getBlockShape()
  else:
    let shape = BlockGraphics.mBlocks[blockObj.blockId.value].getBlockShape()
    if BlockTessellator.canRender(shape) and int32(shape) != 0x16:
      asBlock = true
      let blockTessellator = self.blockTessellator
      let fullBlock = FullBlock(id: blockObj.blockId, data: cast[uint8](item.getAuxValue() and 0xff))
      let tessellator = blockTessellator.getTessellator()
      tessellator.begin(0'i32)
      tessellator.voidBeginAndEndCalls(true)
      blockTessellator.appendTessellatedBlock(fullBlock)
      let ending = self.blockTessellator.getTessellator()
      ending.voidBeginAndEndCalls(false)
      var mesh = ending.`end`(nil, false)
      call.mesh.assign(mesh)
      destruct(mesh)
      call.unk68 = 1'f32
      var texture = terrain.clone()
      call.texture.assign(texture)
      destruct(texture)
      call.unk0 = item.getId()
      call.unk80 = false
      call.unk81 = blockObj.isAlphaTested()
      call.unk82 = int32(blockObj.getRenderLayer()) == 1
  if not asBlock:
    call.unk0 = item.getId()
    call.unk80 = true
    var texture = ItemRenderer.getGraphics(item).clone()
    call.texture.assign(texture)
    destruct(texture)
    var height: uint16
    var width: uint16
    self.tessellateTextureItem(self.textureTessellator, mob, item, frame, height, width)
    if width <= height:
      width = height
    call.unk68 = float32(float64(TextureAtlas.MIN_TILE_SIDE)) / float32(width)
    var mesh = self.textureTessellator.`end`()
    call.mesh.assign(mesh)
    destruct(mesh)
  call.unk83 = item.item.isEmissive(item.getAuxValue())
  result = self.renderCallSlot(key)
  destruct(terrain)

proc tessellateAtFrame(self: ItemInHandRenderer, tessellator: Tessellator, mob: Mob, item: ItemInstance, frame: int32) {.impl: "iteminhandrenderer_tessellateAtFrame".} =
  let blockObj = item.blockObj
  if blockObj == nil:
    discard item.item.getBlockShape()
  else:
    let shape = BlockGraphics.mBlocks[blockObj.blockId.value].getBlockShape()
    if BlockTessellator.canRender(shape) and int32(shape) != 0x16:
      let blockTessellator = self.blockTessellator
      let fullBlock = FullBlock(id: blockObj.blockId, data: cast[uint8](item.getAuxValue() and 0xff))
      let target = blockTessellator.getTessellator()
      target.begin(0'i32)
      target.voidBeginAndEndCalls(true)
      blockTessellator.appendTessellatedBlock(fullBlock)
      return
  var height: uint16
  var width: uint16
  self.tessellateTextureItem(self.textureTessellator, mob, item, frame, height, width)

proc renderOffhandItem(self: ItemInHandRenderer, player: Player, partialTicks: float32) {.impl: "iteminhandrenderer_renderOffhandItem".} =
  let offhand = Mob(player).getOffhandSlot()
  if offhand[].isNull() or not offhand.valid:
    return
  if self.item.getId() == int32(Item.mFilledMap.id):
    return
  if self.item.getId() == int32(Item.mBow.id) and player.getItemUseDuration() > 0:
    return
  var call = self.getRenderCall(Mob(player), offhand[], 0'i32)
  if call == nil:
    call = self.rebuildItem(Mob(player), offhand[], 0'i32)
  var mref = worldStack().push()
  glmRotate(mref.deref()[], 90'f32, 1, 0, 0)
  let moved = mref.deref()
  for i in 0 .. 3:
    moved.m[12 + i] = (moved.m[4 + i] * -1.125'f32 - moved.m[i] * 1.25'f32) + moved.m[12 + i]
  matScale(mref.deref()[], 0.0625'f32)
  matScale(mref.deref()[], call.unk68)
  let tint = offhand[].getColor()
  self.unk104 = mref.deref().m
  EntityShaderManager(self).setupShaderParameters(player, player.unke4, tint, partialTicks, call.unk83)
  self.renderObject(call[], offhand[].isGlint())
  destruct(mref)

proc renderFoil(self: ItemInHandRenderer, entity: Entity, call: ptr RenderCall, a2: float32) {.impl: "iteminhandrenderer_renderFoil".} =
  discard

proc getFrameID(self: ItemInHandRenderer, mob: Mob, item: ItemInstance, frame: int32): uint64 {.impl: "iteminhandrenderer_getFrameID".} =
  var data = 0'u32
  if item.valid and item.isStackedByData():
    data = uint32(cast[uint16](int16(item.getAuxValue()))) shl 16
  let id = cast[uint32](item.getId())
  var animation: uint32
  var kind = 0'u32
  if mob == nil:
    animation = cast[uint32](frame) and 0xff
  else:
    kind = cast[uint32](int32(mob.getEntityTypeId())) and 0xff
    animation = cast[uint32](item.item.getAnimationFrameFor(mob))
  uint64(id or data) or (uint64(((animation and 0xff) shl 8) or kind) shl 32)

proc tessellateBlockItem(self: ItemInHandRenderer, blockTessellator: BlockTessellator, fullBlock: FullBlock) {.impl: "iteminhandrenderer_tessellateBlockItem".} =
  let tessellator = blockTessellator.getTessellator()
  tessellator.begin(0'i32)
  tessellator.voidBeginAndEndCalls(true)
  blockTessellator.appendTessellatedBlock(fullBlock)

proc tessellateTextureItem(self: ItemInHandRenderer, tessellator: TextureTessellator, mob: Mob, item: ItemInstance, frame: int32, a4: var uint16, a5: var uint16) {.impl: "iteminhandrenderer_tessellateTextureItem".} =
  var held: TextureUVCoordinateSet
  var icon: ptr TextureUVCoordinateSet
  if mob == nil:
    icon = item.getIcon(frame, false)
  else:
    held = mob.getItemInHandIcon(unsafeAddr item, 0'i32)
    icon = addr held
  if not self.minecraftGame.getTextures().isLoaded(icon.sourceFile):
    let width = float32(icon.texWidth)
    let u0 = round(icon.u0 * width)
    let u1 = round(width * icon.u1)
    let height = float32(icon.texHeight)
    let v0 = round(icon.v0 * height)
    let v1 = round(height * icon.v1)
    a5 = uint16((ftoi(u1) -% ftoi(u0)) and 0xffff)
    a4 = uint16((ftoi(v1) -% ftoi(v0)) and 0xffff)
    let group = self.minecraftGame.getTextures()
    var graphics = ItemRenderer.getGraphics(item).clone()
    let pair = group.getTexturePair(graphics)
    if pair == nil:
      let missing = group.getMissingTexture()
      if missing != nil:
        let image = (ptr TexturePair)(missing).textureData.getImage(0'u32)
        let description = image[].getImageDescription()
        tessellator.tessellate(image[], 0'i32, 0'i32, int32(description.width), int32(description.height), true, true, true)
    else:
      let image = pair.textureData.getImage(0'u32)
      tessellator.tessellate(image[], ftoi(u0) and 0xffff, ftoi(v0) and 0xffff, ftoi(u1) and 0xffff, ftoi(v1) and 0xffff, true, true, true)
    destruct(graphics)
  else:
    let pair = self.minecraftGame.getTextures().getTexturePair(icon.sourceFile)
    discard ImageUtils.uncompress(pair.textureData, false)
    let description = pair.textureData.getTextureDescription()
    a5 = uint16(description.width and 0xffff)
    a4 = uint16(description.height and 0xffff)
    if a4 > a5:
      a4 = a5
    let image = pair.textureData.getImage(0'u32)
    tessellator.tessellate(image[], 0'i32, 0'i32, int32(a5), int32(a4), true, true, true)

proc vrHandActive(self: ItemInHandRenderer): bool =
  if not self.clientInstance.isRealityFullVRMode():
    return false
  if not self.clientInstance.getOptions().getVRHandControlsItem():
    return false

  (int32(self.clientInstance.getHoloInput().unk294) and 0xff00) != 0

proc renderEmptyHand(self: ItemInHandRenderer, mref: var MatrixStackMatrixStackRef, player: LocalPlayer, h: float32, partialTicks: float32) =
  if player.unkfac or player.isInvisible():
    return
  let swing = player.getAttackAnim(partialTicks)
  let root = sqrt(swing)
  let pi = mthPi()
  let scale = mthSinScale()
  let s1 = mthTable(ftoi(pi * scale * (swing * swing)))
  let s2 = mthTable(ftoi(pi * swing * scale))
  let s3 = mthTable(ftoi(root * scale * pi))
  let dip = -0.3'f32 * s3
  matTranslate(mref.deref()[], dip, mthTable(ftoi(pi * (root + root) * scale)) * 0.4'f32, s2 * -0.4'f32)
  matTranslate(mref.deref()[], makeFullBlock(0x3f23d70b'u32), (h + -1'f32) * 0.6'f32 + -0.6'f32, makeFullBlock(0xbf3851eb'u32))
  var vr = false
  if self.vrHandActive():
    discard self.adjustHandPositionForVR(mref, false, 0'f32)
    matScale(mref.deref()[], 0.5'f32)
    vr = true
  glmRotate(mref.deref()[], 45'f32, 0, 1, 0)
  if vr:
    glmRotate(mref.deref()[], 40'f32, 0, 1, 0)
    glmRotate(mref.deref()[], 10'f32, 0, 0, 1)
    matTranslate(mref.deref()[], 0.9'f32 * s3, mthTable(ftoi((root + root) * mthPi() * mthSinScale())) * 0.3'f32, dip)
    glmRotate(mref.deref()[], s1 * 20'f32, 0, 1, 0)
    glmRotate(mref.deref()[], s3 * -30'f32, 0, 0, 1)
    block:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[12 + i] - m.m[i] * 0.45'f32
    if 0.01'f32 < swing:
      glmRotate(mref.deref()[], (1'f32 - swing) * 40'f32 + 20'f32, 0, 0, 1)
      glmRotate(mref.deref()[], swing * 20'f32, 0, 1, 0)
  else:
    glmRotate(mref.deref()[], s3 * 70'f32, 0, 1, 0)
    glmRotate(mref.deref()[], s1 * -20'f32, 0, 0, 1)
  block:
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[8 + i] * 3.5'f32 + m.m[12 + i] + (m.m[4 + i] * 3.6'f32 - m.m[i])
  glmRotate(mref.deref()[], 120'f32, 0, 0, 1)
  glmRotate(mref.deref()[], 200'f32, 1, 0, 0)
  glmRotate(mref.deref()[], -135'f32, 0, 1, 0)
  block:
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[i] * 5.6'f32 + m.m[12 + i]
  let renderer = EntityRenderDispatcher.getInstance().getRenderer(Entity(self.clientInstance.getLocalPlayer()))
  if renderer != nil:
    PlayerRenderer(renderer).renderRightHand(player, partialTicks)

proc renderHeldItem(self: ItemInHandRenderer, mref: var MatrixStackMatrixStackRef, player: LocalPlayer, a0: bool, h: float32, partialTicks: float32) =
  let useDuration = player.getItemUseDuration()
  var swing = 0'f32
  if self.item.item == Item.mBow or useDuration < 1:
    if useDuration < 1:
      swing = player.getAttackAnim(partialTicks)
  elif int32(self.item.getUseAnimation()) == 0:
    swing = player.getAttackAnim(partialTicks)
  let pi = mthPi()
  let scale = mthSinScale()
  let s1 = mthTable(ftoi(swing * pi * scale * swing))
  let s2 = mthTable(ftoi(swing * scale * pi))
  let s3 = mthTable(ftoi(pi * scale * sqrt(swing)))
  var vrItem = false
  if self.clientInstance.isRealityFullVRMode():
    if self.clientInstance.getOptions().getVRHandControlsItem():
      let holo = self.clientInstance.getHoloInput()
      if useDuration < 1 and (int32(holo.unk294) and 0xff00) != 0:
        if self.item.item != nil:
          vrItem = self.item.item.unk44
  self.setPlayerBob(self.clientInstance.getLocalPlayer(), partialTicks, mref.deref()[])
  var plain = true
  if useDuration < 1:
    matTranslate(mref.deref()[], -0.4'f32 * s3, mthTable(ftoi(sqrt(swing) * (pi + pi) * scale)) * 0.2'f32, s2 * -0.2'f32)
  else:
    let animation = int32(self.item.getUseAnimation())
    if animation == 1 or animation == 2:
      let remaining = player.getItemUseDuration()
      let maxDuration = self.item.getMaxUseDuration()
      let m = mref.deref()
      let t = (float32(remaining) - partialTicks) + 1'f32
      var frac = t / float32(maxDuration)
      var amplitude = 1'f32
      if not (float64(1'f32 - frac) > 0.2'f64):
        amplitude = 0'f32
      let bob = abs(mthTable(ftoi(t * 0.25'f32 * pi * scale + 16384'f32)) * 0.1'f32) * amplitude
      for i in 0 .. 3:
        m.m[12 + i] = bob * m.m[4 + i] + m.m[12 + i]
      frac = frac * frac * frac
      frac = frac * frac * frac
      let rest = 1'f32 - frac * frac * frac
      let x = 0.6'f32 * rest
      let y = -0.5'f32 * rest
      let moved = mref.deref()
      for i in 0 .. 3:
        moved.m[12 + i] = x * moved.m[i] + moved.m[12 + i] + y * moved.m[4 + i]
      glmRotate(mref.deref()[], 90'f32 * rest, 0, 1, 0)
      glmRotate(mref.deref()[], 10'f32 * rest, 1, 0, 0)
      glmRotate(mref.deref()[], rest * 30'f32, 0, 0, 1)
      plain = false
    if animation == 5:
      plain = false
  matTranslate(mref.deref()[], 0.56'f32, (h + -1'f32) * 0.6'f32 + -0.52'f32, makeFullBlock(0xbf3851eb'u32))
  if plain and self.vrHandActive():
    if self.adjustHandPositionForVR(mref, vrItem, s3):
      glmRotate(mref.deref()[], s1 * 10'f32, 0, 1, 0)
      glmRotate(mref.deref()[], 10'f32 * s3, 0, 0, 1)
      glmRotate(mref.deref()[], s3 * -80'f32, 1, 0, 0)
    plain = true
    if self.item.blockObj == nil and not vrItem:
      glmRotate(mref.deref()[], 45'f32, 0, 1, 0)
  else:
    glmRotate(mref.deref()[], 45'f32, 0, 1, 0)
    glmRotate(mref.deref()[], s1 * -20'f32, 0, 1, 0)
    glmRotate(mref.deref()[], -20'f32 * s3, 0, 0, 1)
    glmRotate(mref.deref()[], s3 * -80'f32, 1, 0, 0)
    plain = false
  matScale(mref.deref()[], 0.4'f32)
  if 0 < useDuration:
    let animation = int32(self.item.getUseAnimation())
    if animation == 5:
      let maxDuration = self.item.getMaxUseDuration()
      let remaining = player.getItemUseDuration()
      glmRotate(mref.deref()[], 0'f32, 1, 0, 0)
      let t = (-1'f32 + partialTicks + float32(maxDuration)) - float32(remaining)
      let half = 0.05'f32 * t
      var power = (t * 0.1'f32 + half * half) * 0.33333334'f32
      if not (power < 1'f32):
        power = 1'f32
      power = 1'f32 - power
      power = power * power * power
      power = power * power * power
      glmRotate(mref.deref()[], (1'f32 - power * power * power) * 45'f32, 0, 1, 0)
      glmRotate(mref.deref()[], 0'f32, 0, 0, 1)
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[12 + i] - m.m[i] * 1.5'f32
    elif animation == 4:
      if not plain:
        glmRotate(mref.deref()[], -18'f32, 0, 0, 1)
        glmRotate(mref.deref()[], -12'f32, 0, 1, 0)
        glmRotate(mref.deref()[], -8'f32, 1, 0, 0)
        let m = mref.deref()
        for i in 0 .. 3:
          m.m[12 + i] = m.m[i] * -0.9'f32 + m.m[12 + i] + m.m[4 + i] * 0.2'f32
      let maxDuration = self.item.getMaxUseDuration()
      let remaining = player.getItemUseDuration()
      let t = (-1'f32 + partialTicks + float32(maxDuration)) - float32(remaining)
      let half = 0.05'f32 * t
      var power = (t * 0.1'f32 + half * half) * 0.33333334'f32
      if not (power < 1'f32):
        power = 1'f32
      if 0.1'f32 < power:
        let m = mref.deref()
        let index = ftoi((t + -0.1'f32) * 1.3'f32 * mthSinScale())
        let shake = (-0.1'f32 + power) * 0.01'f32 * mthTable(index)
        for i in 0 .. 3:
          m.m[12 + i] = shake * m.m[4 + i] + m.m[12 + i]
      if not plain:
        let m = mref.deref()
        let pull = 0.1'f32 * power
        for i in 0 .. 3:
          m.m[12 + i] = pull * m.m[8 + i] + m.m[12 + i]
      glmRotate(mref.deref()[], -335'f32, 0, 0, 1)
      glmRotate(mref.deref()[], -50'f32, 0, 1, 0)
      block:
        let m = mref.deref()
        for i in 0 .. 3:
          m.m[12 + i] = m.m[4 + i] * 0.5'f32 + m.m[12 + i]
      block:
        let m = mref.deref()
        let stretch = power * 0.2'f32 + 1'f32
        for i in 0 .. 3:
          m.m[8 + i] = stretch * m.m[8 + i]
      block:
        let m = mref.deref()
        for i in 0 .. 3:
          m.m[12 + i] = m.m[12 + i] - m.m[4 + i] * 0.5'f32
      glmRotate(mref.deref()[], 50'f32, 0, 1, 0)
      glmRotate(mref.deref()[], 335'f32, 0, 0, 1)
  if self.clientInstance.getOptions().getBobView():
    let now = float32(getTimeS())
    let wave = sin(now + now)
    let m = mref.deref()
    let lift = 0.011'f32 * wave
    for i in 0 .. 3:
      m.m[12 + i] = lift * m.m[4 + i] + m.m[12 + i]
    glmRotate(mref.deref()[], wave * makeFullBlock(0x3e981063'u32), 1, 0, 0)
  if self.item.item.isMirroredArt():
    glmRotate(mref.deref()[], 180'f32, 0, 1, 0)
  self.renderItem(player, self.item, a0, partialTicks, vrItem, true)

proc render(self: ItemInHandRenderer, a0: bool, partialTicks: float32) {.impl: "iteminhandrenderer_render".} =
  var mref = worldStack().push()
  let oldHeight = self.oldHeight
  let height = self.height
  let player = self.clientInstance.getLocalPlayer()
  let pitch = player.rot.x
  let pitchOld = player.rotPrev.x
  self.renderOffhandItem(player, partialTicks)
  if self.item.getId() == int32(Item.mFilledMap.id):
    let swing = player.getAttackAnim(partialTicks)
    self.renderMapInHand(player, (pitch - pitchOld) * partialTicks + pitchOld, (1'f32 - oldHeight) + (oldHeight - height) * partialTicks, swing)
  else:
    let h = (height - oldHeight) * partialTicks + oldHeight
    if self.item.item == nil:
      self.renderEmptyHand(mref, player, h, partialTicks)
    else:
      self.renderHeldItem(mref, player, a0, h, partialTicks)
  let m = mref.deref()
  if self.item.item == nil:
    for i in 0 .. 3:
      m.m[12 + i] = m.m[i] * -0.4'f32 + m.m[12 + i] + m.m[4 + i] * 0.2'f32
  else:
    for i in 0 .. 3:
      m.m[12 + i] = m.m[4 + i] * -0.3'f32 + m.m[12 + i] + (m.m[8 + i] + m.m[i]) * 0.2'f32
  let hand = mref.deref()
  player.unk10ec = hand.m[12]
  player.unk10f0 = hand.m[13]
  player.unk10f4 = hand.m[14]
  destruct(mref)

proc renderMapInHand(self: ItemInHandRenderer, player: Player, a1: float32, a2: float32, a3: float32) {.impl: "iteminhandrenderer_renderMapInHand".} =
  let swingScale = MapConstants.MAP_SWING_POS_SCALE
  let pi = mthPi()
  let scale = mthSinScale()
  let rootPi = sqrt(a3) * pi
  let rootIndex = ftoi(scale * rootPi)
  let sRoot = mthTable(rootIndex)
  let sDouble = mthTable(ftoi((scale + scale) * rootPi))
  let sSwing = mthTable(ftoi(a3 * scale * pi))
  var mref = worldStack().push()
  matTranslate(mref.deref()[], sRoot * swingScale.x, sDouble * swingScale.y, sSwing * swingScale.z)
  let pitch = 1.1'f32 - a1 / MapConstants.MAP_PLAYER_PITCH_SCALE

  let clamped = if 1'f32 < pitch: 1'f32 else: maxss(0'f32, pitch)
  let scalePi = scale * pi
  let tilt = 0.5'f32 - mthTable(ftoi(clamped * scalePi + 16384'f32)) * 0.5'f32
  let handsPos = MapConstants.MAP_HANDS_POS
  translatePos(mref.deref()[], handsPos.x, handsPos.y, handsPos.z)
  block:
    let m = mref.deref()
    let lift = a2 * MapConstants.MAP_HANDS_HEIGHT_SCALE
    for i in 0 .. 3:
      m.m[12 + i] = lift * m.m[4 + i] + m.m[12 + i]
  block:
    let m = mref.deref()
    let lift = MapConstants.MAP_HANDS_TILT_SCALE * tilt
    for i in 0 .. 3:
      m.m[12 + i] = lift * m.m[4 + i] + m.m[12 + i]
  let handsRot = MapConstants.MAP_HANDS_ROT
  glmRotate(mref.deref()[], handsRot.y, 0, 1, 0)
  glmRotate(mref.deref()[], tilt * handsRot.z, 0, 0, 1)
  glmRotate(mref.deref()[], handsRot.x, 1, 0, 0)
  if not player.isInvisible():
    let renderer = EntityRenderDispatcher.getInstance().getRenderer(Entity(self.clientInstance.getLocalPlayer()))
    if renderer != nil:
      self.renderRightHand(PlayerRenderer(renderer), 1'f32)
      self.renderLeftHand(PlayerRenderer(renderer), 1'f32)
  var mapRef = worldStack().push()
  let sSquare = mthTable(ftoi(a3 * a3 * scalePi))
  let sAgain = mthTable(rootIndex)
  let swingRot = MapConstants.MAP_SWING_ROT
  glmRotate(mapRef.deref()[], sSquare * swingRot.y, 0, 1, 0)
  glmRotate(mapRef.deref()[], swingRot.z * sAgain, 0, 0, 1)
  glmRotate(mapRef.deref()[], sAgain * swingRot.x, 1, 0, 0)
  matScale(mapRef.deref()[], MapConstants.MAP_PRE_ROT_SCALE)
  let globalRot = MapConstants.MAP_GLOBAL_ROT
  glmRotate(mapRef.deref()[], globalRot.y, 0, 1, 0)
  glmRotate(mapRef.deref()[], globalRot.z, 0, 0, 1)
  glmRotate(mapRef.deref()[], globalRot.x, 1, 0, 0)
  let globalPos = MapConstants.MAP_GLOBAL_POS
  translatePos(mapRef.deref()[], globalPos.x, globalPos.y, globalPos.z)
  matScale(mapRef.deref()[], MapConstants.MAP_FINAL_SCALE)
  let level = self.clientInstance.getLevel()
  if level.doesMapExist(MapItem.getMapId(self.item)):
    let data = MapItem.getSavedData(self.item, self.clientInstance.getLevel())
    let markers = MapItem.doesDisplayPlayerMarkers(self.item)
    let renderer = EntityRenderDispatcher.getInstance().getRenderer(EntityRendererId(0x3b))
    if renderer != nil:
      var pos: BlockPos
      construct(pos, player.getPos())
      MapRenderer(renderer).render(player, pos, player.getRegion(), data, false, not markers)
  destruct(mapRef)
  destruct(mref)

proc applyPlayerBob(matrix: var Matrix, rot: Vec2, bob: Vec2, bobOld: Vec2, partialTicks: float32) =
  var swayX = ((rot.x - bobOld.x) + (bobOld.x - bob.x) * partialTicks) * 0.1'f32
  var swayY = ((rot.y - bobOld.y) + (bobOld.y - bob.y) * partialTicks) * 0.1'f32
  if 1'f32 < abs(swayX):
    swayX = sqrt(sqrt(abs(swayX))) * (if not (swayX >= 0'f32): -1'f32 else: 1'f32)
  if 1'f32 < abs(swayY):
    swayY = sqrt(sqrt(abs(swayY))) * (if not (swayY >= 0'f32): -1'f32 else: 1'f32)
  swayX = swayX + swayX
  swayY = swayY + swayY
  var angleX = maxss(swayX, -10'f32)
  if 10'f32 < swayX:
    angleX = 10'f32
  var angleY = maxss(-10'f32, swayY)
  if 10'f32 < swayY:
    angleY = 10'f32
  glmRotate(matrix, angleX, 1, 0, 0)
  glmRotate(matrix, angleY, 0, 1, 0)

proc setPlayerBob(self: ItemInHandRenderer, player: LocalPlayer, partialTicks: float32, matrix: var Matrix) {.impl: "iteminhandrenderer_setPlayerBob".} =
  let bob = player.getBob()[]
  let bobOld = player.getBobOld()[]
  applyPlayerBob(matrix, player.rot, bob, bobOld, partialTicks)

proc adjustHandPositionForVR(self: ItemInHandRenderer, matrix: var MatrixStackMatrixStackRef, a1: bool, a2: float32): bool {.impl: "iteminhandrenderer_adjustHandPositionForVR".} =
  let fromHand = self.clientInstance.getHoloInput().getTransform(TransformSpace(0x12), TransformSpace(0xf), TransformSpace(0))
  let toView = self.clientInstance.getHoloInput().getTransform(TransformSpace(0xf), TransformSpace(2), TransformSpace(0xe))
  let identity = Matrix.IDENTITY
  var flip: Matrix
  for i in 0 .. 3:
    flip.m[i] = makeFullBlock(0x33bbbd2e'u32) * identity.m[8 + i] - identity.m[i]
    flip.m[4 + i] = identity.m[4 + i]
    flip.m[8 + i] = identity.m[i] * makeFullBlock(0xb3bbbd2e'u32) - identity.m[8 + i]
    flip.m[12 + i] = identity.m[12 + i]
  var offset = identity
  var rotation = identity
  var scale = identity
  var twist = identity
  var adjusted = false
  let player = self.clientInstance.getLocalPlayer()
  let cosTilt = makeFullBlock(0x3f6c835e'u32)
  let sinTilt = makeFullBlock(0x3ec3ef16'u32)
  if self.item.blockObj == nil:
    if not a1:
      let isBow = self.item.item == Item.mBow
      var x = -0.08'f32
      var y = -0.08'f32
      var z = 0.08'f32
      if isBow:
        let bowOffset = ItemInHandRenderer.vrBowHandOffset
        x = bowOffset.x
        y = bowOffset.y
        z = bowOffset.z
      for i in 0 .. 3:
        offset.m[12 + i] = z * offset.m[8 + i] + x * offset.m[i] + y * offset.m[4 + i] + offset.m[12 + i]
      if player.getItemUseDuration() < 1:
        let angle = if isBow: makeFullBlock(0xbec90fdb'u32) else: makeFullBlock(0xbf490fdb'u32)
        let c = cos(angle)
        let s = sin(angle)
        let negS = -s
        for i in 0 .. 3:
          let up = twist.m[4 + i]
          let forward = twist.m[8 + i]
          twist.m[4 + i] = s * forward + up * c
          twist.m[8 + i] = c * forward + negS * up
      elif isBow:
        for i in 0 .. 3:
          let up = twist.m[4 + i]
          let forward = twist.m[8 + i]
          twist.m[8 + i] = forward * cosTilt + up * sinTilt
          twist.m[4 + i] = up * cosTilt - forward * sinTilt
  else:
    var mob: Mob = nil
    if Entity(player).hasCategory(EntityCategory(2)):
      mob = Mob(player)
    let call = self.getRenderCall(mob, self.item, 0'i32)
    if call != nil and call.unk80:
      let cosLean = makeFullBlock(0x3f708fb2'u32)
      let sinLean = makeFullBlock(0x3eaf1d43'u32)
      let sinLeanUp = makeFullBlock(0x3eaf1d44'u32)
      for i in 0 .. 3:
        offset.m[12 + i] = (offset.m[i] * -0.11'f32 + offset.m[12 + i]) - offset.m[4 + i] * 0.03'f32
      let angle = a2 * makeFullBlock(0x3fb2b8c2'u32)
      let c = cos(angle)
      let s = sin(angle)
      let negS = -s
      for i in 0 .. 3:
        let right = rotation.m[i]
        let up = rotation.m[4 + i]
        let forward = rotation.m[8 + i]
        let p = right * cosLean - forward * sinLean
        let q = forward * cosLean + right * sinLean
        let r = s * q + up * c
        let u = c * q + negS * up
        let v = u * sinLean + p * cosLean
        let n = u * cosLean - p * sinLean
        if a1:
          rotation.m[i] = v
          rotation.m[4 + i] = r
          rotation.m[8 + i] = n
        else:
          rotation.m[4 + i] = n * sinTilt + r * cosTilt
          let w = n * cosTilt - r * sinTilt
          rotation.m[i] = w * cosLean + v * sinLeanUp
          rotation.m[8 + i] = w * sinLeanUp - v * cosLean
      adjusted = not a1
    for i in 0 .. 11:
      scale.m[i] = scale.m[i] * 0.35'f32
  let target = matrix.deref()
  var combined = glmMul(toView, fromHand)
  combined = glmMul(combined, rotation)
  combined = glmMul(combined, offset)
  combined = glmMul(combined, flip)
  combined = glmMul(combined, twist)
  combined = glmMul(combined, scale)
  target[] = combined
  if adjusted:
    let m = matrix.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[i] * makeFullBlock(0xbd999998'u32) + m.m[8 + i] * 0.1'f32 + m.m[12 + i] + m.m[4 + i] * 0.245'f32
    glmRotate(matrix.deref()[], -335'f32, 0, 0, 1)
    glmRotate(matrix.deref()[], -50'f32, 0, 1, 0)
  not adjusted

proc itemPlaced(self: ItemInHandRenderer) {.impl: "iteminhandrenderer_itemPlaced".} =
  self.height = 0

proc itemUsed(self: ItemInHandRenderer) {.impl: "iteminhandrenderer_itemUsed".} =
  self.height = 0

proc onAppSuspended(self: ItemInHandRenderer) {.impl: "iteminhandrenderer_onAppSuspended".} =
  for call in self.renderCalls.mvalues:
    destruct(call.texture)
    destruct(call.mesh)
  self.renderCalls.clear()

proc onActiveResourcePacksChanged(self: ItemInHandRenderer) {.impl: "iteminhandrenderer_onActiveResourcePacksChanged".} =
  for call in self.renderCalls.mvalues:
    destruct(call.texture)
    destruct(call.mesh)
  self.renderCalls.clear()

proc getRenderCallAtFrame(self: ItemInHandRenderer, item: ItemInstance, frame: int32): ptr RenderCall {.impl: "iteminhandrenderer_getRenderCallAtFrame".} =
  var data = 0'u32
  if item.valid and item.isStackedByData():
    data = uint32(cast[uint16](int16(item.getAuxValue()))) shl 16
  let id = cast[uint32](item.getId())
  let key = uint64(id or data) or (uint64((cast[uint32](frame) and 0xff) shl 8) shl 32)
  let found = self.renderCalls.getPtr(key)
  if found != nil:
    return found
  self.rebuildItem(nil, item, frame)

proc renderRightHand(self: ItemInHandRenderer, renderer: PlayerRenderer, partialTicks: float32) {.impl: "iteminhandrenderer_renderRightHand".} =
  var mref = worldStack().push()
  let matrix = mref.deref()
  let rot = MapConstants.MAP_RIGHTHAND_ROT
  glmRotate(matrix[], rot.y, 0, 1, 0)
  glmRotate(matrix[], rot.x, 1, 0, 0)
  glmRotate(matrix[], rot.z, 0, 0, 1)
  let pos = MapConstants.MAP_RIGHTHAND_POS
  for i in 0 .. 3:
    matrix.m[12 + i] = pos.y * matrix.m[4 + i] + matrix.m[12 + i] + pos.z * matrix.m[8 + i] + pos.x * matrix.m[i]
  renderer.renderRightHand(self.clientInstance.getLocalPlayer(), partialTicks)
  destruct(mref)

proc renderLeftHand(self: ItemInHandRenderer, renderer: PlayerRenderer, partialTicks: float32) {.impl: "iteminhandrenderer_renderLeftHand".} =
  var mref = worldStack().push()
  let matrix = mref.deref()
  let rot = MapConstants.MAP_LEFTHAND_ROT
  glmRotate(matrix[], rot.y, 0, 1, 0)
  glmRotate(matrix[], rot.x, 1, 0, 0)
  glmRotate(matrix[], rot.z, 0, 0, 1)
  let pos = MapConstants.MAP_LEFTHAND_POS
  for i in 0 .. 3:
    matrix.m[12 + i] = pos.y * matrix.m[4 + i] + matrix.m[12 + i] + pos.z * matrix.m[8 + i] + pos.x * matrix.m[i]
  renderer.renderLeftHand(self.clientInstance.getLocalPlayer(), partialTicks)
  destruct(mref)

proc renderMapHands(self: ItemInHandRenderer, player: Player) {.impl: "iteminhandrenderer_renderMapHands".} =
  if not player.isInvisible():
    let renderer = EntityRenderDispatcher.getInstance().getRenderer(Entity(self.clientInstance.getLocalPlayer()))
    if renderer != nil:
      self.renderRightHand(PlayerRenderer(renderer), 1'f32)
      self.renderLeftHand(PlayerRenderer(renderer), 1'f32)
