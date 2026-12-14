import gamemath
import gfxentitytypes
import ../models/gfxmodelstypes
import api

var
  atlasPositions: array[407, int16] = [
    -1'i16, 7, 9, 8, 0, 5, -2, -1, -1, -1, -1, -1, 14, 15, 39, 38,
    37, -2, -2, -1, 49, 41, 46, -1, -2, -1, -1, -1, -1, -1, 246, -1,
    -1, -1, -1, -2, -1, 137, 138, 139, 140, 43, 44, -1, -2, 6, 76, 71,
    4, 47, 129, -1, -1, 22, 74, -1, 40, 45, 72, -1, -1, 75, -1, -1,
    -1, 128, -1, 21, -1, -1, -1, -1, -1, 42, -1, -1, -1, -1, -1, -1,
    48, 77, 10, 244, -1, 69, -1, 20, -1, 50, -1, -1, -1, -1, -1, -1,
    68, -1, -2, -1, -1, -1, 130, 78, -1, -1, -1, 70, 23, 25, -1, -1,
    19, -1, 26, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    24, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -2, 27, -1, 30, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, 73, -1, 51, -1, -1, -1, -1, -1, 82, -1, -1,
    183, 182, 184, 242, 245, 152, 199, -2, 162, 159, 158, 151, 194, 175, 173, 176,
    195, 179, 178, 180, 196, 186, 185, 187, 174, 204, 203, 197, 190, 189, 191, 198,
    200, 237, 177, 181, 148, 188, 192, 145, 238, 243, 207, 209, 210, 211, -1, -1,
    -1, -1, 212, 213, 214, 215, 216, 217, 218, 219, 220, 221, 222, 223, 201, 165,
    166, 136, -1, 153, 134, -2, -1, -1, -1, -1, -1, -1, 235, -1, 208, -1,
    168, 167, 141, 233, 234, -1, -1, -1, 150, -1, -1, -1, 236, -1, -1, -2,
    232, 240, 149, 135, -1, -1, -1, 193, 205, -1, 146, 169, 170, 171, 172, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -2,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, 164, 206]
  atlasAux6: array[16, int16] = [
    142'i16, 143, 144, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
  atlasAux11: array[16, int16] = [
    16'i16, 17, 18, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
  atlasAux12: array[16, int16] = [
    79'i16, 80, 81, -1, 79, 80, 81, -1, 79, 80, 81, -1, 79, 80, 81, -1]
  atlasAux18: array[16, int16] = [
    11'i16, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
  atlasAux23: array[16, int16] = [
    52'i16, 59, 58, 57, 56, 55, 54, 53, 67, 66, 65, 64, 63, 62, 61, 60]
  atlasAux2c: array[16, int16] = [
    28'i16, 32, 30, 29, 31, 33, 82, -1, -1, -1, -1, -1, -1, -1, -1, -1]
  atlasAux62: array[16, int16] = [
    1'i16, 2, 3, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
  atlasAux9b: array[16, int16] = [
    34'i16, 36, 35, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
  atlasAux107: array[16, int16] = [
    241'i16, 160, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
  atlasAux145: array[16, int16] = [
    131'i16, 239, -1, -1, -1, -1, -1, -1, 132, -1, 133, -1, -1, -1, -1, -1]
  atlasAux15f: array[16, int16] = [
    -1'i16, 161, 163, -1, 202, 224, 225, -1, -1, 226, 227, 228, 229, 230, 231, 147]
  atlasAux17f: array[16, int16] = [
    -1'i16, -1, -1, -1, -1, -1, -1, -1, -1, -1, 154, 155, 156, 157, -1, -1]

proc assignGraphics(target: MceTexturePtr, group: MceTextureGroup, path: string) =
  var loaded = group.getTexture(ResourceLocation(path: path), false)
  var copy = newMceTexturePtr(loaded)
  target.assign(copy)
  destruct(copy)
  destruct(loaded)

proc loadItemGraphics(self: ItemRenderer) {.impl: "itemrenderer_loadItemGraphics".} =
  if ItemRenderer.mItemGraphics.len != 0:
    return
  for i in 0 ..< 0x200:
    ItemRenderer.mItemGraphics.add newMceTexturePtr()
  let clockPair = self.textureGroup.getTexturePair(ResourceLocation(path: "textures/items/watch_atlas"))
  let compassPair = self.textureGroup.getTexturePair(ResourceLocation(path: "textures/items/compass_atlas"))
  discard ImageUtils.uncompress(clockPair.textureData, false)
  discard ImageUtils.uncompress(compassPair.textureData, false)
  assignGraphics(ItemRenderer.mItemGraphics[Item.mClock.id], self.textureGroup, "textures/items/watch_atlas")
  ClockItem(Item.mClock).populateFrames(clockPair.textureData.getImage(0)[])
  assignGraphics(ItemRenderer.mItemGraphics[Item.mCompass.id], self.textureGroup, "textures/items/compass_atlas")
  CompassItem(Item.mCompass).populateFrames(compassPair.textureData.getImage(0)[])

  var filled = 0'i32
  for graphics in ItemRenderer.mItemGraphics:
    if not graphics.toBool():
      if filled < 0x100:
        assignGraphics(graphics, self.textureGroup, "atlas.terrain")
      else:
        assignGraphics(graphics, self.textureGroup, "atlas.items")
      inc filled

proc createSingleton(T: typedesc[ItemRenderer], dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "itemrenderer_createSingleton".} =
  if ItemRenderer.instance == nil:
    let created = newItemRenderer(dispatcher, textures)
    let old = ItemRenderer.instance
    ItemRenderer.instance = created
    if old != nil:
      old.destruct()

proc getInstance(T: typedesc[ItemRenderer]): ItemRenderer {.impl: "itemrenderer_getInstance".} =
  ItemRenderer.instance

proc getGraphics(T: typedesc[ItemRenderer], item: ItemInstance): MceTexturePtr {.impl: "itemrenderer_getGraphics".} =
  ItemRenderer.instance.loadItemGraphics()
  ItemRenderer.mItemGraphics[item.getId()]

proc getGraphics(T: typedesc[ItemRenderer], item: Item): MceTexturePtr {.impl: "itemrenderer_getGraphicsV2".} =
  ItemRenderer.instance.loadItemGraphics()
  ItemRenderer.mItemGraphics[item.id]

proc forceGraphicsLoad(T: typedesc[ItemRenderer]) {.impl: "itemrenderer_forceGraphicsLoad".} =
  if ItemRenderer.instance == nil: return
  ItemRenderer.instance.loadItemGraphics()

proc construct(self: ItemRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "itemrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.blockTessellator = newBlockTessellator(Tessellator.instance, nil)
  self.graphicsLoaded = false
  let common = MceRenderMaterialGroup.common
  self.materials[0] = newMceMaterialPtr(common, "ui_fill_color")
  self.materials[1] = newMceMaterialPtr(common, "ui_textured")
  self.materials[2] = newMceMaterialPtr(common, "ui_texture_and_color_tint")
  self.materials[3] = newMceMaterialPtr(common, "ui_fill_stencil")
  self.materials[4] = newMceMaterialPtr(common, "ui_item_glint")
  let switchable = MceRenderMaterialGroup.switchable
  self.materials[5] = newMceMaterialPtr(switchable, "entity_alphatest_change_color")
  self.materials[6] = newMceMaterialPtr(switchable, "entity_alphatest_change_color_glint")
  self.unk124 = newMceTexturePtr(textures, ResourceLocation(path: "textures/gui/icons"), false)
  if not self.graphicsLoaded:
    for i in 0 ..< 16:
      let r = Math.random()
      self.randomOffsets[i] = r + r + -1'f32
    self.unk54 = 1.05'f32
    self.graphicsLoaded = true

proc destruct(self: ItemRenderer) {.impl: "itemrenderer_destruct".} =
  destruct(self.unk124)
  for i in countdown(6, 0):
    destruct(self.materials[i])
  if self.blockTessellator != nil:
    self.blockTessellator.destruct()
  self.blockTessellator = nil
  EntityRenderer_destruct(self)

proc render(self: ItemRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "itemrenderer_render".} =
  let itemEntity = ItemEntity(entity)
  template item: untyped = itemEntity.item
  var mref = worldStack().push()
  var bob = 0'f32
  var spin = 0'f32
  if not itemEntity.fromFishing:
    let age = float32(itemEntity.unkd10) + partialTicks
    bob = mthSin(age * 0.1'f32 + itemEntity.bobOffs) * 0.1'f32 + 0.1'f32
    spin = (age * 0.05'f32 + itemEntity.bobOffs) * mthRadDeg()
  var count = 4'i32
  if item.count <= 0x14:
    count = 3
    if item.count <= 5:
      count = int32(item.count > 1) + 1
  matTranslate(mref.deref()[], pos.x, bob + pos.y, pos.z)
  let blockObj = item.blockObj
  if blockObj == nil and item.item == nil:
    destruct(mref)
    return
  var shape = 0'i32
  if blockObj != nil:
    shape = int32(BlockGraphics.mBlocks[blockObj.blockId.value].getBlockShape())
  elif item.item != nil:
    shape = item.item.getBlockShape()
  let blockLike = BlockTessellator.canRender(BlockShape(shape))
  let oldScale = entity.unkd0
  let scale = (entity.unkcc - oldScale) * partialTicks + oldScale
  if not blockLike:
    if item.item != nil:
      let frame = item.item.getAnimationFrameFor(entity.getLevel().getPrimaryLocalPlayer())
      let icon = item.getIcon(frame, false)
      let u0 = icon.u0
      let v0 = icon.v0
      let u1 = icon.u1
      let v1 = icon.v1
      let tessellator = Tessellator.instance
      tessellator.begin(count * 4)
      tessellator.normal(Vec3(x: -Vec3.UNIT_Z.x, y: -Vec3.UNIT_Z.y, z: -Vec3.UNIT_Z.z))
      for i in 0 ..< count:
        if i > 0:
          tessellator.setOffset(Vec3(
            x: self.randomOffsets[i * 3] * 0.3'f32,
            y: self.randomOffsets[i * 3 + 1] * 0.3'f32,
            z: self.randomOffsets[i * 3 + 2] * 0.3'f32))
        tessellator.vertexUV(0.5'f32, 0.75'f32, 0'f32, u0, v0)
        tessellator.vertexUV(0.5'f32, -0.25'f32, 0'f32, u0, v1)
        tessellator.vertexUV(-0.5'f32, -0.25'f32, 0'f32, u1, v1)
        tessellator.vertexUV(-0.5'f32, 0.75'f32, 0'f32, u1, v0)
      ItemRenderer.instance.loadItemGraphics()
      let texture = ItemRenderer.mItemGraphics[item.getId()]
      matScale(mref.deref()[], 0.5'f32)
      let offset = EntityRenderDispatcher.getOffset()
      let camera = EntityRenderDispatcher.getCameraPos()
      let toCamera = Vec3(
        x: (-pos.x - offset.x) + camera.x,
        y: (-pos.y - offset.y) + camera.y,
        z: (-pos.z - offset.z) + camera.z)
      let rotation = MceMathUtility.getRotationFromNegZToVector(toCamera)
      glmRotate(mref.deref()[], -(rotation.y * mthRadDeg()), 0, 1, 0)
      matScale(mref.deref()[], scale)
      let tint = item.item.getColor(item)
      let tintable = item.item.isTintable()
      if item.isGlint():
        EntityShaderManager(self).setupFoilShaderParameters(entity, tint, icon[], partialTicks)
        let material = if tintable: self.materials[6] else: self.unk64
        if BaseEntityRenderer(self).forceTessellateIntercept():
          tessellator.triggerIntercept(material, texture)
        else:
          tessellator.draw(material, texture, self.unk70)
      else:
        EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, tint, partialTicks, false)
        let material = if tintable: self.materials[5] else: self.unk58
        if BaseEntityRenderer(self).forceTessellateIntercept():
          tessellator.triggerIntercept(material, texture)
        else:
          tessellator.draw(material, texture)
      tessellator.setOffset(Vec3.ZERO)
    destruct(mref)
    return
  glmRotate(mref.deref()[], spin, 0, 1, 0)
  let blockScale = if cast[uint32](shape - 1) < 2 or shape == 0x53: 0.5'f32 else: 0.25'f32
  var centered = false
  if shape == 0x16:
    centered = blockObj.blockId.value == Block.mShulkerBox.blockId.value
  elif shape == 0x53 and not itemEntity.fromFishing:
    centered = true
  if centered:
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] - (m.m[8 + i] + m.m[i] + m.m[4 + i]) * 0.125'f32
  matScale(mref.deref()[], blockScale)
  if itemEntity.fromFishing:
    let offsetShape = cast[uint32](shape - 0x15)
    if (shape or 1) == 0xb or
        (offsetShape < 0x17 and ((0x400801'u32 shr offsetShape) and 1) != 0) or
        blockObj.isType(Block.mWoodButton) or blockObj.isType(Block.mStoneButton):
      glmRotate(mref.deref()[], 90'f32, 0, 1, 0)
    if shape == 0x20 or blockObj.isType(Block.mWoodButton) or blockObj.isType(Block.mStoneButton):
      var bounds = initAABB()
      bounds = blockObj.getVisualShape(cast[uint8](item.getAuxValue() and 0xff), bounds, false)
      let center = bounds.getCenter()
      matTranslate(mref.deref()[], -center.x, -center.y, -center.z)
  let spread = 0.2'f32 / blockScale
  for i in 0 ..< count:
    var copyRef = worldStack().push()
    if i > 0:
      matTranslate(copyRef.deref()[],
        self.randomOffsets[i * 3] * spread,
        self.randomOffsets[i * 3 + 1] * spread,
        self.randomOffsets[i * 3 + 2] * spread)
    matScale(copyRef.deref()[], scale)
    self.dispatcher.getItemInHandRenderer().renderItem(entity, item, false, partialTicks, false, false)
    self.dispatcher.getItemInHandRenderer().renderItem(entity, item, true, partialTicks, false, false)
    destruct(copyRef)
  destruct(mref)

proc renderGuiItemNew(self: ItemRenderer, item: ItemInstance, a1: int32, x: float32, y: float32, a4: float32, a5: float32, a6: float32, a7: bool) {.impl: "itemrenderer_renderGuiItemNew".} =
  let blockObj = item.blockObj
  if blockObj != nil:
    let shape = BlockGraphics.mBlocks[blockObj.blockId.value].getBlockShape()
    if BlockTessellator.canRender(shape):

      self.renderGuiItemInChunk(ItemRenderChunkType(6), item, x, y, a5, 0'f32, a6, 0'i32, true)
      return
  else:
    discard BlockTessellator.canRender(BlockShape(item.item.getBlockShape()))
  if item.item == nil:
    return
  var color: int32
  if blockObj != nil:
    color = blockObj.getColor(int32(cast[int16](item.getAuxValue()))) and 0xffffff'i32
  else:
    color = item.item.getColor(item).toARGB()
  var glint = 1'i32
  if not a7:
    glint = int32(item.isGlint())
  ItemRenderer.instance.loadItemGraphics()
  let texture = ItemRenderer.mItemGraphics[item.getId()]
  let left = x + -1'f32
  var top = y + 1'f32
  top = float32(item.item.getIconYOffset()) + top
  let icon = item.getIcon(a1, false)
  self.iconBlit(texture, left, top, icon[], 16'f32, 16'f32, a5, 1'f32, color, a6, IconBlitGlint(glint))

proc renderGuiItemInChunk(self: ItemRenderer, chunkType: ItemRenderChunkType, item: ItemInstance, x: float32, y: float32, a4: float32, a5: float32, a6: float32, a7: int32, a8: bool) {.impl: "itemrenderer_renderGuiItemInChunk".} =
  if not item.valid or item.item == nil or item.isNull():
    return
  let kind = int32(chunkType)
  let blockObj = item.blockObj
  if blockObj == nil:
    discard item.item.getBlockShape()
  else:
    let shape = BlockGraphics.mBlocks[blockObj.blockId.value].getBlockShape()
    if BlockTessellator.canRender(shape):
      if kind != 6 and kind != 0:
        return
      let grow = -1'f32 + a6
      let tessellator = Tessellator.instance
      tessellator.setOffset(Vec3(
        x: (x + 1'f32) + -6'f32 * grow,
        y: (y + 13'f32) + grow * 4'f32,
        z: -10'f32))
      let scale = a6 * 9'f32
      tessellator.scale3d(scale, scale, scale)
      tessellator.tilt()
      var data = 0'u8
      if cast[int16](item.getAuxValue()) >= 0:
        data = cast[uint8](item.getAuxValue() and 0xff)
      let fullBlock = FullBlock(id: blockObj.blockId, data: data)
      var atlas = EntityRenderer(self).getAtlasTexture()
      self.blockTessellator.renderGuiBlock(fullBlock, atlas, a4, 0'f32)
      destruct(atlas)
      tessellator.resetScale()
      tessellator.resetTilt()
      tessellator.setOffset(Vec3.ZERO)
      return
  if item.item == nil or kind == 0:
    return
  if kind != 6:
    if kind == 2 and blockObj != nil:
      return
    if kind == 1 and blockObj == nil:
      return
    if (kind == 5 or kind == 3) and not item.isGlint():
      return
  var color: int32
  if blockObj != nil:
    color = blockObj.getColor(int32(cast[int16](item.getAuxValue())))
  else:
    color = item.item.getColor(item).toARGB()
  var inventory = true
  if a8:
    inventory = not item.item.animatesInToolbar
  let icon = item.getIcon(a7, inventory)
  var glint = 2'i32
  if kind != 5:
    if kind == 4:
      glint = 1
    else:
      glint = int32(item.isGlint())
  self.iconBlit(self.unk124, x, y, icon[], 16'f32, 16'f32, a4, 1'f32, color, a6, IconBlitGlint(glint))

proc iconBlit(self: ItemRenderer, texture: MceTexturePtr, x: float32, y: float32, uv: TextureUVCoordinateSet, a4: float32, a5: float32, a6: float32, a7: float32, a8: int32, a9: float32, glint: IconBlitGlint) {.impl: "itemrenderer_iconBlit".} =
  let u0 = uv.u0
  let v0 = uv.v0
  let u1 = uv.u1
  let v1 = uv.v1
  let tessellator = tessInstance()
  tessellator.begin(4'i32)
  if a8 == -1'i32:
    tessellator.color(a6, a6, a6, a7)
  else:
    let argb = cast[uint32](a8)
    let red = minss(maxss(float32((argb shr 16) and 0xff) * (1'f32 / 255'f32) * a6, 0'f32), 1'f32)
    let green = minss(maxss(float32((argb shr 8) and 0xff) * (1'f32 / 255'f32) * a6, 0'f32), 1'f32)
    let blue = minss(maxss(float32(argb and 0xff) * (1'f32 / 255'f32) * a6, 0'f32), 1'f32)
    tessellator.color(Color(r: red, g: green, b: blue, a: a7))
  let growX = a4 * 0.5'f32 * (a9 + -1'f32)
  let growY = 0.5'f32 * a5 * (a9 + -1'f32)
  let left = x - growX
  let bottom = a5 + y + growY
  tessellator.vertexUV(left, bottom, 0'f32, u0, v1)
  let right = a4 + x + growX
  tessellator.vertexUV(right, bottom, 0'f32, u1, v1)
  let top = y - growY
  tessellator.vertexUV(right, top, 0'f32, u1, v0)
  tessellator.vertexUV(left, top, 0'f32, u0, v0)
  case int32(glint)
  of 2:
    tessellator.draw(self.materials[3])
  of 1:
    EntityShaderManager(self).setupFoilShaderParameters(uv)
    tessellator.draw(self.materials[4], texture, EntityRenderer(self).unk70)
  of 0:
    tessellator.draw(self.materials[2], texture)
  else:
    discard

proc renderGuiItemDecorations(self: ItemRenderer, item: ItemInstance, x: float32, y: float32) {.impl: "itemrenderer_renderGuiItemDecorations".} =
  if not (item.valid and item.item != nil and not item.isNull() and item.count != 0):
    return
  if not item.isDamaged():
    return
  let scaled = float32(cast[int16](item.getDamageValue())) * 13'f32
  let width = floor(13.5'f32 - scaled / float32(cast[int16](item.getMaxDamage())))
  let fade = float32(cast[int16](item.getDamageValue())) * -255'f32
  let green = floor(fade / float32(cast[int16](item.getMaxDamage())) + 255.5'f32)
  let tessellator = Tessellator.instance
  let red = 0xff'i32 -% ftoi(green)
  let left = 2'f32 + x
  let top = 13'f32 + y
  tessellator.begin(4)
  tessellator.color(0'i32)
  tessellator.vertex(left, top, 0'f32)
  let bottom = y + 14'f32
  tessellator.vertex(left, bottom, 0'f32)
  let right = 15'f32 + x
  tessellator.vertex(right, bottom, 0'f32)
  tessellator.vertex(right, top, 0'f32)
  tessellator.draw(ScreenRenderer.singleton()[].getMaterial(ScreenRendererScreenMaterial(2)))
  tessellator.begin(4)
  tessellator.color(((red div 4) shl 16) or 0x3f00'i32)
  tessellator.vertex(left, top, 0'f32)
  tessellator.vertex(left, bottom, 0'f32)
  tessellator.vertex(x + 14'f32, bottom, 0'f32)
  tessellator.vertex(x + 14'f32, top, 0'f32)
  tessellator.draw(ScreenRenderer.singleton()[].getMaterial(ScreenRendererScreenMaterial(2)))
  tessellator.begin(4)
  tessellator.color((ftoi(green) shl 8) or (red *% 0x10000'i32))
  tessellator.vertex(left, top, 0'f32)
  tessellator.vertex(left, bottom, 0'f32)
  tessellator.vertex(left + width, bottom, 0'f32)
  tessellator.vertex(left + width, top, 0'f32)
  tessellator.draw(ScreenRenderer.singleton()[].getMaterial(ScreenRendererScreenMaterial(2)))

proc fillRect(self: ItemRenderer, tessellator: Tessellator, x: float32, y: float32, w: float32, h: float32, color: int32) {.impl: "itemrenderer_fillRect".} =
  tessellator.begin(4)
  tessellator.color(color)
  tessellator.vertex(x, y, 0'f32)
  tessellator.vertex(x, h + y, 0'f32)
  tessellator.vertex(x + w, h + y, 0'f32)
  tessellator.vertex(x + w, y, 0'f32)
  tessellator.draw(ScreenRenderer.singleton()[].getMaterial(ScreenRendererScreenMaterial(2)))

proc blit(self: ItemRenderer, texture: MceTexturePtr, a1: float32, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32) {.impl: "itemrenderer_blit".} =
  let tessellator = Tessellator.instance
  tessellator.begin(4)
  let u0 = a3 * 0.00390625'f32
  let v1 = (a6 + a4) * 0.00390625'f32
  tessellator.vertexUV(a1, a6 + a2, 0'f32, u0, v1)
  let u1 = (a5 + a3) * 0.00390625'f32
  tessellator.vertexUV(a5 + a1, a6 + a2, 0'f32, u1, v1)
  let v0 = a4 * 0.00390625'f32
  tessellator.vertexUV(a5 + a1, a2, 0'f32, u1, v0)
  tessellator.vertexUV(a1, a2, 0'f32, u0, v0)
  tessellator.draw(self.materials[1], texture)

proc getAtlasPos(self: ItemRenderer, item: ptr ItemInstance): int32 {.impl: "itemrenderer_getAtlasPos".} =
  let id = item[].getId()
  result = -1
  if id < 0 or cast[uint32](id) >= 0x197:
    return
  result = int32(atlasPositions[id])
  if result != -2:
    return
  let table = case id
    of 0x6: addr atlasAux6
    of 0x11: addr atlasAux11
    of 0x12: addr atlasAux12
    of 0x18: addr atlasAux18
    of 0x23: addr atlasAux23
    of 0x2c: addr atlasAux2c
    of 0x62: addr atlasAux62
    of 0x9b: addr atlasAux9b
    of 0x107: addr atlasAux107
    of 0x145: addr atlasAux145
    of 0x15f: addr atlasAux15f
    of 0x17f: addr atlasAux17f
    else: nil
  if table == nil:
    return -1
  result = int32(table[][item[].getAuxValue() and 0xf])
