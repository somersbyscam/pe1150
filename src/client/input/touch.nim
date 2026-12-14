import api

proc construct(self: TouchTButton, id: int32, msg: string, game: MinecraftGame, a3: bool, a4: int32) {.impl: "touch_construct".} =
  construct(Button(self), id, msg, a3)
  self.unk6c = nil
  if game == nil:
    self.width = 66
    self.height = 26
  else:
    let needed = game.getFont().getLineLength(self.msg, 1'f32, false) + 10
    var width = max(66'i32, needed)
    if a4 < needed:
      width = a4
    self.width = width
    self.height = 26
  self.unk70 = nil
  if game != nil:
    self.init(game)

proc init(self: TouchTButton, game: MinecraftGame) {.impl: "touch_init".} =
  var factory = initNinePatchFactory(game.getTextures(), ResourceLocation(path: "textures/gui/spritesheet"))
  self.unk6c = factory.createSymmetrical(IntRectangle(x: 8, y: 32, width: 8, height: 8), 2, 2, float32(self.width), float32(self.height))
  self.unk70 = factory.createSymmetrical(IntRectangle(x: 0, y: 32, width: 8, height: 8), 2, 2, float32(self.width), float32(self.height))

proc construct(self: TouchTButton, id: int32, x: int32, y: int32, msg: string, game: MinecraftGame, a5: int32) {.impl: "touch_constructV2".} =
  construct(Button(self), id, x, y, msg)
  self.unk6c = nil
  if game == nil:
    self.width = 66
    self.height = 26
  else:
    let needed = game.getFont().getLineLength(self.msg, 1'f32, false) + 10
    var width = max(66'i32, needed)
    if a5 < needed:
      width = a5
    self.width = width
    self.height = 26
  self.unk70 = nil
  if game != nil:
    self.init(game)

proc construct(self: TouchTButton, id: int32, x: int32, y: int32, w: int32, h: int32, msg: string, game: MinecraftGame, a7: bool, a8: int32) {.impl: "touch_constructV3".} =
  construct(Button(self), id, x, y, w, h, msg, a7)
  self.unk6c = nil
  if game == nil:
    self.width = 66
  else:
    let needed = game.getFont().getLineLength(self.msg, 1'f32, false) + 10
    var width = max(66'i32, needed)
    if a8 < needed:
      width = a8
    self.width = width
  self.unk70 = nil
  if game != nil:
    self.init(game)

proc init(self: TouchTButton, game: MinecraftGame, texture: ResourceLocation, a2: IntRectangle, a3: IntRectangle, a4: int32, a5: int32, a6: int32, a7: int32) {.impl: "touch_initV2".} =
  self.width = a6
  self.height = a7
  var factory = initNinePatchFactory(game.getTextures(), texture)
  self.unk6c = factory.createSymmetrical(a2, a4, a5, float32(a6), float32(a7))
  self.unk70 = factory.createSymmetrical(a3, a4, a5, float32(a6), float32(a7))

proc init(self: TouchTButton, game: MinecraftGame, texture: string, a2: IntRectangle, a3: IntRectangle, a4: int32, a5: int32, a6: int32, a7: int32) {.impl: "touch_initV3".} =
  self.init(game, ResourceLocation(path: texture), a2, a3, a4, a5, a6, a7)

proc renderBg(self: TouchTButton, game: MinecraftGame, mouseX: int32, mouseY: int32) {.impl: "touch_renderBg".} =
  self.unk6c.setSize(float32(self.width), float32(self.height))
  self.unk70.setSize(float32(self.width), float32(self.height))
  var hovered = true
  if mouseX < self.x or mouseY < self.y or self.width + self.x <= mouseX or self.height + self.y <= mouseY:
    hovered = self.toggle
  let layer = if hovered and self.pressed: self.unk70 else: self.unk6c
  layer.draw(Tessellator.instance, float32(self.x), float32(self.y))

proc construct(self: TouchTHeader, id: int32, msg: string) {.impl: "touch_constructV4".} =
  construct(Button(self), id, msg, false)
  self.unk6c = -99999'i32
  self.active = false
  self.width = 66
  self.height = 26

proc construct(self: TouchTHeader, id: int32, x: int32, y: int32, msg: string) {.impl: "touch_constructV5".} =
  construct(Button(self), id, x, y, msg)
  self.unk6c = -99999'i32
  self.active = false
  self.width = 66
  self.height = 26

proc construct(self: TouchTHeader, id: int32, x: int32, y: int32, w: int32, h: int32, msg: string) {.impl: "touch_constructV6".} =
  construct(Button(self), id, x, y, w, h, msg, false)
  self.unk6c = -99999'i32
  self.active = false

proc render(self: TouchTHeader, game: MinecraftGame, mouseX: int32, mouseY: int32) {.impl: "touch_render".} =
  let font = game.getFont()
  self.renderBg(game, mouseX, mouseY)
  var x = self.width div 2 + self.x
  if self.unk6c != -99999:
    x = self.unk6c
  let gray = cast[float32](0x3f60e0e2'u32)
  var renderer = initScreenRenderer()
  renderer.drawCenteredString(font, self.msg, x, (self.height - 8) div 2 + self.y, Color(r: gray, g: gray, b: gray, a: 1'f32))

proc renderBg(self: TouchTHeader, game: MinecraftGame, mouseX: int32, mouseY: int32) {.impl: "touch_renderBgV2".} =
  ShaderColor.currentShaderColor.setColor(Color.WHITE)
  var renderer = initScreenRenderer()
  renderer.blit(ScreenRenderer.touchguiTex, self.x, self.y, 0x96, 0x1a, 2, self.height - 1, 2, 0x19, nil)
  renderer.blit(ScreenRenderer.touchguiTex, self.x + 2, self.y, 0x99, 0x1a, self.width - 3, self.height - 1, 8, 0x19, nil)
  renderer.blit(ScreenRenderer.touchguiTex, self.x - 2 + self.width, self.y, 0xa2, 0x1a, 2, self.height - 1, 2, 0x19, nil)
  renderer.blit(ScreenRenderer.touchguiTex, self.x, self.y - 1 + self.height, 0x99, 0x34, self.width, 3, 8, 3, nil)

proc construct(self: TouchHeaderButton, id: int32, game: MinecraftGame, msg: string, a3: bool, a4: bool) {.impl: "touch_constructV7".} =
  var x = 4'i32
  if a3:
    let uiWidth = game.getUIWidth()
    x = ftoi(float32(uiWidth) / GuiData.getGuiScale()) -% 4
  construct(TouchTButton(self), id, x, 4'i32, 38'i32, 18'i32, msg, game, a4, high(int32))
  self.unk74 = a3
  self.unk78 = self.x
  self.game = game
  Button_setMsg(Button(self), msg)
  let width = self.game.getFont().getLineLength(self.msg, 1'f32, false) + 10
  self.width = width
  if self.unk74:
    self.x = self.unk78 - width

proc setMsg(self: TouchHeaderButton, msg: string) {.impl: "touch_setMsg".} =
  Button_setMsg(Button(self), msg)
  let width = self.game.getFont().getLineLength(self.msg, 1'f32, false) + 10
  self.width = width
  if self.unk74:
    self.x = self.unk78 - width

proc destruct(self: TouchTHeader) {.impl: "touch_destruct".} =
  Button_destruct(Button(self))

proc destruct(self: TouchTButton) {.impl: "touch_destructV2".} =
  self.unk70 = nil
  self.unk6c = nil
  Button_destruct(Button(self))

proc destruct(self: TouchHeaderButton) {.impl: "touch_destructV3".} =
  self.unk70 = nil
  self.unk6c = nil
  Button_destruct(Button(self))

method onAppSuspended*(self: TouchInventoryPaneListener) =
  self.pane.onAppSuspended()

method onAppResumed*(self: TouchInventoryPaneListener) =
  self.pane.onAppResumed()

proc construct(self: TouchInventoryPane, callback: ptr TouchIInventoryPaneCallback, game: MinecraftGame, area: IntRectangle, a3: int32, a4: float32, a5: int32, a6: int32, a7: int32, a8: bool, a9: bool, a10: bool) {.impl: "touch_constructV8".} =
  construct(ScrollingPane(self), 0x601'i32, area, IntRectangle(x: 0, y: 0, width: a6, height: a6), 0'i32, a5, GuiData.getGuiScale(), IntRectangle())
  self.entityShaderManager = newEntityShaderManager()
  self.appPlatformListener = TouchInventoryPaneListener(pane: self)
  construct(AppPlatformListener(self.appPlatformListener))
  self.area = area
  self.unk310 = a3
  self.callback = callback
  self.game = game
  self.unk31c = 2
  self.unk320 = 4
  self.unk324 = 1
  self.unk328 = -1
  self.unk32c = 0'f32
  self.unk330 = -1
  self.marginX = 0
  self.marginY = 0
  self.unk33c = -1
  self.unk340 = -1
  self.unk344 = a7
  self.renderDecorations = true
  construct(self.terrainMesh)
  construct(self.itemMesh)
  construct(self.overlayMesh)
  construct(self.foilMesh)
  self.itemsTexture = newMceTexturePtr(game.getTextures(), ResourceLocation(path: "atlas.items"), false)
  self.terrainTexture = newMceTexturePtr(game.getTextures(), ResourceLocation(path: "atlas.terrain"), false)
  self.glintTexture = newMceTexturePtr(game.getTextures(), EntityShaderManager.GLINT_TEXTURE_LOCATION, false)
  self.unk518 = IntRectangle(x: 0, y: 0, width: 1, height: 1)
  self.unk528 = a8
  self.unk529 = a9
  self.glintStencilMaterial = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_item_glint_stencil")
  self.glintMaterial = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_inventory_item_glint")
  self.unk544 = 6
  self.unk548 = a10
  self.cursorRenderer = nil
  self.unk550 = true
  self.unk88.x0 = float32(area.x) - a4
  self.unk88.x1 = float32(area.x + area.width) + a4
  self.unk88.y0 = self.unk88.y0 + -6'f32
  self.unk88.y1 = self.unk88.y1 + 6'f32
  self.cursorRenderer = newControllerButtonRenderer(game)
  if ScrollingPane.shouldUseMouseScrollbarLayout(game):
    self.addFlag(0x1000)

proc destruct(self: TouchInventoryPane) {.impl: "touch_destructV4".} =
  self.foilMesh.destruct()
  self.overlayMesh.destruct()
  self.itemMesh.destruct()
  self.terrainMesh.destruct()
  AppPlatformListener_destruct(self.appPlatformListener)
  EntityShaderManager_destruct(self.entityShaderManager)
  ScrollingPane_destruct(ScrollingPane(self))

proc groupItem(group: ItemGroup): ItemInstance =
  if group.count > 0: initItemInstance(group.item) else: initItemInstance(ItemInstance.EMPTY_ITEM)

proc renderBatch(self: TouchInventoryPane, items: var seq[ScrollingPaneGridItem], a1: float32, a2: float32, a3: float32) {.impl: "touch_renderBatch".} =
  var renderer = initScreenRenderer()
  if self.unk529:
    let shade = cast[float32](0x3e4cccce'u32)
    renderer.fill(float32(self.bounds.x - 1 - self.unk31c), float32(self.bounds.y - self.unk320),
      float32(self.bounds.width + (self.bounds.x + self.unk31c) + 1), float32(self.unk320 + self.bounds.y + self.bounds.height),
      Color(r: shade, g: shade, b: shade, a: 1'f32))
  let groups = self.callback.getItemsSlot(self)
  if groups.len == 0:
    return
  let uiWidth = self.game.getUIWidth()
  let uiHeight = self.game.getUIHeight()
  let scale = self.guiScale
  let boundsX = self.bounds.x
  let uiHeight2 = self.game.getUIHeight()
  let scale2 = self.guiScale
  let invWidth = 1'f32 / float32(uiWidth)
  let invHeight = 1'f32 / float32(uiHeight)
  var scissor = initMceEnableScissorTest(float32(boundsX) * scale * invWidth,
    (float32(uiHeight2) - float32(self.bounds.height + self.bounds.y) * scale2) * invHeight,
    invWidth * scale2 * float32(self.bounds.width), invHeight * scale2 * float32(self.bounds.height), true)
  if self.game.getPrimaryClientInstance().isARVRClient():
    if (self.game.getPrimaryClientInstance().getHoloInput().getUIRenderMode() and 0xff) == 0:
      MceEnableScissorTest.mScissorTestEnabled = false
      scissor.enabled = false
  let tess = Tessellator.instance
  tess.begin(0'i32)
  tess.voidBeginAndEndCalls(true)
  tess.color(Color.WHITE)
  var i = 0
  while i < items.len:
    renderer.blit(ScreenRenderer.guiTex, items[i].x, items[i].y, 200'i32, 0x2e'i32, float32(self.unk78.width), float32(self.unk78.height), 0x10'i32, 0x10'i32, nil)
    if self.game.useController() and items[i].id == self.selectedItemId and self.shouldRenderSelected():
      self.cursorRenderer.renderInventoryCursor(items[i].column, items[i].row, false)
    if self.game.useController() and self.selectedItemId >= self.numItems:
      self.setSelected(self.numItems - 1, true)
    inc i
  tess.voidBeginAndEndCalls(false)
  tess.draw(ScreenRenderer.mScreenMaterials[3], ScreenRenderer.guiTex)
  var hasProgressItem = false
  var progressX = 4'f32
  var progressY = 4'f32
  i = 0
  while i < items.len:
    let id = items[i].id
    if int32(i) == self.unk330:
      self.cursorRenderer.renderInventoryCursor(items[i].column, items[i].row, true)
    let px = GuiData.floorAlignToScreenPixel(items[i].x + 4'f32 + float32(self.unk344))
    let py = GuiData.floorAlignToScreenPixel(items[i].y + 4'f32 + float32(self.unk344))
    if id == self.unk328 and not (0'f32 > self.unk32c):
      if self.shouldRenderSelected():
        hasProgressItem = true
        progressX = px
        progressY = py
    inc i
  var world = MatrixStack.World.push()
  block:
    let tx = -a2
    let ty = -a3
    let m = world.mat
    for k in 0 .. 3:
      m.m[12 + k] = (tx * m.m[k] + m.m[12 + k]) + ty * m.m[4 + k]
  self.terrainMesh.render(self.glintStencilMaterial, self.terrainTexture, 0'u32, 0'u32)
  self.itemMesh.render(self.glintStencilMaterial, self.terrainTexture, 0'u32, 0'u32)
  self.overlayMesh.render(self.glintStencilMaterial, self.itemsTexture, 0'u32, 0'u32)
  var uv = initTextureUVCoordinateSet(0'f32, 0'f32, 1'f32, 1'f32, 1'u16, 1'u16, ResourceLocation(path: ""), 1'f32)
  for group in groups:
    let inst = group.getItemType()
    if inst.valid and inst.item != nil and not inst.isNull():
      uv = inst.getIcon(0'i32, false)[]
      break
  self.entityShaderManager.setupFoilShaderParameters(uv)
  self.foilMesh.render(self.glintMaterial, self.itemsTexture, self.glintTexture, 0'u32, 0'u32)
  var unusedItem: ptr ScrollingPaneGridItem = nil
  var unusedX, unusedY: float32
  self.renderSelectedItem(items, groups, tess, unusedItem, unusedX, unusedY)
  destruct(world)
  if hasProgressItem:
    let top = -5'f32 + progressY
    let bottom = progressY + -3'f32
    let gray = cast[float32](0x3ec0c0c2'u32)
    renderer.fill(progressX, top, 16'f32 + progressX, bottom, Color(r: gray, g: gray, b: gray, a: 1'f32))
    let progress = self.unk32c
    let rgb = if self.unk324 == 1: 0xff00ff00'u32 else: 0xff476543'u32
    let unit = 0.003921568859368563'f32
    let bar = Color(r: float32(int32((rgb shr 16) and 0x47)) * unit, g: float32(int32((rgb shr 8) and 0xff)) * unit, b: float32(int32(rgb and 0x43)) * unit, a: 1'f32)
    renderer.fill(progressX, top, progress * 16'f32 + progressX, bottom, bar)
  if self.unk550:
    let inv1 = GuiData.getInvGuiScale()
    let inv2 = GuiData.getInvGuiScale()
    let guiScale = GuiData.getGuiScale()
    var textStack = MatrixStack.World.push()
    let factor = inv2 + inv1
    for k in 0 .. 7:
      textStack.mat.m[k] = textStack.mat.m[k] * factor
    if items.len != 0:
      let half = guiScale * 0.5'f32
      i = 0
      while i < items.len:
        var inst = groupItem(groups[items[i].id])
        inst.count = cast[uint8](groups[items[i].id].count and 0xff)
        let px = GuiData.floorAlignToScreenPixel((items[i].x + 3'f32 + float32(self.unk344)) * half)
        let py = GuiData.floorAlignToScreenPixel((items[i].y + 3'f32 + float32(self.unk344)) * half)
        self.game.getGuiData().renderSlotText(addr inst, px, py, true, true, self.unk548, false)
        inc i
    destruct(textStack)
  if self.renderDecorations and items.len != 0:
    i = 0
    while i < items.len:
      let inst = groupItem(groups[items[i].id])
      if inst.valid and inst.item != nil and not inst.isNull() and inst.isDamaged():
        ItemRenderer.getInstance().renderGuiItemDecorations(inst, items[i].x + 5'f32, items[i].y + 5'f32)
      inc i
  destruct(scissor)
  if self.unk528:
    let shade = Color(r: 0'f32, g: 0'f32, b: 0'f32, a: 0.6'f32)
    renderer.fillGradient(self.unk518.x - self.unk31c, self.bounds.y, self.unk31c + self.unk518.width, self.bounds.y + 0x14, shade, Color.NIL)
    renderer.fillGradient(self.unk518.x - self.unk31c, self.bounds.height + self.bounds.y - 0x14, self.unk31c + self.unk518.width, self.bounds.height + self.bounds.y, Color.NIL, shade)
  let top = self.unk320
  let side = self.marginX + self.unk31c
  let extra = self.marginY
  let m0 = if side != 0: float32(side) else: 1'f32
  let m1 = if extra == -top: -1'f32 else: float32(-top - extra)
  let sum = top + extra
  let m2 = if sum != 0: float32(sum) else: 1'f32
  self.getVerticleScrollBar().setMarginsPixelOffsets(m0, m1, m2)

proc drawRectangleOnSelectedItem(self: TouchInventoryPane, item: var ScrollingPaneGridItem, a1: bool) {.impl: "touch_drawRectangleOnSelectedItem".} =
  self.cursorRenderer.renderInventoryCursor(item.column, item.row, a1)

proc renderSelectedItem(self: TouchInventoryPane, items: var seq[ScrollingPaneGridItem], groups: seq[ItemGroup], tessellator: Tessellator, selected: var ptr ScrollingPaneGridItem, a4: var float32, a5: var float32) {.impl: "touch_renderSelectedItem".} =
  let target = self.unk33c
  var i = 0
  while i < items.len:
    if items[i].id == target and self.unk340 > 0:
      var inst = groupItem(groups[target])
      tessellator.begin(0'i32)
      tessellator.voidBeginAndEndCalls(true)
      let columns = self.columns
      let cellHeight = self.unk78.height
      let px = GuiData.floorAlignToScreenPixel((float32(self.area.x) + float32(self.unk344)) + (float32(self.unk78.width) * float32(target mod columns) + 4'f32))
      let py = GuiData.floorAlignToScreenPixel((float32(self.area.y) + float32(target div columns) * float32(cellHeight)) + (float32(self.unk344) + 4'f32))
      let fade = self.unk340 * -15
      var texture = newMceTexturePtr()
      if inst.blockObj != nil:
        texture = self.game.getTextures().getTexture(ResourceLocation(path: "atlas.terrain"), false)
      else:
        texture = self.game.getTextures().getTexture(ResourceLocation(path: "atlas.items"), false)
      ItemRenderer.getInstance().renderGuiItemInChunk(ItemRenderChunkType(6), inst, float32(ftoi(px)), float32(ftoi(py)),
        float32(fade + 255) * 0.003921568859368563'f32, 1'f32, 1'f32, 0'i32, false)
      if inst.isGlint():
        let scaleX = float32(self.getColumns()) * 0.5'f32
        let scaleY = float32(self.getRows()) * 0.5'f32
        self.entityShaderManager.setupFoilShaderParameters(Vec2(x: scaleX, y: scaleY))
        tessellator.voidBeginAndEndCalls(false)
        let material = MceRenderMaterialGroup.common.getMaterial("ui_item_glint")
        let glint = self.game.getTextures().getTexture(EntityShaderManager.GLINT_TEXTURE_LOCATION, false)
        tessellator.draw(material, texture, glint)
      else:
        let material = MceRenderMaterialGroup.common.getMaterial("ui_item")
        tessellator.voidBeginAndEndCalls(false)
        tessellator.draw(material, texture)
      return
    inc i

proc usesTerrainAtlas(self: TouchInventoryPane, blk: Block): bool {.impl: "touch_usesTerrainAtlas".} =
  blk != nil

proc onSelect(self: TouchInventoryPane, index: int32, a1: bool): bool {.impl: "touch_onSelect".} =
  if self.callback.isAllowedSlot(index):
    let groups = self.callback.getItemsSlot(self)
    let inst = groups[index].getItemType()
    if inst.valid and inst.item != nil and not inst.isNull():
      let gui = self.game.getGuiData()
      let name = inst.getHoverName()
      gui.showPopupNotice(name, inst.getEffectName())
    if self.callback.addItemSlot(self, index):
      self.unk33c = index
      self.unk340 = 7
  false

proc handleButtonPress(self: TouchInventoryPane, game: MinecraftGame, buttonId: int16) {.impl: "touch_handleButtonPress".} =
  if int16(game.getInput().getNameId("button.menu_ok")) == buttonId:
    onSelect(ScrollingPane(self), self.selectedItemId)

proc onSelectItem(self: TouchInventoryPane) {.impl: "touch_onSelectItem".} =
  onSelect(ScrollingPane(self), self.selectedItemId)

proc setControllerDirection(self: TouchInventoryPane, direction: StickDirection) {.impl: "touch_setControllerDirection".} =
  var index: int32
  case int32(direction)
  of 1:
    index = self.selectedItemId - self.columns
    if index < 0:
      return
  of 2:
    index = self.columns + self.selectedItemId
    if self.numItems <= index:
      return
  of 3:
    if self.selectedItemId < 1:
      index = self.numItems - 1
    else:
      index = self.selectedItemId - 1
  of 4:
    index = self.selectedItemId + 1
    if self.numItems <= index:
      self.onNavigate(0'i32)
      return
  else:
    return
  self.onNavigate(index)

proc tick(self: TouchInventoryPane) {.impl: "touch_tick".} =
  dec self.unk340
  ScrollingPane_tick(ScrollingPane(self))

proc setRenderDecorations(self: TouchInventoryPane, value: bool) {.impl: "touch_setRenderDecorations".} =
  self.renderDecorations = value

proc refreshItems(self: TouchInventoryPane) {.impl: "touch_refreshItems".} =
  let groups = self.callback.getItemsSlot(self)
  self.setNumItems(int32(groups.len))
  let tess = Tessellator.instance
  template chunk(mesh: untyped, kind: int32) =
    tess.begin(0'i32)
    tess.voidBeginAndEndCalls(true)
    self.buildInventoryItemsChunk(groups, ItemRenderChunkType(kind))
    tess.voidBeginAndEndCalls(false)
    var built = tess.`end`(nil, false)
    mesh.assign(built)
    built.destruct()
  chunk(self.terrainMesh, 0)
  chunk(self.itemMesh, 1)
  chunk(self.overlayMesh, 2)
  chunk(self.foilMesh, 3)

proc buildInventoryItemsChunk(self: TouchInventoryPane, groups: seq[ItemGroup], chunkType: ItemRenderChunkType) {.impl: "touch_buildInventoryItemsChunk".} =
  var i = 0'u32
  while i < uint32(groups.len):
    let columns = cast[uint32](self.columns)
    let row = i div columns
    let column = i mod columns
    let offsetX = float32(self.unk78.width) * float32(column)
    let offsetY = float32(self.unk78.height) * float32(row)
    let px = GuiData.floorAlignToScreenPixel(((float32(self.unk344) + 4'f32) + float32(self.area.x)) + offsetX)
    let py = GuiData.floorAlignToScreenPixel(((float32(self.unk344) + 4'f32) + float32(self.area.y)) + offsetY)
    var available = false
    if self.callback.isAllowedSlot(cast[int32](i)):
      available = groups[i].count > 0
    let renderer = ItemRenderer.getInstance()
    let inst = groups[i].getItemType()
    renderer.renderGuiItemInChunk(chunkType, inst, px, py, (if available: 1'f32 else: 0.25'f32), 1'f32, 1'f32, 0'i32, false)
    inc i

proc onAppSuspended(self: TouchInventoryPane) {.impl: "touch_onAppSuspended".} =
  self.terrainMesh.reset()
  self.itemMesh.reset()
  self.overlayMesh.reset()

proc onAppResumed(self: TouchInventoryPane) {.impl: "touch_onAppResumed".} =
  self.refreshItems()

proc SetAdditionalMargin(self: TouchInventoryPane, x: int32, y: int32) {.impl: "touch_SetAdditionalMargin".} =
  self.marginX = x
  self.marginY = y
