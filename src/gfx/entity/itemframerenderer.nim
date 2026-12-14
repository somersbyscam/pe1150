import gamemath
import gfxentitytypes
import ../models/gfxmodelstypes
import api

func uv(face: int8, u0, v0, u1, v1: float32): ItemFrameRendererFaceUV =
  ItemFrameRendererFaceUV(face: face, u0: u0, v0: v0, u1: u1, v1: v1)

const
  frameBottomFaces = [
    uv(0, 2, 0, 14, 1), uv(1, 2, 15, 14, 16), uv(2, 2, 13, 14, 14),
    uv(3, 2, 13, 14, 14), uv(4, 15, 13, 16, 14), uv(5, 0, 13, 1, 14)]
  frameTopFaces = [
    uv(0, 2, 0, 14, 1), uv(1, 2, 15, 14, 16), uv(2, 2, 2, 14, 3),
    uv(3, 2, 2, 14, 3), uv(4, 15, 2, 16, 3), uv(5, 0, 2, 1, 3)]
  frameLeftFaces = [
    uv(2, 13, 3, 14, 13), uv(3, 2, 3, 3, 13), uv(4, 15, 3, 16, 13), uv(5, 0, 3, 1, 13)]
  frameRightFaces = [
    uv(2, 2, 3, 3, 13), uv(3, 13, 3, 14, 13), uv(4, 15, 3, 16, 13), uv(5, 0, 3, 1, 13)]
  frameBackFaces = [
    uv(2, 3, 3, 13, 13), uv(3, 3, 3, 13, 13)]
  mapFrameBottomFaces = [
    uv(0, 0, 0, 16, 1), uv(1, 0, 15, 16, 16), uv(2, 0, 15, 16, 16),
    uv(3, 0, 15, 16, 16), uv(4, 15, 15, 16, 16), uv(5, 0, 15, 1, 16)]
  mapFrameTopFaces = [
    uv(0, 0, 0, 16, 1), uv(1, 0, 15, 16, 16), uv(2, 0, 0, 16, 1),
    uv(3, 0, 0, 16, 1), uv(4, 15, 0, 16, 1), uv(5, 0, 0, 1, 1)]
  mapFrameLeftFaces = [
    uv(2, 15, 1, 16, 15), uv(3, 0, 1, 1, 15), uv(4, 15, 1, 16, 15), uv(5, 0, 1, 1, 15)]
  mapFrameRightFaces = [
    uv(2, 0, 1, 1, 15), uv(3, 15, 1, 16, 15), uv(4, 15, 1, 16, 15), uv(5, 0, 1, 1, 15)]
  mapFrameBackFaces = [
    uv(2, 1, 1, 15, 15), uv(3, 1, 1, 15, 15)]

proc construct(self: ItemFrameRenderer, textures: MceTextureGroup) {.impl: "itemframerenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.listener = newAppPlatformListener()
  for i in 0 .. 3:
    construct(self.meshes[i])
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.common, "selection_overlay")
  self.frameUV = BlockGraphics.getTextureUVCoordinateSet("itemframe_background", 0, 0)
  var loaded = textures.getTexture(ResourceLocation(path: "atlas.terrain"), false)
  ItemFrameRenderer.atlasTexture.assign(loaded)
  destruct(loaded)

proc onAppSuspended(self: ItemFrameRenderer) {.impl: "itemframerenderer_onAppSuspended".} =
  self.meshes[3].reset()
  self.meshes[2].reset()
  self.meshes[1].reset()
  self.meshes[0].reset()

proc render(self: ItemFrameRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "itemframerenderer_render".} =
  let frame = ItemFrameBlockEntity(entity)
  var mref = worldStack().push()
  matTranslate(mref.deref()[], pos.x + 0.5'f32, pos.y + 0.5'f32, 0.5'f32 + pos.z)
  var angle: float32
  if a3 == 1:
    angle = 270'f32
  elif a3 == 2:
    angle = 0'f32
  elif a3 == 3:
    angle = 180'f32
  else:
    angle = 90'f32
  glmRotate(mref.deref()[], angle, 0, 1, 0)
  block:
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] - (m.m[8 + i] + m.m[i] + m.m[4 + i]) * 0.5'f32
  self.drawFrame(region, frame, frame.getFramedItem().item == Item.mFilledMap)
  block:
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = ((m.m[4 + i] + m.m[i]) - m.m[8 + i]) * 0.5'f32 + m.m[12 + i]
  self.drawItem(region, frame, a4)
  mref.release()
  if material.material != self.material.material:

    self.renderName(frame, pos, a4)
  destruct(mref)

