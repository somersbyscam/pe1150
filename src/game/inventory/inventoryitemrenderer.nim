import api
import game/components/componentstypes

proc bagInt(bag: UIPropertyBag, name: string, default: int32): int32 =
  result = default
  if not isNull(bag.bag.json) and isObject(bag.bag.json):
    let item = cget(bag.bag.json, name)
    if isInt(item) or isUInt(item):
      result = asInt(item, 0)

proc bagBool(bag: UIPropertyBag, name: string): bool =
  if not isNull(bag.bag.json) and isObject(bag.bag.json):
    let item = cget(bag.bag.json, name)
    if isBool(item):
      result = asBool(item, false)

proc bagFloat(bag: UIPropertyBag, name: string, default: float32): float32 =
  result = default
  if not isNull(bag.bag.json) and isObject(bag.bag.json):
    let item = cget(bag.bag.json, name)
    if isNumeric(item):
      result = asFloat(item, 0.0'f32)

proc construct(self: InventoryItemRenderer) {.impl: "inventoryitemrenderer_construct".} =
  self.shaderManager = newEntityShaderManager()
  self.customId = CustomRenderComponent.getInvalidCustomId()
  self.unk30 = -1
  self.unk34 = 0
  self.unk38 = -1
  self.unk3c = false
  self.unk40 = 0
  self.glint = false
  self.posX = 0
  self.posY = 0
  self.textureName = ""
  self.materialName = ""
  self.uv = initTextureUVCoordinateSet()
  ItemRenderer.forceGraphicsLoad()

proc destruct(self: InventoryItemRenderer) {.impl: "inventoryitemrenderer_destruct".} =
  self.materialName = ""
  self.textureName = ""
  self.shaderManager.destruct()

proc clone(self: InventoryItemRenderer): UICustomRenderer {.impl: "inventoryitemrenderer_clone".} =
  newInventoryItemRenderer()

proc preRenderSetup(self: InventoryItemRenderer) {.impl: "inventoryitemrenderer_preRenderSetup".} =
  self.shaderManager.setupFoilShaderParameters(self.uv)

proc update(self: InventoryItemRenderer, client: ClientInstance, control: UIControl): bool {.impl: "inventoryitemrenderer_update".} =
  let bag = control.getPropertyBag()
  let idAux = bagInt(bag, "#item_id_aux", -1)
  var customId = CustomRenderComponent.getInvalidCustomId()
  let pos = control.getPosition()
  var animFrame = 0'i32
  var id = -1'i32
  var aux = 0'i32
  var glint = false
  if idAux != -1:
    id = ItemInstance.retrieveIDFromIDAux(idAux)
    aux = ItemInstance.retrieveAuxValFromIDAux(idAux)
    glint = bool(ItemInstance.retrieveEnchantFromIDAux(idAux))
  if idAux != -1 and uint32(id - 1) < 0x1ff and Item.mItems[id] != nil:
    var item = initItemInstance(id, 1, aux)
    let renderType = self.getRenderTypeFromItem(item)
    if not glint:
      glint = item.isGlint()
    self.uv = item.getIcon(0, false)[]
    if not item.item.animatesInToolbar:
      animFrame = 0
      self.textureName = if renderType == 2: "atlas.items" else: "atlas.terrain"
    else:
      animFrame = item.item.getAnimationFrameFor(client.getLocalPlayer())
      if item.item == Item.mCompass:
        self.textureName = "textures/items/compass_atlas"
      elif item.item == Item.mClock:
        self.textureName = "textures/items/watch_atlas"
    self.materialName = if glint: "ui_item_glint_stencil" else: "ui_item"
    customId = renderType + 1 + int32(glint)
  else:
    self.textureName = ""
    self.materialName = ""
  let color = bagInt(bag, "#item_custom_color", -1)
  let filtered = bagBool(bag, "#disabled_filter_visible")
  result = true
  if customId == self.customId and id == self.unk30 and zfEq(pos.x, self.posX) and zfEq(pos.y, self.posY) and
      color == self.unk38 and aux == self.unk34 and glint == self.glint and animFrame == self.unk40:
    result = filtered != self.unk3c
  self.customId = customId
  self.unk30 = id
  self.unk34 = aux
  self.posX = pos.x
  self.posY = pos.y
  self.unk38 = color
  self.glint = glint
  self.unk40 = animFrame
  self.unk3c = filtered

proc getRenderTypeFromItem(self: InventoryItemRenderer, item: ItemInstance): int32 {.impl: "inventoryitemrenderer_getRenderTypeFromItem".} =
  if item.blockObj == nil:
    return 2
  let shape = BlockGraphics.mBlocks[item.blockObj.blockId.value].getBlockShape()
  if BlockTessellator.canRender(shape):
    return 0
  if not BlockTessellator.canRender(shape):
    return 1
  2

proc render(self: InventoryItemRenderer, client: ClientInstance, control: UIControl, pass: int32, area: var RectangleArea) {.impl: "inventoryitemrenderer_render".} =
  var result: RectangleArea
  construct(result)
  if self.unk30 != -1 and Item.mItems[self.unk30] != nil:
    var item = initItemInstance(self.unk30, 1, self.unk34)
    let pos = control.getPosition()
    let size = control.getSize()
    var scaled = size.x
    var brightness = 1.0'f32
    if self.unk3c:
      brightness = bagFloat(control.getPropertyBag(), "#filtered_light_multiplier", 0.25'f32)
    if pass == 0:
      var kind = 0'i32
      var x: float32
      var y: float32
      if item.blockObj == nil:
        kind = 2
      else:
        let shape = BlockGraphics.mBlocks[item.blockObj.blockId.value].getBlockShape()
        if not BlockTessellator.canRender(shape):
          kind = 1
      if kind == 0:
        x = GuiData.floorAlignToScreenPixel(pos.x)
        y = GuiData.floorAlignToScreenPixel(pos.y)
        scaled = scaled * 0.0625'f32
      else:
        x = GuiData.floorAlignToScreenPixel(pos.x + -0.5'f32)
        y = GuiData.floorAlignToScreenPixel(pos.y + 1.0'f32)
        scaled = scaled * 0.055625'f32
      if self.unk38 != -1:
        let tag = newCompoundTag()
        tag.putInt("customColor", self.unk38)
        item.setUserData(tag)
      ItemRenderer.getInstance().renderGuiItemInChunk(ItemRenderChunkType(kind), item, x, y, brightness, 1.0'f32, scaled,
        self.unk40, true)
      var box: RectangleArea
      construct(box, x, y, x + 1.0'f32, 1.0'f32 + y, true)
      result = result.unionRects(box)
    elif uint32(pass - 1) < 2:
      let x = GuiData.floorAlignToScreenPixel(pos.x + -0.5'f32)
      let y = GuiData.floorAlignToScreenPixel(pos.y + 1.0'f32)
      ItemRenderer.getInstance().renderGuiItemInChunk(ItemRenderChunkType(int32(pass != 1) or 4), item, x, y, brightness,
        1.0'f32, scaled * 0.055625'f32, 0, true)
      let x1 = x + 1.0'f32
      let y1 = 1.0'f32 + y
      var box: RectangleArea
      construct(box, x, y, x1, y1, true)
      result = result.unionRects(box)
      var again: RectangleArea
      construct(again, x, y, x1, y1, true)
      result = result.unionRects(again)
  area = result

proc getBatchType(self: InventoryItemRenderer): int32 {.impl: "inventoryitemrenderer_getBatchType".} =
  1

proc getCustomId(self: InventoryItemRenderer): int32 {.impl: "inventoryitemrenderer_getCustomId".} =
  self.customId

proc getNumRenderPasses(self: InventoryItemRenderer): int32 {.impl: "inventoryitemrenderer_getNumRenderPasses".} =
  if self.glint: 3 else: 1

proc getMaterialName(self: InventoryItemRenderer, pass: int32): string {.impl: "inventoryitemrenderer_getMaterialName".} =
  if pass == 2:
    return "ui_item_unglint_stencil"
  if pass == 0:
    return self.materialName
  "ui_inventory_item_glint"

proc getResourceLocation(self: InventoryItemRenderer, pass: int32, index: int32): ResourceLocation {.impl: "inventoryitemrenderer_getResourceLocation".} =
  if (index or 2) == 2:
    result.path = self.textureName
    result.fileSystem = ResourceFileSystem(1)
    result.unk8 = ""
  elif pass == 0:
    result.path = "atlas.items"
    result.fileSystem = ResourceFileSystem(0)
    result.unk8 = ""
  else:
    result = EntityShaderManager.GLINT_TEXTURE_LOCATION

proc getRequiresPreRenderSetup(self: InventoryItemRenderer, pass: int32): bool {.impl: "inventoryitemrenderer_getRequiresPreRenderSetup".} =
  pass == 1
