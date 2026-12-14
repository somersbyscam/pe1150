import std/tables
import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: MapRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Font) {.impl: "maprenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.listener = newAppPlatformListener()
  self.mapTextureGroup = textures
  self.instances = initHashMap[string, MapRendererMapInstance](10)
  self.textures[0] = newMceTexturePtr(textures, ResourceLocation(path: "textures/map/map_icons"), false)
  self.textures[1] = newMceTexturePtr(textures, ResourceLocation(path: "textures/map/map_background"), false)
  self.material = EntityShaderManager(self).getTransparentEntityMaterial()
  construct(self.backgroundMesh)
  construct(self.foregroundMesh)
  for i in 0 .. 15:
    construct(self.decorationMeshes[i])
  self.font = a2
  self.generateMeshes()

proc generateMeshes(self: MapRenderer) {.impl: "maprenderer_generateMeshes".} =
  let tessellator = Tessellator.instance
  self.tessellateBackground(tessellator)
  tessellator.voidBeginAndEndCalls(false)
  var background = tessellator.`end`(nil, false)
  self.backgroundMesh.assign(background)
  destruct(background)
  tessellator.begin(0)
  tessellator.voidBeginAndEndCalls(true)
  tessellator.normal(MapConstants.MAP_NORMAL)
  tessellator.color(0'i32, 0'i32)
  tessellator.vertexUV(0'f32, 128'f32, -0.01'f32, 0'f32, 1'f32)
  tessellator.vertexUV(128'f32, 128'f32, -0.01'f32, 1'f32, 1'f32)
  tessellator.vertexUV(128'f32, 0'f32, -0.01'f32, 1'f32, 0'f32)
  tessellator.vertexUV(0'f32, 0'f32, -0.01'f32, 0'f32, 0'f32)
  tessellator.voidBeginAndEndCalls(false)
  var foreground = tessellator.`end`(nil, false)
  self.foregroundMesh.assign(foreground)
  destruct(foreground)
  for i in 0'u32 ..< 16'u32:
    self.tessellateDecoration(tessellator, i)
    tessellator.voidBeginAndEndCalls(false)
    var decoration = tessellator.`end`(nil, false)
    self.decorationMeshes[i].assign(decoration)
    destruct(decoration)

proc update(self: MapRenderer, data: MapItemSavedData) {.impl: "maprenderer_update".} =
  self.getMapInstance(data).dirty = true

proc getMapInstance(self: MapRenderer, data: MapItemSavedData): MapRendererMapInstance {.impl: "maprenderer_getMapInstance".} =
  if data.id in self.instances:
    return self.instances.getOrDefault(data.id, nil)

  result = newMapRendererMapInstance(data, self.mapTextureGroup, self.textures[0], self.material,
    self.foregroundMesh, self.decorationMeshes, self.font)
  self.instances[data.id] = result

proc render(self: MapRenderer, player: Player, pos: BlockPos, region: BlockSource, data: MapItemSavedData, a4: bool, a5: bool) {.impl: "maprenderer_render".} =
  EntityShaderManager(self).setupShaderParameters(region, pos, 0'f32, Vec2.ONE)
  if not self.backgroundMesh.isValid():
    self.generateMeshes()
  if player != nil:
    let tessellator = Tessellator.instance
    if tessellator.forceTessellateIntercept():
      self.tessellateBackground(tessellator)
      tessellator.triggerIntercept(self.material, self.textures[1])
    else:
      self.backgroundMesh.render(self.material, self.textures[1], 0, 0)
  let instance = self.getMapInstance(data)
  if instance.dirty:
    instance.updateTexture(self.mapTextureGroup)
  let light = self.calculateMapLightColor(pos, region)
  let edu = region.getLevel2().getLevelData().isEduLevel()

  instance.draw(player, light, a4, edu, a5)

proc renderMapBackground(self: MapRenderer) {.impl: "maprenderer_renderMapBackground".} =
  let tessellator = Tessellator.instance
  if tessellator.forceTessellateIntercept():
    self.tessellateBackground(tessellator)
    tessellator.triggerIntercept(self.material, self.textures[1])
  else:
    self.backgroundMesh.render(self.material, self.textures[1], 0, 0)

proc updateTexture(self: MapRendererMapInstance, a0: MceTextureGroup) {.impl: "maprenderer_updateTexture".} =
  var pair = initTexturePair(0x80'i32, 0x80'i32)
  let image = initMceImageDescription(0x80'u32, 0x80'u32, MceTextureFormat(0x1c), 1'u32, false)
  let description = initMceTextureDescription(image, MceBindFlagsBit(8))
  pair.textureData.allocateStorage(description)
  let pixels = cast[ptr UncheckedArray[uint32]](pair.textureData.getImageData(0'u32, 0'u32))
  for i in 0'i32 ..< 0x4000'i32:
    var texel = self.data.pixels[i]
    if texel == cast[uint32](Color.NIL.toABGR()):

      texel = (uint32((i div 128 + i) and 1) shl 27) or 0x10000000'u32
    pixels[i] = texel
  discard a0.uploadTexture(self.getMapResourceLocation(), pair, true, true)
  self.dirty = false
  destruct(MceTexture(pair))

proc calculateMapLightColor(self: MapRenderer, pos: BlockPos, region: BlockSource): Color {.impl: "maprenderer_calculateMapLightColor".} =
  let center = region.getLightColor(pos, Brightness.MIN)
  var sky = center.sky.value
  var blk = center.blk.value
  template merge(nx, ny, nz: int32) =
    let near = region.getLightColor(BlockPos(x: nx, y: ny, z: nz), Brightness.MIN)
    if sky < near.sky.value:
      sky = near.sky.value
    if blk < near.blk.value:
      blk = near.blk.value
  merge(pos.x, pos.y + 1, pos.z)
  merge(pos.x, pos.y - 1, pos.z)
  merge(pos.x, pos.y, pos.z - 1)
  merge(pos.x, pos.y, pos.z + 1)
  merge(pos.x + 1, pos.y, pos.z)
  merge(pos.x - 1, pos.y, pos.z)
  LightTexture.getColorForUV(BrightnessPair(sky: Brightness(value: sky), blk: Brightness(value: blk)))

proc draw(self: MapRendererMapInstance, a0: Player, a1: Color, a2: bool, a3: bool, a4: bool) {.impl: "maprenderer_draw".} =
  var mref = worldStack().push()
  block:
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] - m.m[8 + i] * 0.02'f32
  let tessellator = Tessellator.instance
  if tessellator.forceTessellateIntercept():
    tessellator.begin(0)
    tessellator.voidBeginAndEndCalls(true)
    tessellator.normal(MapConstants.MAP_NORMAL)
    tessellator.vertexUV(0'f32, 128'f32, -0.01'f32, 0'f32, 1'f32)
    tessellator.vertexUV(128'f32, 128'f32, -0.01'f32, 1'f32, 1'f32)
    tessellator.vertexUV(128'f32, 0'f32, -0.01'f32, 1'f32, 0'f32)
    tessellator.vertexUV(0'f32, 0'f32, -0.01'f32, 0'f32, 0'f32)
    tessellator.triggerIntercept(self.material, self.texture)
  else:
    self.mesh[].render(self.material, self.texture, 0, 0)
  var layer = 1'i32
  for entry in self.data.decorations:
    if a4:
      continue
    template decoration: untyped = entry[1][]
    if a2 and not decoration.isRenderedOnFrame():
      continue
    let markerX = decoration.getX()
    let markerY = decoration.getY()
    let labelPos = Vec3(
      x: float32(markerX) * 0.5'f32 + 64'f32,
      y: float32(markerY) * 0.5'f32 + 64'f32,
      z: float32(layer) * -0.02'f32)
    let image = int32(cast[int8](uint8(int32(decoration.getImg()) and 0xff)))
    var outer = worldStack().push()
    var inner = worldStack().push()
    translatePos(inner.deref()[], labelPos.x, labelPos.y, labelPos.z)
    glmRotate(inner.deref()[], float32(int32(decoration.getRot()) * 0x168) * 0.0625'f32, 0, 0, 1)
    matScale(inner.deref()[], 4'f32)
    block:
      let m = inner.deref()
      for i in 0 .. 3:
        m.m[12 + i] = (m.m[4 + i] - m.m[i]) * 0.125'f32 + m.m[12 + i]
    tessellator.begin(4)
    tessellator.normal(MapConstants.MAP_NORMAL)
    let tint = decoration.getColor()
    tessellator.color(Color(r: a1.r * tint.r, g: a1.g * tint.g, b: a1.b * tint.b, a: a1.a * tint.a))
    let u0 = float32(image mod 4) * 0.25'f32
    let row = image div 4
    let v0 = float32(row) * 0.25'f32
    tessellator.vertexUV(-1'f32, 1'f32, -0.001'f32, u0, v0)
    let u1 = float32(image + 1 + (image div 4) * -4) * 0.25'f32
    tessellator.vertexUV(1'f32, 1'f32, -0.001'f32, u1, v0)
    let v1 = float32(row + 1) * 0.25'f32
    tessellator.vertexUV(1'f32, -1'f32, -0.001'f32, u1, v1)
    tessellator.vertexUV(-1'f32, -1'f32, -0.001'f32, u0, v1)
    if tessellator.forceTessellateIntercept():
      tessellator.triggerIntercept(self.markerMaterial, self.icons)
    else:
      tessellator.draw(self.markerMaterial, self.icons)
    destruct(inner)
    if a3:
      let label = decoration.getLabel()
      let labelTint = decoration.getColor()
      self.renderLabel(labelPos, label,
        Color(r: a1.r * labelTint.r, g: a1.g * labelTint.g, b: a1.b * labelTint.b, a: a1.a * labelTint.a))
    inc layer
    destruct(outer)
  destruct(mref)

proc render(self: MapRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "maprenderer_renderV2".} =
  discard

proc resetData(self: MapRenderer) {.impl: "maprenderer_resetData".} =
  for instance in self.instances.values:
    if instance != nil:
      instance.destruct()
  self.instances.clear()

proc tessellateBackground(self: MapRenderer, tessellator: Tessellator) {.impl: "maprenderer_tessellateBackground".} =
  tessellator.begin(0)
  tessellator.voidBeginAndEndCalls(true)
  tessellator.color(Color.WHITE)
  tessellator.normal(MapConstants.MAP_NORMAL)
  let border = MapConstants.MAP_BORDER
  let negBorder = -border
  let height = MapConstants.MAP_HEIGHT
  tessellator.vertexUV(negBorder, height + border, 0'f32, 0'f32, 1'f32)
  let width = MapConstants.MAP_WIDTH
  tessellator.vertexUV(border + width, height + border, 0'f32, 1'f32, 1'f32)
  tessellator.vertexUV(border + width, negBorder, 0'f32, 1'f32, 0'f32)
  tessellator.vertexUV(negBorder, negBorder, 0'f32, 0'f32, 0'f32)

proc tessellateForeground(self: MapRenderer, tessellator: Tessellator) {.impl: "maprenderer_tessellateForeground".} =
  tessellator.begin(0)
  tessellator.voidBeginAndEndCalls(true)
  tessellator.normal(MapConstants.MAP_NORMAL)
  tessellator.color(0'i32, 0'i32)
  tessellator.vertexUV(0'f32, 128'f32, -0.01'f32, 0'f32, 1'f32)
  tessellator.vertexUV(128'f32, 128'f32, -0.01'f32, 1'f32, 1'f32)
  tessellator.vertexUV(128'f32, 0'f32, -0.01'f32, 1'f32, 0'f32)
  tessellator.vertexUV(0'f32, 0'f32, -0.01'f32, 0'f32, 0'f32)

proc tessellateDecoration(self: MapRenderer, tessellator: Tessellator, index: uint32) {.impl: "maprenderer_tessellateDecoration".} =
  let u0 = float32(index and 3) * 0.25'f32
  let v0 = float32(index shr 2) * 0.25'f32
  let u1 = float32((index and 3) + 1) * 0.25'f32
  let v1 = float32((index shr 2) + 1) * 0.25'f32
  tessellator.begin(0)
  tessellator.voidBeginAndEndCalls(true)
  tessellator.normal(MapConstants.MAP_NORMAL)
  tessellator.color(0'i32, 0'i32)
  tessellator.vertexUV(-1'f32, 1'f32, -0.001'f32, u0, v0)
  tessellator.vertexUV(1'f32, 1'f32, -0.001'f32, u1, v0)
  tessellator.vertexUV(1'f32, -1'f32, -0.001'f32, u1, v1)
  tessellator.vertexUV(-1'f32, -1'f32, -0.001'f32, u0, v1)

proc onAppSuspended(self: MapRenderer) {.impl: "maprenderer_onAppSuspended".} =
  self.backgroundMesh.reset()
  self.foregroundMesh.reset()
  for i in 0 .. 15:
    self.decorationMeshes[i].reset()
  for instance in self.instances.values:
    instance.dirty = true

proc construct(self: MapRendererMapInstance, a0: MapItemSavedData, a1: MceTextureGroup, a2: var MceTexturePtr, a3: var MceMaterialPtr, a4: var MceMesh, a5: var array[16, MceMesh], a6: Font) {.impl: "maprenderer_constructV2".} =
  self.data = a0
  self.textureGroup = a1
  self.dirty = false
  self.texture = newMceTexturePtr()
  self.icons = a2
  self.material = a3
  self.markerMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "map_marker")
  self.labelMaterial = newMceMaterialPtr(MceRenderMaterialGroup.common, "name_tag_depth_tested")
  self.mesh = addr a4
  self.font = a6
  self.textureGroup.addEmptyTexture(self.getMapResourceLocation(), 0x80'i32, 0x80'i32)
  var loaded = self.textureGroup.getTexture(self.getMapResourceLocation(), false)
  self.texture.assign(loaded)
  destruct(loaded)

proc getMapResourceLocation(self: MapRendererMapInstance): ResourceLocation {.impl: "maprenderer_getMapResourceLocation".} =
  ResourceLocation(path: "map/" & self.data.id, fileSystem: ResourceFileSystem(1), unk8: "")

proc destruct(self: MapRendererMapInstance) {.impl: "maprenderer_destruct".} =
  self.textureGroup.unloadTexture(self.getMapResourceLocation())
  destruct(self.labelMaterial)
  destruct(self.markerMaterial)
  destruct(self.texture)

proc tessellateForeground(self: MapRendererMapInstance, a0: Tessellator) {.impl: "maprenderer_tessellateForegroundV2".} =
  a0.begin(0)
  a0.voidBeginAndEndCalls(true)
  a0.normal(MapConstants.MAP_NORMAL)
  a0.vertexUV(0'f32, 128'f32, -0.01'f32, 0'f32, 1'f32)
  a0.vertexUV(128'f32, 128'f32, -0.01'f32, 1'f32, 1'f32)
  a0.vertexUV(128'f32, 0'f32, -0.01'f32, 1'f32, 0'f32)
  a0.vertexUV(0'f32, 0'f32, -0.01'f32, 0'f32, 0'f32)

proc renderLabel(self: MapRendererMapInstance, a0: Vec3, a1: string, a2: Color) {.impl: "maprenderer_renderLabel".} =
  var mref = worldStack().push()
  let width = self.font.getLineLength(a1, 1'f32, false)
  let height = self.font.getTextHeight(a1, 1'f32)
  let halfHeight = float32(height) * 0.5'f32
  let quarterWidth = 0.25'f32 * float32(width)
  let maxY = halfHeight + 127'f32
  let maxX = 127'f32 - quarterWidth
  var x = maxss(quarterWidth + 1'f32, a0.x)
  if maxX < a0.x:
    x = maxX
  let wantedY = a0.y + -9'f32

  var y = maxss(1'f32, wantedY)
  if maxY < wantedY:
    y = maxY
  matTranslate(mref.deref()[], x, y, a0.z + -0.002'f32)
  block:
    let m = mref.deref()
    for i in 0 .. 7:
      m.m[i] = m.m[i] * 0.5'f32
  let tessellator = Tessellator.instance
  tessellator.begin(4)
  let halfWidth = float32(width) * 0.5'f32
  let left = -1'f32 - halfWidth
  tessellator.vertex(left, -1'f32, 0'f32)
  let bottom = halfHeight + 4'f32
  tessellator.vertex(left, bottom, 0'f32)
  let right = halfWidth + 1'f32
  tessellator.vertex(right, bottom, 0'f32)
  tessellator.vertex(right, -1'f32, 0'f32)
  ShaderColor.currentShaderColor.setColor(Color(r: 0'f32, g: 0'f32, b: 0'f32, a: 1'f32))
  if tessellator.forceTessellateIntercept():
    tessellator.triggerIntercept(self.labelMaterial, MceTexturePtr.NONE)
  else:
    tessellator.draw(self.labelMaterial)
  block:
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[8 + i] * 0.002'f32 + m.m[12 + i]
  let font = self.font
  let lineLength = font.getLineLength(a1, 1'f32, false)
  font.draw(a1, float32(-lineLength) * 0.5'f32, 0'f32, a2, false, nil, -1'i32)
  destruct(mref)

proc destruct(self: MapRenderer) {.impl: "maprenderer_destructV2".} =
  for i in countdown(15, 0):
    destruct(self.decorationMeshes[i])
  destruct(self.foregroundMesh)
  destruct(self.backgroundMesh)
  destruct(self.textures[1])
  destruct(self.textures[0])
  for instance in self.instances.values:
    if instance != nil:
      instance.destruct()
  self.instances.clear()
  AppPlatformListener_destruct(self.listener)
  EntityRenderer_destruct(self)