proc drawFrame(self: ItemFrameRenderer, region: BlockSource, entity: ItemFrameBlockEntity, a2: bool) {.impl: "itemframerenderer_drawFrame".} =
  var mref = worldStack().push()
  if not (self.meshes[3].isValid() and self.meshes[2].isValid() and
      self.meshes[0].isValid() and self.meshes[1].isValid()):
    self.buildFrameMesh()
    self.buildMapFrameMesh()
  EntityShaderManager(self).setupShaderParameters(region, entity.getPosition(), 0'f32, Vec2.ONE)
  if not BaseEntityRenderer(self).forceTessellateIntercept():
    if a2:
      self.meshes[3].render(EntityShaderManager(self).getEntityMaterial(), ItemFrameRenderer.atlasTexture, 0, 0)
      self.meshes[2].render(EntityShaderManager(self).getEntityMaterial(), ItemFrameRenderer.atlasTexture, 0, 0)
    else:
      self.meshes[1].render(EntityShaderManager(self).getEntityMaterial(), ItemFrameRenderer.atlasTexture, 0, 0)
      self.meshes[0].render(EntityShaderManager(self).getEntityMaterial(), ItemFrameRenderer.atlasTexture, 0, 0)
  else:
    let tessellator = Tessellator.instance
    if a2:
      self.tessellateMapFrameBackMesh(tessellator)
      tessellator.triggerIntercept(EntityShaderManager(self).getEntityMaterial(), ItemFrameRenderer.atlasTexture)
      self.tessellateMapFrameMesh(tessellator)
      tessellator.triggerIntercept(EntityShaderManager(self).getEntityMaterial(), ItemFrameRenderer.atlasTexture)
    else:
      self.tessellateFrameBackMesh(tessellator)
      tessellator.triggerIntercept(EntityShaderManager(self).getEntityMaterial(), ItemFrameRenderer.atlasTexture)
      self.tessellateFrameMesh(tessellator)
      tessellator.triggerIntercept(EntityShaderManager(self).getEntityMaterial(), ItemFrameRenderer.atlasTexture)
  destruct(mref)

proc iconPixelWidth(icon: TextureUVCoordinateSet): float32 =
  let texWidth = float32(icon.texWidth)
  var high: int32
  var low: int32
  if icon.u1 > icon.u0:
    high = ftoi(round(icon.u1 * texWidth))
    low = ftoi(round(icon.u0 * texWidth))
  else:
    high = ftoi(round(icon.u0 * texWidth))
    low = ftoi(round(icon.u1 * texWidth))
  float32((high -% low) and 0xffff)

proc drawItem(self: ItemFrameRenderer, region: BlockSource, entity: ItemFrameBlockEntity, a2: float32) {.impl: "itemframerenderer_drawItem".} =
  let dispatcher = EntityRenderDispatcher.getInstance()
  let level = region.getLevel2()
  var item = initItemInstance(entity.getFramedItem())
  if item.isNull():
    return
  var mref = worldStack().push()
  var rotation = entity.getRotation() and 0xff
  if item.item == Item.mFilledMap:
    rotation = (rotation and 3) * 2
  glmRotate(mref.deref()[], float32(rotation) * -45'f32, 0, 0, 1)
  var graphics: BlockGraphics = nil
  var hasGraphics = false
  if item.blockObj != nil:
    let found = BlockGraphics.mBlocks[item.blockObj.blockId.value]
    if found != nil:
      hasGraphics = true
      graphics = found
      if BlockTessellator.canRender(found.getBlockShape()):
        let renderer = dispatcher.getRenderer(EntityRendererId(4))
        if renderer != nil:
          let center = initVec3(entity.getPosition())
          let dropped = newItemEntity(region, center, item, 0'i32, 1'f32, true)
          dropped.bobOffs = 0'f32
          let m = mref.deref()
          for i in 0 .. 3:
            m.m[12 + i] = m.m[8 + i] * 0.5625'f32 + m.m[12 + i]
          renderer.render(dropped, Vec3.ZERO, 0'f32, 1'f32)
          ItemEntity_destruct(dropped)
        destruct(mref)
        return
  if item.item == nil:
    destruct(mref)
    return
  if item.item == Item.mFilledMap:
    let mapId = MapItem.getMapId(item)
    if level.doesMapExist(mapId):
      let mapRenderer = MapRenderer(dispatcher.getRenderer(EntityRendererId(0x3b)))
      if mapRenderer != nil:
        block:
          let m = mref.deref()
          for i in 0 .. 3:
            m.m[12 + i] = m.m[8 + i] * 0.5625'f32 + m.m[12 + i]
        glmRotate(mref.deref()[], 180'f32, 0, 0, 1)
        glmRotate(mref.deref()[], 180'f32, 0, 1, 0)
        matScale(mref.deref()[], 0.0078125'f32)
        block:
          let m = mref.deref()
          for i in 0 .. 3:
            m.m[12 + i] = m.m[12 + i] - (m.m[4 + i] + m.m[i]) * 64'f32
        let data = MapItem.getSavedData(mapId, level)
        let showMarkers = MapItem.doesDisplayPlayerMarkers(item)
        mapRenderer.render(nil, entity.getPosition(), region, data, true, not showMarkers)
    elif level.isClientSide():
      level.requestMapInfo(mapId)
    destruct(mref)
    return
  if item.item == Item.mSkull:
    matScale(mref.deref()[], 0.5'f32)
    block:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[8 + i] * 0.625'f32 + m.m[12 + i] + (m.m[4 + i] * -0.25'f32 - m.m[i] * 0.5'f32)
    let skullRenderer = SkullBlockRenderer(BlockEntityRenderDispatcher.getInstance()[].getRenderer(BlockEntityRendererId(4)))
    skullRenderer.renderSkull(Vec3.ZERO, 1'i32, 180'f32,
      SkullBlockEntitySkullType(int32(cast[int16](item.getAuxValue()))), a2, nil, nil, 0'i32, 0'f32)
    destruct(mref)
    return
  var frame = 0'i32
  var pixels: float32
  if item.item == Item.mCompass:
    frame = entity.getCompassFrame()
    pixels = float32(CompassItem(item.item).frameWidth)
  elif item.item == Item.mClock:
    frame = entity.getClockFrame()
    pixels = float32(ClockItem(item.item).frameWidth)
  elif hasGraphics:
    pixels = iconPixelWidth(graphics.getTexture(0'i8, 0'i32, 0'i32))
  else:
    pixels = iconPixelWidth(item.getIcon(0'i32, false)[])
  let inHand = dispatcher.getItemInHandRenderer()
  let call = inHand.getRenderCallAtFrame(item, frame)
  block:
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = (m.m[4 + i] - m.m[i]) * 0.25'f32 + m.m[8 + i] * 0.546875'f32 + m.m[12 + i]
  glmRotate(mref.deref()[], 90'f32, 1, 0, 0)
  matScale(mref.deref()[], 0.5'f32 / pixels)
  let tint = item.getColor()
  if item.isGlint():
    EntityShaderManager(self).setupFoilShaderParameters(Color.NIL, tint, Vec2(x: 0.5'f32, y: 0.5'f32))
  else:
    EntityShaderManager(self).setupShaderParameters(region, entity.getPosition(), tint, a2, Vec2(x: 0.5'f32, y: 0.5'f32))
  if BaseEntityRenderer(self).forceTessellateIntercept():
    let tessellator = Tessellator.instance
    inHand.tessellateAtFrame(tessellator, nil, item, frame)
    let objectMaterial = inHand.getObjectMaterial(call[], false)
    let objectTexture = inHand.getObjectTexture(call[], false)
    tessellator.triggerIntercept(objectMaterial, objectTexture)
  else:
    inHand.renderObject(call[], item.isGlint())
  destruct(mref)

proc renderName(self: ItemFrameRenderer, entity: ItemFrameBlockEntity, pos: Vec3, a2: float32) {.impl: "itemframerenderer_renderName".} =
  let framed = addr entity.getFramedItem()
  if framed[].isNull():
    return
  if not framed[].hasCustomHoverName():
    return
  let dispatcher = EntityRenderDispatcher.getInstance()
  let player = dispatcher.getMinecraftGame().getPrimaryLocalPlayer()
  let hit = addr player.getLevel().getHitResult()
  let framePos = entity.getPosition()
  if hit.blockPos.x != framePos.x or hit.blockPos.y != framePos.y or hit.blockPos.z != framePos.z:
    return
  let renderer = dispatcher.getRenderer(player)
  if renderer == nil:
    return
  let x = pos.x + 0.5'f32
  let y = pos.y + 1.3'f32
  let z = 0.5'f32 + pos.z
  let offset = EntityRenderDispatcher.getOffset()
  let textPos = Vec3(x: x + offset.x, y: y + offset.y, z: z + offset.z)
  BaseEntityRenderer(renderer).renderText(framed[].getName(), textPos, Color.WHITE)

proc buildFrameMesh(self: ItemFrameRenderer) {.impl: "itemframerenderer_buildFrameMesh".} =
  let tessellator = Tessellator.instance
  self.tessellateFrameBackMesh(tessellator)
  var back = tessellator.`end`(nil, false)
  self.meshes[1].assign(back)
  destruct(back)
  self.tessellateFrameMesh(tessellator)
  var front = tessellator.`end`(nil, false)
  self.meshes[0].assign(front)
  destruct(front)

proc buildMapFrameMesh(self: ItemFrameRenderer) {.impl: "itemframerenderer_buildMapFrameMesh".} =
  let tessellator = Tessellator.instance
  self.tessellateMapFrameBackMesh(tessellator)
  var back = tessellator.`end`(nil, false)
  self.meshes[3].assign(back)
  destruct(back)
  self.tessellateMapFrameMesh(tessellator)
  var front = tessellator.`end`(nil, false)
  self.meshes[2].assign(front)
  destruct(front)

proc tessellateMapFrameBackMesh(self: ItemFrameRenderer, a0: Tessellator) {.impl: "itemframerenderer_tessellateMapFrameBackMesh".} =
  a0.begin(8)
  var faces = @mapFrameBackFaces
  self.buildBox(a0, initAABB(1'f32, 1'f32, 0'f32, 15'f32, 15'f32, 0.5'f32), faces, self.frameUV)

proc tessellateMapFrameMesh(self: ItemFrameRenderer, a0: Tessellator) {.impl: "itemframerenderer_tessellateMapFrameMesh".} =
  let planks = BlockGraphics.mBlocks[Block.mWoodPlanks.blockId.value].getTexture(0'i8, 2'i32, 0'i32)
  a0.begin(0)
  var bottom = @mapFrameBottomFaces
  self.buildBox(a0, initAABB(0'f32, 0'f32, 0'f32, 16'f32, 1'f32, 0.975'f32), bottom, planks)
  var top = @mapFrameTopFaces
  self.buildBox(a0, initAABB(0'f32, 15'f32, 0'f32, 16'f32, 16'f32, 0.975'f32), top, planks)
  var left = @mapFrameLeftFaces
  self.buildBox(a0, initAABB(0'f32, 1'f32, 0'f32, 1'f32, 15'f32, 0.975'f32), left, planks)
  var right = @mapFrameRightFaces
  self.buildBox(a0, initAABB(15'f32, 1'f32, 0'f32, 16'f32, 15'f32, 0.975'f32), right, planks)

proc tessellateFrameBackMesh(self: ItemFrameRenderer, a0: Tessellator) {.impl: "itemframerenderer_tessellateFrameBackMesh".} =
  a0.begin(8)
  var faces = @frameBackFaces
  self.buildBox(a0, initAABB(3'f32, 3'f32, 0'f32, 13'f32, 13'f32, 0.5'f32), faces, self.frameUV)

proc tessellateFrameMesh(self: ItemFrameRenderer, a0: Tessellator) {.impl: "itemframerenderer_tessellateFrameMesh".} =
  let planks = BlockGraphics.mBlocks[Block.mWoodPlanks.blockId.value].getTexture(0'i8, 2'i32, 0'i32)
  a0.begin(0)
  var bottom = @frameBottomFaces
  self.buildBox(a0, initAABB(2'f32, 2'f32, 0'f32, 14'f32, 3'f32, 1'f32), bottom, planks)
  var top = @frameTopFaces
  self.buildBox(a0, initAABB(2'f32, 13'f32, 0'f32, 14'f32, 14'f32, 1'f32), top, planks)
  var left = @frameLeftFaces
  self.buildBox(a0, initAABB(2'f32, 3'f32, 0'f32, 3'f32, 13'f32, 1'f32), left, planks)
  var right = @frameRightFaces
  self.buildBox(a0, initAABB(13'f32, 3'f32, 0'f32, 14'f32, 13'f32, 1'f32), right, planks)

proc buildBox(self: ItemFrameRenderer, a0: Tessellator, a1: AABB, a2: var seq[ItemFrameRendererFaceUV], a3: TextureUVCoordinateSet) {.impl: "itemframerenderer_buildBox".} =
  if a2.len == 0:
    return
  let x0 = a1.min.x * 0.0625'f32
  let y0 = a1.min.y * 0.0625'f32
  let z0 = a1.min.z * 0.0625'f32
  let x1 = a1.max.x * 0.0625'f32
  let y1 = a1.max.y * 0.0625'f32
  let z1 = 0.0625'f32 * a1.max.z
  for entry in a2.mitems:
    let du = a3.u1 - a3.u0
    let dv = a3.v1 - a3.v0
    entry.u0 = a3.u0 + du * (entry.u0 * 0.0625'f32)
    entry.v0 = a3.v0 + dv * (entry.v0 * 0.0625'f32)
    entry.u1 = a3.u0 + entry.u1 * (du * 0.0625'f32)
    entry.v1 = a3.v0 + entry.v1 * (dv * 0.0625'f32)
    case entry.face
    of 0:
      a0.normal(Vec3.NEG_UNIT_Y)
      a0.vertexUV(x0, y0, z0, entry.u0, entry.v1)
      a0.vertexUV(x1, y0, z0, entry.u1, entry.v1)
      a0.vertexUV(x1, y0, z1, entry.u1, entry.v0)
      a0.vertexUV(x0, y0, z1, entry.u0, entry.v0)
    of 1:
      a0.normal(Vec3.UNIT_Y)
      a0.vertexUV(x0, y1, z1, entry.u0, entry.v1)
      a0.vertexUV(x1, y1, z1, entry.u1, entry.v1)
      a0.vertexUV(x1, y1, z0, entry.u1, entry.v0)
      a0.vertexUV(x0, y1, z0, entry.u0, entry.v0)
    of 2:
      a0.normal(Vec3.NEG_UNIT_Z)
      a0.vertexUV(x1, y0, z0, entry.u0, entry.v1)
      a0.vertexUV(x0, y0, z0, entry.u1, entry.v1)
      a0.vertexUV(x0, y1, z0, entry.u1, entry.v0)
      a0.vertexUV(x1, y1, z0, entry.u0, entry.v0)
    of 3:
      a0.normal(Vec3.UNIT_Z)
      a0.vertexUV(x0, y0, z1, entry.u0, entry.v1)
      a0.vertexUV(x1, y0, z1, entry.u1, entry.v1)
      a0.vertexUV(x1, y1, z1, entry.u1, entry.v0)
      a0.vertexUV(x0, y1, z1, entry.u0, entry.v0)
    of 4:
      a0.normal(Vec3.NEG_UNIT_X)
      a0.vertexUV(x0, y0, z0, entry.u0, entry.v1)
      a0.vertexUV(x0, y0, z1, entry.u1, entry.v1)
      a0.vertexUV(x0, y1, z1, entry.u1, entry.v0)
      a0.vertexUV(x0, y1, z0, entry.u0, entry.v0)
    of 5:
      a0.normal(Vec3.UNIT_X)
      a0.vertexUV(x1, y0, z1, entry.u0, entry.v1)
      a0.vertexUV(x1, y0, z0, entry.u1, entry.v1)
      a0.vertexUV(x1, y1, z0, entry.u1, entry.v0)
      a0.vertexUV(x1, y1, z1, entry.u0, entry.v0)
    else:
      discard

proc scaleToIcon(self: var ItemFrameRendererFaceUV, a0: TextureUVCoordinateSet) {.impl: "itemframerenderer_scaleToIcon".} =
  let du = a0.u1 - a0.u0
  let dv = a0.v1 - a0.v0
  self.u0 = a0.u0 + du * (self.u0 * 0.0625'f32)
  self.v0 = a0.v0 + dv * (self.v0 * 0.0625'f32)
  self.u1 = a0.u0 + du * (self.u1 * 0.0625'f32)
  self.v1 = a0.v0 + dv * (self.v1 * 0.0625'f32)

proc destruct(self: ItemFrameRenderer) {.impl: "itemframerenderer_destruct".} =
  destruct(self.material)
  destruct(self.meshes[3])
  destruct(self.meshes[2])
  destruct(self.meshes[1])
  destruct(self.meshes[0])
  AppPlatformListener_destruct(self.listener)
  BlockEntityRenderer_destruct(self)
