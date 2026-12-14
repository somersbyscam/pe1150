import api
import game/components/componentstypes

proc construct(self: MinecraftUIRenderContext, client: ClientInstance) {.impl: "minecraftuirendercontext_construct".} =
  self.client = client
  self.measureStrategy = newMinecraftUIMeasureStrategy(client)
  self.textAlpha = 1.0'f32
  self.textures = client.getTextures()
  self.stencilRef = 0
  self.unk3c = -1
  self.font = client.getFont()

proc destruct(self: MinecraftUIRenderContext) {.impl: "minecraftuirendercontext_destruct".} = discard

proc getLineLength(self: MinecraftUIRenderContext, font: Font, text: string, scale: float32, a3: bool): int32 {.impl: "minecraftuirendercontext_getLineLength".} =
  font.getLineLength(text, scale, a3)

proc getTextAlpha(self: MinecraftUIRenderContext): float32 {.impl: "minecraftuirendercontext_getTextAlpha".} = self.textAlpha

proc setTextAlpha(self: MinecraftUIRenderContext, alpha: float32) {.impl: "minecraftuirendercontext_setTextAlpha".} = self.textAlpha = alpha

proc drawDebugText(self: MinecraftUIRenderContext, area: RectangleArea, text: string, color: Color, alpha: float32, a4: bool, a5: bool, a6: int32, alignment: UiTextAlignment, a8: float32) {.impl: "minecraftuirendercontext_drawDebugText".} =
  self.textItems.add MinecraftUIRenderContextTextItem(area: area, text: text, colorR: color.r, colorG: color.g, colorB: color.b,
    alpha: alpha, flag24: a4, flag25: a5, unk28: a6, unk2c: a8, font: self.font, alignment: alignment)

proc drawText(self: MinecraftUIRenderContext, area: RectangleArea, text: string, color: Color, alpha: float32, a4: bool, a5: bool, a6: int32, alignment: UiTextAlignment, a8: float32, font: Font) {.impl: "minecraftuirendercontext_drawText".} =
  self.textItems.add MinecraftUIRenderContextTextItem(area: area, text: text, colorR: color.r, colorG: color.g, colorB: color.b,
    alpha: alpha, flag24: a4, flag25: a5, unk28: a6, unk2c: a8, font: font, alignment: alignment)

proc flushText(self: MinecraftUIRenderContext, a0: float32) {.impl: "minecraftuirendercontext_flushText".} =
  var i = 0
  while i < self.textItems.len:
    let font = self.textItems[i].font
    font.tickObfuscatedTextIndex(a0)
    if not (0.0'f32 >= self.textItems[i].alpha):
      var outer = MatrixStack.World.push()
      let translation = font.getTranslationFactor()
      if translation.x < 0.0'f32 or translation.x > 0.0'f32 or translation.y < 0.0'f32 or translation.y > 0.0'f32:
        let m = outer.deref()
        for k in 0 .. 3:
          m.m[12 + k] = (translation.x * m.m[k] + m.m[12 + k]) + translation.y * m.m[4 + k]
      var inner = MatrixStack.World.push()
      let scale = self.textItems[i].unk2c * font.getScaleFactor()
      if scale < 1.0'f32 or scale > 1.0'f32:
        let m = inner.deref()
        for k in 0 .. 7:
          m.m[k] = m.m[k] * scale
      let inverse = 1.0'f32 / scale
      var x = self.textItems[i].area.x0 * inverse
      var y = (self.textItems[i].area.y0 + 1.0'f32) * inverse
      if font.isScreenPixelAligned():
        x = GuiData.floorAlignToScreenPixel(x)
        y = GuiData.floorAlignToScreenPixel(y)
      self.renderTextAligned(self.textItems[i], font, x, y, scale)
      destruct(inner)
      destruct(outer)
    inc i
  self.textItems.setLen(0)

proc renderTextAligned(self: MinecraftUIRenderContext, item: MinecraftUIRenderContextTextItem, font: Font, a2: float32, a3: float32, a4: float32) {.impl: "minecraftuirendercontext_renderTextAligned".} =
  var lines: seq[string]
  self.splitTextItemText(item, lines)
  var aligned = 0.0'f32
  if int32(item.alignment) == 1:
    aligned = GuiData.floorAlignToScreenPixel((item.area.x1 - item.area.x0) / a4)
  elif int32(item.alignment) == 2:
    aligned = GuiData.floorAlignToScreenPixel((item.area.x1 - item.area.x0) / (a4 + a4))
  let color = Color(r: item.colorR, g: item.colorG, b: item.colorB, a: item.alpha)
  if int32(item.alignment) == 0 or lines.len == 0:
    if not item.flag24:
      font.draw(item.text, aligned + a2, a3, color, item.flag25, nil, item.unk28)
    else:
      font.drawShadow(item.text, aligned + a2, a3, color, item.flag25, nil)
    return
  let doubled = a4 + a4
  var count = 0'i32
  for pass in 0 ..< 2:
    if item.flag24 or pass != 0:
      font.resetFormat(color)
      font.unkc = false
      for i in 0 ..< lines.len:
        if font.hasFormattingCodes(lines[i]):
          font.unkd = false
        let length = int32(lines[i].len)
        var limit = length
        if length +% count != item.unk28:
          limit = item.unk28 -% count
          if length +% count <= item.unk28:
            limit = -1
        let wrapHeight = font.getWrapHeight()
        let lineLength = float32(font.getLineLength(lines[i], a4, false))
        var offset = 0.0'f32
        if int32(item.alignment) == 1:
          offset = GuiData.floorAlignToScreenPixel(lineLength / a4)
        elif int32(item.alignment) == 2:
          offset = GuiData.floorAlignToScreenPixel(lineLength / doubled)
        let x = (aligned - offset) + a2
        let y = wrapHeight * float32(i) + a3
        if pass == 0:
          font.drawShadow(lines[i], x, y, color, item.flag25, nil)
        else:
          if limit < -1:
            limit = -1

          font.draw(lines[i], x, y, font.currentColor, item.flag25, nil, limit)
        count = count +% length +% 1
      font.unkc = true
      font.unkd = true

proc splitTextItemText(self: MinecraftUIRenderContext, item: MinecraftUIRenderContextTextItem, lines: var seq[string]) {.impl: "minecraftuirendercontext_splitTextItemText".} =
  var start = 0
  var i = 0
  while i < item.text.len:
    if item.text[i] == '\n':
      lines.add item.text.substr(start, i - 1)
      start = i + 1
    if i == item.text.len - 1:
      inc i
      lines.add item.text.substr(start, i - 1)
    inc i

proc getTextAlignmentPosition(self: MinecraftUIRenderContext, item: MinecraftUIRenderContextTextItem, a1: float32): float32 {.impl: "minecraftuirendercontext_getTextAlignmentPosition".} =
  var divisor = a1
  if int32(item.alignment) == 1:
    discard
  elif int32(item.alignment) == 2:
    divisor = divisor + divisor
  else:
    return 0.0'f32
  GuiData.floorAlignToScreenPixel((item.area.x1 - item.area.x0) / divisor)

proc getTextAlignmentOffset(self: MinecraftUIRenderContext, alignment: UiTextAlignment, a1: float32, a2: float32): float32 {.impl: "minecraftuirendercontext_getTextAlignmentOffset".} =
  var divisor = a2
  if int32(alignment) != 1:
    if int32(alignment) != 2:
      return 0.0'f32
    divisor = divisor + divisor
  GuiData.floorAlignToScreenPixel(a1 / divisor)

proc drawImage(self: MinecraftUIRenderContext, texture: MceTexturePtr, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2, a4: GlmVec2) {.impl: "minecraftuirendercontext_drawImage".} =
  let position = GlmVec2(x: GuiData.floorAlignToScreenPixel(a1.x), y: GuiData.floorAlignToScreenPixel(a1.y))
  let size = GlmVec2(x: GuiData.ceilAlignToScreenPixel(a2.x), y: GuiData.ceilAlignToScreenPixel(a2.y))
  self.imageItems.add MinecraftUIRenderContextImageItem(texture: texture, position: position, size: size, uv: a3, uvSize: a4)

proc pushSlice(self: MinecraftUIRenderContext, texture: MceTexturePtr, slice: var NinesliceInfoSlice, ceilWidth: bool, ceilHeight: bool) =
  slice.position.x = GuiData.floorAlignToScreenPixel(slice.position.x)
  slice.position.y = GuiData.floorAlignToScreenPixel(slice.position.y)
  slice.size.x = if ceilWidth: GuiData.ceilAlignToScreenPixel(slice.size.x) else: GuiData.floorAlignToScreenPixel(slice.size.x)
  slice.size.y = if ceilHeight: GuiData.ceilAlignToScreenPixel(slice.size.y) else: GuiData.floorAlignToScreenPixel(slice.size.y)
  self.imageItems.add MinecraftUIRenderContextImageItem(texture: texture, position: slice.position, size: slice.size, uv: slice.uv, uvSize: slice.uvSize)

proc drawNineslice(self: MinecraftUIRenderContext, texture: MceTexturePtr, info: var NinesliceInfo) {.impl: "minecraftuirendercontext_drawNineslice".} =
  self.pushSlice(texture, info.corners[0], false, false)
  for i in 0 ..< info.unk8c.len:
    self.pushSlice(texture, info.unk8c[i], true, false)
  for i in 0 ..< info.unk80.len:
    self.pushSlice(texture, info.unk80[i], false, true)
  for i in 0 ..< info.unkb0.len:
    self.pushSlice(texture, info.unkb0[i], true, true)
  self.pushSlice(texture, info.corners[1], false, false)
  self.pushSlice(texture, info.corners[2], false, false)
  for i in 0 ..< info.unk98.len:
    self.pushSlice(texture, info.unk98[i], false, true)
  for i in 0 ..< info.unka4.len:
    self.pushSlice(texture, info.unka4[i], true, false)
  self.pushSlice(texture, info.corners[3], false, false)

proc flushImages(self: MinecraftUIRenderContext, color: Color, alpha: float32, materialName: string) {.impl: "minecraftuirendercontext_flushImages".} =
  if self.imageItems.len == 0:
    return
  let tessellator = Tessellator.instance
  tessellator.begin(0)
  for i in 0 ..< self.imageItems.len:
    let item = self.imageItems[i]
    let invWidth = 1.0'f32 / float32(item.texture.deref()[].getDescription().width)
    let invHeight = 1.0'f32 / float32(item.texture.deref()[].getDescription().height)
    let u0 = item.uv.x * invWidth
    let v1 = (item.uvSize.y + item.uv.y) * invHeight
    tessellator.vertexUV(item.position.x, item.size.y + item.position.y, 0.0'f32, u0, v1)
    let u1 = invWidth * (item.uvSize.x + item.uv.x)
    tessellator.vertexUV(item.size.x + item.position.x, item.size.y + item.position.y, 0.0'f32, u1, v1)
    let v0 = invHeight * item.uv.y
    tessellator.vertexUV(item.size.x + item.position.x, item.position.y, 0.0'f32, u1, v0)
    tessellator.vertexUV(item.position.x, item.position.y, 0.0'f32, u0, v0)
  ShaderColor.currentShaderColor.setColor(Color(r: color.r, g: color.g, b: color.b, a: alpha))
  let material = newMceMaterialPtr(MceRenderMaterialGroup.common,
    if materialName.len == 0: "ui_textured_and_glcolor" else: materialName)
  tessellator.draw(material, self.imageItems[^1].texture)
  self.imageItems.setLen(0)

proc getTexture(self: MinecraftUIRenderContext, location: ResourceLocation, a1: bool): MceTexturePtr {.impl: "minecraftuirendercontext_getTexture".} =
  if location.path.len == 0:
    result = MceTexturePtr()
    construct(result)
    return
  self.textures.getTexture(location, a1)

proc getZippedTexture(self: MinecraftUIRenderContext, zipFolder: string, location: ResourceLocation, a2: bool): MceTexturePtr {.impl: "minecraftuirendercontext_getZippedTexture".} =
  if zipFolder.len == 0 or location.path.len == 0:
    result = MceTexturePtr()
    construct(result)
    return
  let entry = ResourceLocation(path: Util.getFileName(location.path) & "." & Util.getExtension(location.path),
    fileSystem: location.fileSystem, unk8: "")
  let loaded = self.textures.isLoaded(location)
  if a2 or not loaded:
    let data = AppPlatform.singleton().readAssetFileZipped(zipFolder, entry.path)
    var pair: TexturePair
    var container = AppPlatform.singleton().loadTextureFromStream(data)
    construct2(pair, container)
    discard self.textures.uploadTexture(location, pair, true, true)
  self.textures.getTexture(location, false)

proc beginSharedMeshBatch(self: MinecraftUIRenderContext, batch: var ComponentRenderBatch) {.impl: "minecraftuirendercontext_beginSharedMeshBatch".} =
  self.unk3c = -1
  var item: ref MinecraftUIRenderContextPersistentMeshItem = nil
  var i = 0
  while i < self.persistentMeshes.len:
    let candidate = self.persistentMeshes[i]
    if candidate.batchKey == BatchKey(batch):
      self.unk3c = int32(i)
      item = candidate
      break
    inc i
  if item == nil:
    var textures: seq[MceTexturePtr]
    if batch.textures[0].path.len != 0:
      textures.add self.client.getTextures().getTexture(batch.textures[0], false)
      if batch.textures[1].path.len != 0:
        textures.add self.client.getTextures().getTexture(batch.textures[1], false)
    new(item)
    construct(item[], BatchKey(batch), textures, batch.unk34, cast[uint32](batch.getNumInstances()))
    self.persistentMeshes.add item
    self.unk3c = int32(self.persistentMeshes.len - 1)
    batch.unk50 = true
  if cast[uint32](batch.getNumInstances()) == item.unk60:
    if not batch.unk50:
      return
  else:
    batch.unk50 = true
  Tessellator.instance.begin(0)
  Tessellator.instance.voidBeginAndEndCalls(true)

proc endSharedMeshBatch(self: MinecraftUIRenderContext, batch: var ComponentRenderBatch) {.impl: "minecraftuirendercontext_endSharedMeshBatch".} =
  let index = self.unk3c
  self.unk3c = -1
  if index < 0 or int32(self.persistentMeshes.len) <= index:
    return
  let item = self.persistentMeshes[index]
  if item == nil:
    return
  let instances = batch.getNumInstances()
  if batch.unk50:
    item.unk60 = cast[uint32](instances)
    Tessellator.instance.voidBeginAndEndCalls(false)
    item.mesh = Tessellator.instance.`end`(nil, false)
  item.lifetime = 10
  if batch.unk51 and batch.customRenderInstances.len != 0:
    batch.customRenderInstances[0].preRenderSetup()
  if item.textures.len < 2:
    if item.textures.len != 0:
      item.mesh.render(item.material, item.textures[0], 0, 0)
  else:
    item.mesh.render(item.material, item.textures[0], item.textures[1], 0, 0)

proc drawRectangle(self: MinecraftUIRenderContext, area: RectangleArea, color: Color, alpha: float32, thickness: int32) {.impl: "minecraftuirendercontext_drawRectangle".} =
  ScreenRenderer.singleton()[].drawRect(ftoi(area.x0), ftoi(area.y0), ftoi(area.x1), ftoi(area.y1),
    Color(r: color.r, g: color.g, b: color.b, a: alpha), thickness)

proc fillRectangle(self: MinecraftUIRenderContext, area: RectangleArea, color: Color, alpha: float32) {.impl: "minecraftuirendercontext_fillRectangle".} =
  ScreenRenderer.singleton()[].fill(area.x0, area.y0, area.x1, area.y1, Color(r: color.r, g: color.g, b: color.b, a: alpha))

proc increaseStencilRef(self: MinecraftUIRenderContext) {.impl: "minecraftuirendercontext_increaseStencilRef".} =
  let context = MceRenderContextImmediate.get()
  self.stencilRef = uint8((uint32(self.stencilRef) + 1'u32) and 0xff'u32)
  context[].unke0 = (context[].unke0 and 0xf0) or (self.stencilRef and 0xf)
  context[].unke1 = true

proc decreaseStencilRef(self: MinecraftUIRenderContext) {.impl: "minecraftuirendercontext_decreaseStencilRef".} =
  let context = MceRenderContextImmediate.get()
  self.stencilRef = uint8((uint32(self.stencilRef) - 1'u32) and 0xff'u32)
  context[].unke0 = (context[].unke0 and 0xf0) or (self.stencilRef and 0xf)
  context[].unke1 = true

proc resetStencilRef(self: MinecraftUIRenderContext) {.impl: "minecraftuirendercontext_resetStencilRef".} =
  let context = MceRenderContextImmediate.get()
  self.stencilRef = 0
  context[].unke0 = context[].unke0 and 0xf0
  context[].unke1 = false

proc fillRectangleStencil(self: MinecraftUIRenderContext, area: RectangleArea) {.impl: "minecraftuirendercontext_fillRectangleStencil".} =
  ScreenRenderer.singleton()[].fillStencil(area.x0, area.y0, area.x1, area.y1)

proc enableScissorTest(self: MinecraftUIRenderContext, area: RectangleArea) {.impl: "minecraftuirendercontext_enableScissorTest".} =
  let left = truncInt32(area.x0)
  let top = truncInt32(area.y0)
  let spanX = truncInt32(area.x1 - area.x0)
  let spanY = truncInt32(area.y1 - area.y0)
  let width = float32(self.client.getUIWidth())
  let height = float32(self.client.getUIHeight())
  let invWidth = 1.0'f32 / width
  let x = (float32(left) * GuiData.getGuiScale()) * invWidth
  let invHeight = 1.0'f32 / height
  let y = (height - float32(top +% spanY) * GuiData.getGuiScale()) * invHeight
  let w = (float32(spanX) * GuiData.getGuiScale()) * invWidth
  let h = (float32(spanY) * GuiData.getGuiScale()) * invHeight
  var scissor: MceEnableScissorTest
  construct(scissor, x, y, w, h, false)
  destruct(scissor)

proc disableScissorTest(self: MinecraftUIRenderContext) {.impl: "minecraftuirendercontext_disableScissorTest".} =
  var scissor: MceEnableScissorTest
  construct(scissor, true, true)
  destruct(scissor)

proc cleanup(self: MinecraftUIRenderContext) {.impl: "minecraftuirendercontext_cleanup".} =
  var i = 0
  while i < self.persistentMeshes.len:
    let item = self.persistentMeshes[i]
    let remaining = item.lifetime
    item.lifetime = remaining -% 1
    if remaining < 2:
      destruct(item[])
      self.persistentMeshes.delete(i)
    else:
      inc i

proc removePersistentMeshes(self: MinecraftUIRenderContext) {.impl: "minecraftuirendercontext_removePersistentMeshes".} =
  while self.persistentMeshes.len != 0:
    if self.persistentMeshes[0] != nil:
      destruct(self.persistentMeshes[0][])
    self.persistentMeshes.delete(0)

proc getMeasureStrategy(self: MinecraftUIRenderContext): UIMeasureStrategy {.impl: "minecraftuirendercontext_getMeasureStrategy".} = self.measureStrategy

proc updateCustom(self: MinecraftUIRenderContext, component: CustomRenderComponent): bool {.impl: "minecraftuirendercontext_updateCustom".} = component.updateCustom(self.client)

proc renderCustom(self: MinecraftUIRenderContext, component: CustomRenderComponent, pass: int32, renderAabb: var RectangleArea) {.impl: "minecraftuirendercontext_renderCustom".} = component.renderCustom(self.client, pass, renderAabb)

proc construct(self: var MinecraftUIRenderContextPersistentMeshItem, key: BatchKey, textures: seq[MceTexturePtr], a2: string, a3: uint32) {.impl: "minecraftuirendercontext_constructV2".} =
  self.batchKey = key
  self.textures = textures
  self.unk5c = a2
  self.unk60 = a3
  self.lifetime = 10
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.common, a2)
  construct(self.mesh)

proc destruct(self: var MinecraftUIRenderContextPersistentMeshItem) {.impl: "minecraftuirendercontext_destructV2".} = discard
