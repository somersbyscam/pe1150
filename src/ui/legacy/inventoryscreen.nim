import gamemath
import api
import gfx/entity/gfxentitytypes
import gfx/models/gfxmodelstypes

proc inventoryItem(supplies: PlayerInventoryProxy, slot: int32): ptr ItemInstance =
  addr supplies.getInventoryContainer().getItem(slot)

func present(item: ptr ItemInstance): bool =
  item != nil and item.valid and item.item != nil and not item[].isNull()

proc fillPaneMargins(self: InventoryScreen, pane: TouchInventoryPane) =
  let dark = Color(r: cast[float32](0x3e4cccce'u32), g: cast[float32](0x3e4cccce'u32), b: cast[float32](0x3e4cccce'u32), a: 1.0)
  self.guiComponent.fill(pane.area.x - self.unk284 - pane.unk31c, pane.area.y - pane.unk320,
    pane.area.x - pane.unk31c, pane.unk320 + pane.area.y + pane.area.height, dark)
  let right = pane.area.width + pane.area.x + pane.unk31c
  self.guiComponent.fill(right, pane.area.y - pane.unk320, self.unk284 + right,
    pane.unk320 + pane.area.y + pane.area.height, dark)

proc closeSession(self: InventoryScreen) =
  self.client.getGuiData().setToolbarWasRendered(false)
  MinecraftEventing.fireEventCraftingSessionEnd(self.client.getLocalPlayer())
  self.client.getScreenChooser().schedulePopScreen(1)
  self.unk2a4 = -1

proc construct(self: InventoryScreen, game: MinecraftGame, client: ClientInstance, craftingType: CraftingType, pos: BlockPos) {.impl: "inventoryscreen_construct".} =
  let self {.cursor.} = self
  construct(Screen(self), game, client)
  self.unk94 = 10
  self.unk98 = 6
  self.unk9c = 500.0
  self.unka0 = 200
  self.unka4 = 100
  self.colora8 = Color(r: cast[float32](0x3f70f0f2'u32), g: cast[float32](0x3f70f0f2'u32), b: cast[float32](0x3f70f0f2'u32), a: 1.0)
  self.colorb8 = Color(r: cast[float32](0x3ec6c6c8'u32), g: cast[float32](0x3eaaaaab'u32), b: cast[float32](0x3eb0b0b1'u32), a: cast[float32](0x3f40c0c2'u32))
  self.colorc8 = Color(r: cast[float32](0x3f2aaaab'u32), g: cast[float32](0x3f2aaaab'u32), b: cast[float32](0x3f2aaaab'u32), a: cast[float32](0x3f40c0c2'u32))
  self.colord8 = Color(r: cast[float32](0x3f008181'u32), g: 1.0, b: cast[float32](0x3e008181'u32), a: 1.0)
  self.colore8 = Color(r: 1.0, g: cast[float32](0x3ec0c0c2'u32), b: cast[float32](0x3ec0c0c2'u32), a: 1.0)
  self.unkf8 = 1.0
  self.unkfc = 24.0
  self.unk100 = 26
  self.inventoryPaneCallback.addItemSlot = proc (pane: TouchInventoryPane, item: int32): bool {.closure, raises: [].} =
    self.addItem(pane, item)
  self.inventoryPaneCallback.isAllowedSlot = proc (item: int32): bool {.closure, raises: [].} =
    self.isAllowed(item)
  self.inventoryPaneCallback.getItemsSlot = proc (pane: TouchInventoryPane): seq[ItemGroup] {.closure, raises: [].} =
    self.getItems(pane)
  self.buttonSize = 24
  self.unk108 = 2
  self.unk1c4 = 1
  self.unk1c8 = 1
  self.unk1f4 = IntRectangle(x: 0, y: 0, width: 1, height: 1)
  self.unk204 = IntRectangle(x: 0, y: 0, width: 1, height: 1)
  self.unk214 = false
  self.unk288 = false
  self.unk28c = [-1'i32, -1, -1, -1]
  self.lastPane = nil
  self.lastItem = -1
  self.unk2a4 = -1
  self.selectedSlot = -1
  self.lastAddResult = -1
  self.heldItem = initItemInstance()
  self.inventoryDirty = false
  self.unk2e0 = 1.0
  self.unk2e4 = 24.0
  self.unk2e8 = 26
  self.craftingType = craftingType
  for slot in self.grid.mitems:
    slot.status = 1
  self.cannotCreateText = "crafting.cannotCreate"
  self.armorListFocused = true
  self.blockPos = pos
  if InventoryScreen.mItems.len == 0:
    InventoryScreen.populateItems()
  let player = client.getLocalPlayer()
  self.inventoryMenu = newInventoryMenu(player, nil)
  player.setContainerManager(self.inventoryMenu.containerManager)

proc populateItems(T: typedesc[InventoryScreen]) {.impl: "inventoryscreen_populateItems".} =
  InventoryScreen.mItems.setLen(0)
  for item in Item.mCreativeList:
    InventoryScreen.mItems.add initItemInstance(item)
  InventoryScreen.populateFilteredItems()

proc destruct(self: InventoryScreen) {.impl: "inventoryscreen_destruct".} =
  let player = self.client.getLocalPlayer()
  if player != nil and self.inventoryMenu != nil and player.containerManager == self.inventoryMenu.containerManager:
    player.deleteContainerManager()
  self.inventoryMenu = nil
  self.currentItem = nil
  self.craftingItems.setLen(0)
  self.craftingGroups.setLen(0)
  self.armorItems.setLen(0)
  self.tabs.setLen(0)
  Screen_destruct(self)

proc init(self: InventoryScreen) {.impl: "inventoryscreen_init".} =
  let factory = initNinePatchFactory(self.minecraftGame.getTextures(), ResourceLocation(path: "textures/gui/spritesheet"))
  self.layer114 = factory.createSymmetrical(IntRectangle(x: 34, y: 43, width: 14, height: 14), 3, 3, 14.0, 14.0)
  self.layer12c = factory.createSymmetrical(IntRectangle(x: 0, y: 20, width: 8, height: 8), 3, 3, 32.0, 32.0)
  self.layer134 = factory.createSymmetrical(IntRectangle(x: 0, y: 20, width: 8, height: 8), 2, 2, 32.0, 32.0)
  self.layer14c = factory.createSymmetrical(IntRectangle(x: 0, y: 32, width: 7, height: 7), 2, 2, 7.0, 7.0)
  self.layer13c = factory.createSymmetrical(IntRectangle(x: 0, y: 32, width: 8, height: 8), 3, 3, 20.0, 20.0)
  self.layer144 = factory.createSymmetrical(IntRectangle(x: 10, y: 42, width: 16, height: 16), 6, 6, 24.0, 24.0)
  self.craftButton = newTouchTButton(0x14, "", self.minecraftGame, false, 0x7fffffff)
  self.buttons.add self.craftButton
  let noRecipes = if int32(self.craftingType) == 2: "crafting.noRecipesWorkbench" else: "crafting.noRecipesInventory"
  self.noRecipesLabel = newLabel(self.minecraftGame, noRecipes, Color.WHITE, 0, 0, 0, true, true)
  self.guiElements.add self.noRecipesLabel
  for i in 0 .. 4:
    self.armorSlotButtons[i] = newBlankButton(int32(0xe + i))
  for i in 0 .. 4:
    self.armorButtons[i] = self.armorSlotButtons[i]
  for i in 0 .. 4:
    self.buttons.add self.armorButtons[i]
  var leftHanded = self.client.getOptions().isLeftHanded()
  let tabRect = IntRectangle(x: (if leftHanded: 0x41 else: 0x31), y: (if leftHanded: 0x37 else: 0x2b), width: 14, height: 14)
  leftHanded = self.client.getOptions().isLeftHanded()
  let tabSelectedRect = IntRectangle(x: (if leftHanded: 0x31 else: 0x41), y: (if leftHanded: 0x2b else: 0x37), width: 14, height: 14)
  self.buttonSize = min(30'i32, (self.height - 25) div 5 - self.unk108)
  self.tabLayer = factory.createSymmetrical(tabRect, 3, 3, float32(self.buttonSize), float32(self.buttonSize))
  self.tabSelectedLayer = factory.createSymmetrical(tabSelectedRect, 3, 3, float32(self.buttonSize), float32(self.buttonSize))
  self.tabs.add InventoryScreenTabButtonWithMeta(paneType: 0, button: self.createInventoryTabButton(6, false))
  self.tabs.add InventoryScreenTabButtonWithMeta(paneType: 1, button: self.createInventoryTabButton(7, false))
  self.tabs.add InventoryScreenTabButtonWithMeta(paneType: 2, button: self.createInventoryTabButton(8, false))
  if self.client.getLocalPlayer().isCreative() and int32(self.craftingType) != 2:
    self.tabs.add InventoryScreenTabButtonWithMeta(paneType: 3, button: self.createInventoryTabButton(9, true))
    self.tabs.add InventoryScreenTabButtonWithMeta(paneType: 4, button: self.createInventoryTabButton(10, true))
    self.tabs.add InventoryScreenTabButtonWithMeta(paneType: 5, button: self.createInventoryTabButton(11, true))
    self.tabs.add InventoryScreenTabButtonWithMeta(paneType: 6, button: self.createInventoryTabButton(12, true))
  for i in 0 .. 8:
    self.gridButtons[i] = newBlankButton(int32(0x1e + i))
    self.buttons.add self.gridButtons[i]
  var imageDef = ImageDef(x: 0, y: 0, width: 16.0, height: 16.0, uv: IntRectangle(x: 0, y: 0, width: 1, height: 1), unk34: false)
  imageDef.texture = self.minecraftGame.getTextures().getTexture(ResourceLocation(path: "textures/gui/spritesheet"), false)
  imageDef.x = 0
  imageDef.y = 1
  imageDef.height = 18.0
  imageDef.width = 18.0
  imageDef.unk34 = true
  imageDef.uv = IntRectangle(x: 60, y: 0, width: 18, height: 18)
  if not self.client.useController():
    let close = newImageWithBackground(5)
    close.init(self.minecraftGame.getTextures(), self.buttonSize, self.buttonSize, tabRect, tabRect, 2, 2,
      ResourceLocation(path: "textures/gui/spritesheet"))
    close.width = self.buttonSize
    close.height = self.buttonSize - 1
    close.setImageDef(imageDef, false)
    self.closeButton = close
  self.label310 = newLabel(self.minecraftGame, "", Color.WHITE, 0, 0, 0, true, true)
  for i in 0 .. 4:
    self.armorButtons[i].width = 20
    self.armorButtons[i].height = 20
  if self.tabs.len > 0:
    let count = self.tabs.len
    var i = 0
    while true:
      self.buttons.add self.tabs[i].button
      self.tabElements.add self.tabs[i].button
      i += 1
      if count <= i:
        break
  if not self.client.useController():
    self.buttons.add self.closeButton
  self.updateArmorItems()
  if int32(self.craftingType) == 0:
    if not self.client.getLocalPlayer().isInCreativeMode() or int32(self.craftingType) == 2:
      self.selectedTab = self.tabs[0].button
      self.buttonIndex = 0
    else:
      self.selectedTab = self.tabs[3].button
      self.buttonIndex = 3
  else:
    self.selectedTab = self.tabs[1].button
    self.currentPane = InventoryScreenInventoryPaneType(1)
    self.buttonIndex = 1
  MinecraftEventing.fireEventCraftingSessionStart(self.client.getLocalPlayer(), uint32(self.craftingType))
  if int32(self.craftingType) == 1:
    self.craftingType = CraftingType(0)
  self.unk288 = true

proc createInventoryTabButton(self: InventoryScreen, id: int32, a1: bool): ImageButton {.impl: "inventoryscreen_createInventoryTabButton".} =
  let layer = if a1: self.tabSelectedLayer else: self.tabLayer
  let button = newCategoryButton(id, addr self.selectedTab, layer, layer)
  button.height = self.buttonSize
  button.width = self.buttonSize
  button.setOverrideScreenRendering(true)
  button

proc updateArmorItems(self: InventoryScreen) {.impl: "inventoryscreen_updateArmorItems".} =
  self.armorItems.setLen(0)
  let size = self.client.getLocalPlayer().getSupplies().getContainerSize(ContainerID(0))
  if size != 9:
    var slot = 9'i32
    while true:
      let item = self.client.getLocalPlayer().getSupplies().inventoryItem(slot)
      if item[].isWearableItem() or item[].isOffhandItem():
        self.armorItems.add item
      slot += 1
      if size == slot:
        break
  if self.armorItems.len == 0:
    self.armorListFocused = false
    self.armorSlotIndex = 0
    if self.armorPane != nil:
      self.armorPane.setRenderSelected(false)
  if self.armorPane != nil:
    self.armorPane.setNumItems(int32(self.armorItems.len))
    self.armorPane.refreshItems()

proc setupPositions(self: InventoryScreen) {.impl: "inventoryscreen_setupPositions".} =
  var leftHanded = self.client.getOptions().isLeftHanded()
  self.layer114.setSize(float32(self.width) + -4.0'f32 - float32(self.buttonSize), float32(self.height) + -27.0'f32)
  if not self.client.getLocalPlayer().isInCreativeMode() or int32(self.craftingType) == 2:
    self.unk274 = (if leftHanded: 0'i32 else: self.buttonSize) + 2
    self.unk278 = 2
    self.unk27c = 0
  else:
    self.unk274 = self.buttonSize + 2
    self.unk278 = 2
    self.unk27c = 0
    let frame = self.layer114
    frame.setSize(frame.layerWidth + -2.0'f32 - float32(self.buttonSize), frame.layerHeight)
  var tabTop: int32
  if not self.client.useController() and self.closeButton != nil:
    tabTop = self.unk278 - 3 + int32(self.layer114.layerHeight) - self.closeButton.height
  else:
    tabTop = self.unk278 - 4 + int32(self.layer114.layerHeight) - self.buttonSize
  var tabX: float32
  if leftHanded:
    tabX = float32(self.unk274) + -2.0'f32 + self.layer114.layerWidth
  else:
    tabX = float32(self.unk274 + 3 - self.buttonSize)
  if not self.client.useController() and self.closeButton != nil:
    self.closeButton.x = ftoi(tabX)
    self.closeButton.y = self.unk278
  block tabColumn:
    let size = self.buttonSize
    let gap = self.unk108
    var countdown = 3
    var tabY = tabTop
    for tab in self.tabs:
      if countdown == 0:
        if leftHanded:
          tabX = float32(self.unk274 + 3 - self.buttonSize)
        else:
          tabX = float32(self.unk274) + -2.0'f32 + self.layer114.layerWidth
        tabY = tabTop
        leftHanded = not leftHanded
      tab.button.x = ftoi(tabX)
      tab.button.y = tabY
      tab.button.width = size
      tab.button.height = size
      tabY = tabY - size - gap
      countdown -= 1
  let scrollBar = ScrollingPane.getAdditionalScrollBarWidth(self.minecraftGame)
  let frame = self.layer114
  let frameWidth = frame.layerWidth
  let avail = -0xe - scrollBar + ftoi(frameWidth)
  let columns = avail div self.unk100
  let gridWidth = self.unk100 * columns
  self.unk284 = (avail - gridWidth) div 2
  let left = self.unk274
  let top = self.unk278
  let frameHeight = ftoi(frame.layerHeight)
  let craftingArea = IntRectangle(x: left + 7 + self.unk284, y: top + 8, width: gridWidth div 2, height: frameHeight - 0x10)
  let armorWidth = ftoi((frameWidth + -10.0'f32) * 0.5'f32 - float32((self.armorButtons[0].width + 10) div 2)) - scrollBar
  let armorArea = IntRectangle(x: left + 6, y: top + 6, width: armorWidth - 3, height: frameHeight - 0xc)
  self.unk1f4 = IntRectangle(x: left + 5, y: top + 4, width: armorWidth, height: frameHeight - 8)
  self.unk204 = IntRectangle(x: -10 - scrollBar - armorWidth + left + ftoi(frame.layerWidth), y: top + 4,
    width: armorWidth + 4, height: ftoi(frame.layerHeight) - 8)
  let inventoryArea = IntRectangle(x: craftingArea.x, y: craftingArea.y, width: gridWidth, height: craftingArea.height)
  var scroll = 0'f32
  if self.inventoryPane != nil:
    scroll = self.inventoryPane.getScrollT()
  let stored = self.client.getLocalPlayer().getSupplies().getContainerSize(ContainerID(0)) - 0x12
  self.inventoryPane = newTouchInventoryPane(addr self.inventoryPaneCallback, self.minecraftGame, inventoryArea,
    inventoryArea.width, 1.0, stored, self.unk100, ftoi(self.unkf8), false, true, false)
  self.inventoryPane.setScrollT(scroll)
  self.inventoryPane.x = inventoryArea.x
  self.inventoryPane.y = inventoryArea.y
  self.inventoryPane.width = inventoryArea.width
  self.inventoryPane.height = inventoryArea.height
  self.inventoryPane.updateScrollBarScale(self.inventoryPane.getNumItems(), self.unk100, columns, inventoryArea.height)
  scroll = 0
  if self.armorPane != nil:
    scroll = self.armorPane.getScrollT()
  self.armorPane = newTouchInventoryPane(addr self.inventoryPaneCallback, self.minecraftGame, armorArea,
    armorArea.width, self.unkf8, int32(self.armorItems.len), self.unk100, ftoi(self.unkf8), true, false, false)
  self.armorPane.setScrollT(scroll)
  self.armorPane.updateScrollBarScale(self.armorPane.getNumItems(), self.unk100, columns, armorArea.height)
  self.updateCraftableItems(false)
  scroll = 0
  if self.craftingPane != nil:
    scroll = self.craftingPane.getScrollT()
  self.craftingPane = newTouchInventoryPane(addr self.inventoryPaneCallback, self.minecraftGame, craftingArea,
    craftingArea.width, self.unkf8, int32(self.craftingGroups.len), self.unk100, ftoi(self.unkf8), false, true, true)
  self.craftingPane.setScrollT(scroll)
  self.craftingPane.x = craftingArea.x
  self.craftingPane.y = craftingArea.y
  self.craftingPane.width = craftingArea.width
  self.craftingPane.height = craftingArea.height
  let paneRight = craftingArea.width + craftingArea.x + self.craftingPane.unk31c * 2
  let margin = self.unk284
  self.unk1bc = ScrollingPane.getAdditionalScrollBarWidth(self.minecraftGame) + paneRight + margin
  self.unk1c0 = self.craftingPane.y
  self.unk1c4 = gridWidth - self.craftingPane.area.width
  self.unk1c8 = self.craftingPane.height
  self.craftingPane.updateScrollBarScale(self.craftingPane.getNumItems(), self.unk100, columns, craftingArea.height)
  let creativeArea = IntRectangle(x: self.unk274 + 7 + self.unk284, y: self.unk278 + 8, width: gridWidth,
    height: int32(self.layer114.layerHeight) - 0x10)
  for category in 0 .. 3:

    if self.creativePanes[category] != nil:
      scroll = self.creativePanes[category].getScrollT()
    let pane = newTouchInventoryPane(addr self.inventoryPaneCallback, self.minecraftGame, creativeArea, 1, 1.0,
      int32(InventoryScreen.mFilteredItems[category].len), self.unk2e8, ftoi(self.unk2e0), false, true, false)
    self.creativePanes[category] = pane
    pane.x = creativeArea.x
    pane.y = creativeArea.y
    pane.width = creativeArea.width
    pane.height = creativeArea.height
    pane.setScrollT(scroll)
    let rows = ceil(float32(pane.getNumItems()) / float32(columns))
    var ratio = (self.layer114.layerHeight + -16.0'f32) / float32(ftoi(rows) * self.unk2e8)
    if not (ratio > 0.1'f32):
      ratio = 0.1
    if not (ratio < 1.0'f32):
      ratio = 1.0
    pane.updateScrollBoxSize(ratio)
    pane.unk550 = false
  for i in 0'i32 .. 4:
    let button = self.armorButtons[i]
    let back = self.layer114
    button.x = ftoi(float32(self.unk274) + -2.0'f32 + back.layerWidth * 0.5'f32 - float32(button.width div 2))
    button.y = ftoi(back.layerHeight * 0.5'f32 + float32(self.unk278) + (float32(i * 0x18) + -48.0'f32))
    button.setActiveAndVisibility(int32(self.currentPane) == 2, false)
  let half = self.unk1c4 div 2
  let gridLeft = (if int32(self.craftingType) == 0: -0x14'i32 else: -0x1e'i32) + self.unk1bc
  let gridTop = self.unk1c0 + (if int32(self.craftingType) != 0: 0'i32 else: 10'i32)
  for column in 0'i32 .. 2:
    for row in 0'i32 .. 2:
      let button = self.gridButtons[row * 3 + column]
      button.setActiveAndVisibility(int32(self.currentPane) == 1, false)
      button.x = half + column * 0x14 + gridLeft
      button.y = gridTop + row * 0x14
      button.height = 0x14
      button.width = 0x14
  self.craftButton.setActiveAndVisibility(int32(self.currentPane) == 1)
  self.layer134.setSize(float32(self.unk1f4.width), float32(self.unk1f4.height))
  self.layer12c.setSize(float32(self.unk204.width), float32(self.unk204.height))
  self.updateArmorItems()
  self.label310.setWidth(self.craftingPane.area.width)
  self.label310.setCentered(true)
  let center = self.unk1c4 div 2 + self.unk1bc
  self.label310.x = center
  self.label310.y = self.unk1c0 + 0x41
  self.craftButton.x = center - self.craftButton.width div 2
  self.craftButton.y = self.unk1c0 + 0x57
  self.noRecipesLabel.x = self.unk1bc + 5
  self.noRecipesLabel.y = self.label310.y + 0xe
  self.noRecipesLabel.setWidth(self.unk1c4 - 10)
  self.updateCraftableItems(true)
  self.noRecipesLabel.setVisible(self.craftingItems.len == 0 and int32(self.currentPane) == 1)

proc updateCraftableItems(self: InventoryScreen, a0: bool) {.impl: "inventoryscreen_updateCraftableItems".} =
  let filtered = self.filterRecipeList(Recipes.getInstance().getRecipes()[])
  self.refreshCraftingItemList(filtered)
  if a0:
    self.craftingPane.refreshItems()
  var found: CItem = nil
  if self.currentItem != nil:
    for entry in self.craftingItems:
      if entry.recipe == self.currentItem.recipe:
        found = entry
        break
  if found != nil and found.unk4c:
    self.currentItem = found
  elif self.currentItem != nil:
    if self.craftingItems.len == 0:
      self.currentItem = nil
    else:
      self.currentItem.unk4c = false
      self.currentItem.unk38 = 0
      self.craftingItems.add self.currentItem
  elif self.craftingItems.len != 0:
    self.currentItem = self.craftingItems[0]
  if self.currentItem != nil:
    self.setCurrentRecipe(self.currentItem.recipe)

proc entityCheck(self: InventoryScreen): bool {.impl: "inventoryscreen_entityCheck".} =
  if int32(self.craftingType) == 2:
    return self.client.getLocalPlayer().getRegion().getBlock(self.blockPos).isType(Block.mWorkBench)
  true

proc tick(self: InventoryScreen) {.impl: "inventoryscreen_tick".} =
  block session:
    if not self.client.getLocalPlayer().isAlive():
      break session
    if self.client.getLocalPlayer().isRemoved():
      break session
    if int32(self.craftingType) == 2:
      if not self.client.getLocalPlayer().getRegion().getBlock(self.blockPos).isType(Block.mWorkBench):
        break session
    if self.inventoryDirty:
      self.updateArmorItems()
      self.setupPositions()
      self.inventoryDirty = false
    let paneType = int32(self.currentPane)
    var pane: TouchInventoryPane
    if paneType == 2:
      pane = self.armorPane
    elif paneType == 0:
      let selected = self.client.getLocalPlayer().getSupplies().getSelectedSlot()
      pane = self.inventoryPane
      if selected.slot != self.selectedSlot:
        pane.unk330 = -1
    else:
      if paneType < 3:
        return
      pane = self.creativePanes[paneType - 3]
    pane.tick()
    return
  self.closeSession()

proc closeWindow(self: InventoryScreen) {.impl: "inventoryscreen_closeWindow".} =
  self.closeSession()

proc renderGameBehind(self: InventoryScreen): bool {.impl: "inventoryscreen_renderGameBehind".} =
  Screen_renderGameBehind(self)

proc render(self: InventoryScreen, x: int32, y: int32, alpha: float32) {.impl: "inventoryscreen_render".} =
  self.unk28c[0] = -1
  let paneType = int32(self.currentPane)
  self.renderBackground(0)
  self.renderToolBar(alpha, 1.0, cast[uint32](paneType) < 3)
  for tab in self.tabs:
    if tab.button != self.selectedTab:
      tab.button.imageColor = InventoryScreen.tabDimColor
      tab.button.render(self.minecraftGame, x, y)
      self.drawIcon(InventoryScreenInventoryPaneType(tab.paneType), tab.button, true, tab.button.pressed)
  ShaderColor.currentShaderColor.setColor(Color.WHITE)
  let tess = Tessellator.instance
  self.layer114.draw(tess, float32(self.unk274), float32(self.unk278))
  Screen_render(self, x, y, alpha)
  case int32(self.currentPane)
  of 0:
    self.fillPaneMargins(self.inventoryPane)
    self.layer14c.setSize(float32(self.inventoryPane.width) + 2.0'f32, float32(self.inventoryPane.height))
    self.layer14c.draw(tess, float32(self.inventoryPane.x) + -1.0'f32, float32(self.inventoryPane.y) + -1.0'f32)
    self.inventoryPane.SetAdditionalMargin(self.unk284, 0)
    self.inventoryPane.renderPane(x, y, alpha, self.minecraftGame)
  of 1:
    self.renderCraftingScreen(tess, x, y, alpha)
  of 2:
    self.layer134.draw(tess, float32(self.unk1f4.x), float32(self.unk1f4.y))
    self.armorPane.SetAdditionalMargin(0, -2)
    self.armorPane.renderPane(x, y, alpha, self.minecraftGame)
    tess.color(Color.WHITE)
    ShaderColor.currentShaderColor.setColor(Color.WHITE)
    tess.addOffset(0.0, 0.0, -490.0)
    self.layer12c.draw(tess, float32(self.unk204.x), float32(self.unk204.y))
    tess.addOffset(0.0, 0.0, 490.0)
    MceRenderContextImmediate.get()[].clearDepthStencilBuffer()
    let boxHeight = self.unk204.height
    self.renderPlayer(float32(self.unk204.width div 2 + self.unk204.x),
      float32(self.unk204.y + boxHeight - boxHeight div 8), alpha)
    let player = self.client.getLocalPlayer()
    for slot in 0'i32 .. 3:
      self.drawSlotItemAt(tess, slot, player.getArmor(ArmorSlot(slot))[], self.armorButtons[slot].x,
        self.armorButtons[slot].y, self.armorSlotIndex == slot)
    self.drawSlotItemAt(tess, 4, player.getOffhandSlot()[], self.armorButtons[4].x, self.armorButtons[4].y,
      self.armorSlotIndex == 4)
  else:
    ShaderColor.currentShaderColor.setColor(Color.WHITE)
    let pane = self.creativePanes[int32(self.currentPane) - 3]
    self.fillPaneMargins(pane)
    pane.SetAdditionalMargin(self.unk284, 0)
    if not self.client.useController():
      self.layer14c.setSize(float32(pane.width) + 2.0'f32, float32(pane.height) + 2.0'f32)
      self.layer14c.draw(tess, float32(pane.x) + -1.0'f32, float32(pane.y) + -1.0'f32)
    pane.renderPane(x, y, alpha, self.minecraftGame)
  let tipX = float32(self.width) * 0.01'f32
  let tipY = float32(self.height) * 0.92'f32
  if int32(self.currentPane) == 1:
    self.controllerButtonRenderer.renderControllerButtons(ftoi(tipX), ftoi(tipY), ControllerButtonRendererButtonIcon(0), "controller.buttonTip.craft")
  else:
    self.controllerButtonRenderer.renderControllerButtons(ftoi(tipX), ftoi(tipY), ControllerButtonRendererButtonIcon(0), "controller.buttonTip.select")
  let backWidth = self.font.getLineLength(I18n.get("controller.buttonTip.back"), 1.0, false)
  self.controllerButtonRenderer.renderControllerButtons(ftoi(float32(self.width) * 0.92'f32 - float32(backWidth)),
    ftoi(float32(self.height) * 0.92'f32), ControllerButtonRendererButtonIcon(1), "controller.buttonTip.back")
  for tab in self.tabs:
    if tab.button == self.selectedTab:
      tab.button.imageColor = Color.WHITE
      tab.button.render(self.minecraftGame, x, y)
      self.drawIcon(InventoryScreenInventoryPaneType(tab.paneType), tab.button, false, tab.button.pressed)
  self.renderOnSelectItemNameText(self.width, self.client.getFont(), self.height - 0x29)

proc drawIcon(self: InventoryScreen, pane: InventoryScreenInventoryPaneType, button: ImageButton, a2: bool, a3: bool) {.impl: "inventoryscreen_drawIcon".} =
  let item = self.getItemFromType(pane)
  let size = self.buttonSize
  let renderer = ItemRenderer.getInstance()
  let scale = (float32(size) - (if a3: 2.0'f32 else: 0'f32)) * 0.04'f32
  let x = float32(button.x + self.buttonSize div 2 - 8) + 1.0'f32
  let y = float32(self.buttonSize) * 0.5'f32 + -8.0'f32 + float32(button.y)
  renderer.renderGuiItemNew(item, 0, x, y, 1.0, (if a2: 0.7'f32 else: 1.0'f32), scale, false)

proc renderCraftingScreen(self: InventoryScreen, tessellator: Tessellator, x: int32, y: int32, alpha: float32) {.impl: "inventoryscreen_renderCraftingScreen".} =
  let dark = Color(r: cast[float32](0x3e4cccce'u32), g: cast[float32](0x3e4cccce'u32), b: cast[float32](0x3e4cccce'u32), a: 1.0)
  var pane = self.craftingPane
  self.guiComponent.fill(pane.area.x - self.unk284 - pane.unk31c, pane.area.y - pane.unk320,
    pane.area.x - pane.unk31c, pane.unk320 + pane.area.y + pane.area.height, dark)
  pane = self.craftingPane
  let right = pane.area.width + pane.area.x + pane.unk31c
  self.guiComponent.fill(right, pane.area.y - pane.unk320, self.unk284 + right,
    pane.unk320 + pane.area.y + pane.area.height, dark)
  self.craftingPane.SetAdditionalMargin(self.unk284, 0)
  self.craftingPane.renderPane(x, y, alpha, self.minecraftGame)
  self.label310.render(self.minecraftGame, x, y)
  let tess = Tessellator.instance
  let top = if int32(self.craftingType) != 0: 0'i32 else: 10'i32
  let cells = int32(ord(int32(self.craftingType) != 0)) or 2
  let gridX = cells * -10 + self.unk1c4 div 2 + self.unk1bc
  let gridY = self.unk1c0
  for column in 0'i32 ..< cells:
    for row in 0'i32 ..< cells:
      self.layer13c.draw(tess, float32(column * 0x14) + float32(gridX), float32(row * 0x14) + float32(top + gridY))
  if self.currentItem == nil:
    return
  for column in 0'i32 ..< cells:
    for row in 0'i32 ..< cells:
      let slot = addr self.grid[column + 3 * row]
      if slot.status != 0:
        self.renderGridItem(slot.item[], InventoryScreenIngredientSlotStatus(slot.status),
          self.craftingPane.unk31c + gridX + column * 0x14, top + gridY + row * 0x14)
  if self.currentItem != nil and self.craftButton.visible:
    let output = initItemInstance(self.currentItem.recipe.getResultItem()[][0])
    let text = $int32(output.count) & " x "
    let width = self.client.getFont().getLineLength(text, 1.0, false)
    var button = self.craftButton
    let half = button.width div 2
    let left = button.x - width div 2
    let line = button.y - 10 + button.height div 2
    if text.len != 0:
      let color = if self.currentItem.unk38 < 1: Color(r: cast[float32](0x3f19999a'u32), g: cast[float32](0x3f19999a'u32), b: cast[float32](0x3f19999a'u32), a: 1.0) else: Color.WHITE
      self.client.getFont().drawShadow(text, float32(left - 10 + half), float32(line) + 6.0'f32, color, false, nil)
      button = self.craftButton
    let status = if self.currentItem.unk38 < 1: 1'i32 else: 2'i32
    self.renderGridItem(output, InventoryScreenIngredientSlotStatus(status), width - 10 + left + half,
      int32(ord(button.pressed)) + line)

proc renderArmorScreen(self: InventoryScreen, tessellator: Tessellator, x: int32, y: int32, alpha: float32) {.impl: "inventoryscreen_renderArmorScreen".} =
  self.armorPane.SetAdditionalMargin(0, -2)
  self.armorPane.renderPane(x, y, alpha, self.minecraftGame)

proc renderPlayer(self: InventoryScreen, x: float32, y: float32, alpha: float32) {.impl: "inventoryscreen_renderPlayer".} =
  var world = MatrixStack.World.push()
  var mat = world.deref()
  for i in 0 .. 3:
    mat.m[12 + i] = mat.m[8 + i] * -200.0'f32 + x * mat.m[i] + mat.m[12 + i] + y * mat.m[4 + i]
  mat = world.deref()
  for i in 0 .. 3:
    mat.m[i] = mat.m[i] * -45.0'f32
    mat.m[4 + i] = mat.m[4 + i] * 45.0'f32
    mat.m[8 + i] = mat.m[8 + i] * 45.0'f32
  glmRotate(world.deref()[], 180.0, 0.0, 0.0, 1.0)
  let player = self.client.getLocalPlayer()
  let savedBodyRot = player.yBodyRot
  let savedRot = player.rot
  let savedHeadRot = player.yHeadRot
  let time = float32(getTimeS())
  let sway = ftoi(Math.mSinScale * time) and 0xffff
  let nod = ftoi(time * 0.05'f32 * Math.mSinScale + 16384.0'f32) and 0xffff
  let turn = arctan(Math.mSin[sway] * 0.25'f32)
  let tilt = arctan(0.25'f32 * Math.mSin[nod])
  let pitch = tilt * -20.0'f32
  glmRotate(world.deref()[], pitch, 1.0, 0.0, 0.0)
  player.yBodyRot = 20.0'f32 * turn
  player.rot.y = turn * 40.0'f32
  player.rot.x = pitch
  player.yHeadRot = turn * 40.0'f32
  mat = world.deref()
  let lift = player.heightOffset
  for i in 0 .. 3:
    mat.m[12 + i] = lift * mat.m[4 + i] + mat.m[12 + i]
  let savedAnimPos = player.unkd30
  let savedAnimOld = player.walkAnimSpeedOld
  let savedAnim = player.walkAnimSpeed
  player.walkAnimSpeed = 0.25
  player.walkAnimSpeedOld = 0.25
  player.unkd30 = float32(getTimeS()) * 20.0'f32 * player.walkAnimSpeed
  let renderer = EntityRenderDispatcher.getInstance().getRenderer(Entity(player))
  if renderer != nil:
    MobRenderer(renderer).unk88 = true
    EntityRenderDispatcher.getInstance().render(player, Vec3.ZERO, 0.0, 1.0)
    MobRenderer(renderer).unk88 = false
  player.unkd30 = savedAnimPos
  player.walkAnimSpeed = savedAnim
  player.walkAnimSpeedOld = savedAnimOld
  player.yBodyRot = savedBodyRot
  player.rot = savedRot
  player.yHeadRot = savedHeadRot
  destruct(world)

proc drawSlotItemAt(self: InventoryScreen, tessellator: Tessellator, slot: int32, item: ItemInstance, x: int32, y: int32, a5: bool) {.impl: "inventoryscreen_drawSlotItemAt".} =
  let fx = float32(x)
  let fy = float32(y)
  self.layer13c.draw(tessellator, fx, fy)
  if a5 and not self.armorListFocused and self.minecraftGame.useController():
    self.layer144.draw(tessellator, fx + -2.0'f32, -2.0'f32 + fy)
  if not item.valid or item.item == nil or item.isNull():
    let texture = self.minecraftGame.getTextures().getTexture(ResourceLocation(path: "textures/gui/icons"), false)
    self.guiComponent.blit(texture, x + 2, y + 1, 0xf0, slot shl 4, 0x10, 0x10, 0x10, 0x10, nil)
    return
  ItemRenderer.getInstance().renderGuiItemNew(item, 0, fx + 3.0'f32, fy, 1.0, 1.0, 1.0, false)
  ItemRenderer.getInstance().renderGuiItemDecorations(item, 2.0'f32 + fx, 3.0'f32 + fy)
  if item.count < 2:
    return
  let text = $int32(item.count)
  if text.len != 0:
    let width = self.armorButtons[0].width
    let height = self.armorButtons[0].height
    let font = self.client.getFont()
    font.drawShadow(text, float32(ftoi(fx + -3.0'f32 + float32(width div 2))), float32(ftoi(float32(height div 2) + fy)),
      Color.WHITE, false, nil)

proc buttonClicked(self: InventoryScreen, button: Button) {.impl: "inventoryscreen_buttonClicked".} =
  let id = button.id
  if self.closeButton != nil and id == self.closeButton.id:
    self.closeSession()
    return
  let tab = cast[uint32](id - 6)
  if tab < 7:
    self.currentPane = InventoryScreenInventoryPaneType(tab)
    if tab == 0:
      self.inventoryPane.refreshItems()
    self.selectedTab = self.tabs[tab].button
    self.setupPositions()
  elif cast[uint32](id - 0xe) < 4:
    self.takeAndClearArmorSlot(ArmorSlot(id - 0xe))
  elif id == 0x14:
    if self.currentItem == nil:
      return
    let player = self.client.getLocalPlayer()
    if player == nil or not self.currentItem.unk4c:
      if self.currentItem.unk4c:
        return
      self.client.getGuiData().showPopupNotice(self.cannotCreateText, "")
      return
    let packet = CraftingEventPacket(unk4: 2, unk8: 1, containerId: 0, containerType: int32(self.craftingType),
      recipeId: self.currentItem.recipe.getId())
    for slot in self.grid:
      if slot.item == nil:
        packet.input.add initItemInstance()
      else:
        packet.input.add slot.item[].clone()
    let container = newCraftingContainer(3, 3)
    var index = 0'i32
    for required in self.currentItem.reqItems.mitems:
      var item = initItemInstance(required.item)
      CraftingContainer_setItem(container, index, item)
      if (required.item.blockObj == Block.mSandStone or required.item.blockObj == Block.mRedSandstone) and
          required.item.getAuxValue() == 0x7fff:
        item.setAuxValue(0)
        let removed = cast[uint8](self.client.getLocalPlayer().getSupplies().removeResource(item, true, -1))
        item.count = item.getMaxStackSize()
        if removed <= item.count:
          item.count = removed
        item.setAuxValue(0x7fff)
      if item.count != 0:
        if required.item.count == 1:
          if self.client.getLocalPlayer().getSupplies().getAndRemoveResource(item, false):
            CraftingContainer_setItem(container, index, item)
        else:
          discard self.client.getLocalPlayer().getSupplies().removeResource(item, false, -1)
      index += 1
    let results = self.currentItem.recipe.assemble(container)
    for i in 0 ..< results[].len:
      let made = addr results[][i]
      packet.output.add initItemInstance(made[])
      let count = made.count
      var given = initItemInstance(made[])
      if not self.client.getLocalPlayer().getSupplies().add(given, true):
        self.client.getLocalPlayer().drop(given, false)
      MinecraftEventing.fireEventItemCrafted(self.client.getLocalPlayer(), made[])
      MinecraftEventing.fireEventItemAcquired(self.client.getLocalPlayer(), made[], uint32(count) - uint32(made.count),
        MinecraftEventingAcquisitionMethod(2))
    self.client.getLevel().getPacketSender().send(packet)
    self.updateCraftableItems(true)
    self.craftingPane.refreshItems()
  elif id == 0x12:
    self.takeAndClearOffhandSlot()
  else:
    let cell = cast[uint32](id - 0x1e)
    if cell > 9:
      return
    if cell == 9:
      return
    if self.grid[cell].status == 0 or self.grid[cell].item == nil:
      return
    let name = self.grid[cell].item[].getHoverName()
    self.client.getGuiData().showPopupNotice(name, "")

proc takeAndClearArmorSlot(self: InventoryScreen, slot: ArmorSlot) {.impl: "inventoryscreen_takeAndClearArmorSlot".} =
  let worn = self.client.getLocalPlayer().getArmor(slot)
  if worn.valid and worn.item != nil and not worn[].isNull():
    var item = initItemInstance(worn[])
    let player = self.client.getLocalPlayer()
    let before = player.getSupplies().getEmptySlotsCount()
    if not player.getSupplies().add(item, true):
      player.drop(item, false)
    player.setArmor(slot, ItemInstance.EMPTY_ITEM)
    if player.getSupplies().getEmptySlotsCount() != before:
      self.inventoryDirty = true
    self.updateArmorItems()
    self.armorPane.refreshItems()

proc takeAndClearOffhandSlot(self: InventoryScreen) {.impl: "inventoryscreen_takeAndClearOffhandSlot".} =
  let held = self.client.getLocalPlayer().getOffhandSlot()
  if held.valid and held.item != nil and not held[].isNull():
    var item = initItemInstance(held[])
    let player = self.client.getLocalPlayer()
    let before = player.getSupplies().getEmptySlotsCount()
    if not player.getSupplies().add(item, true):
      player.drop(item, false)
    player.setOffhandSlot(ItemInstance.EMPTY_ITEM)
    if player.getSupplies().getEmptySlotsCount() != before:
      self.inventoryDirty = true
    self.updateArmorItems()
    self.armorPane.refreshItems()

proc pointerReleased(self: InventoryScreen, x: int32, y: int32) {.impl: "inventoryscreen_pointerReleased".} =
  Screen_pointerReleased(self, x, y)
  for tab in self.tabs:
    tab.button.released(x, y)

proc getItemFromType(self: InventoryScreen, pane: InventoryScreenInventoryPaneType): ItemInstance {.impl: "inventoryscreen_getItemFromType".} =
  case int32(pane)
  of 0:
    initItemInstance(Block.mChest)
  of 1:

    if uint32(self.craftingType) < 2 or uint32(self.craftingType) == 2:
      initItemInstance(Block.mWorkBench)
    else:
      initItemInstance(Item.mChestplate_iron)
  of 2:
    initItemInstance(Item.mChestplate_iron)
  of 4:
    initItemInstance(Block.mBookshelf)
  of 5:
    initItemInstance(Item.mSword_iron)
  of 6:
    initItemInstance(Item.mSeeds_wheat)
  else:
    initItemInstance(Block.mBrick)

proc putItemInToolbar(self: InventoryScreen, item: ItemInstance) {.impl: "inventoryscreen_putItemInToolbar".} =
  discard

proc addItem(self: InventoryScreen, pane: TouchInventoryPane, item: int32): bool {.impl: "inventoryscreen_addItem".} =
  var shown = -1'i32
  block mark:
    block clear:
      if int32(self.currentPane) != 0:
        break clear
      let supplies = self.client.getLocalPlayer().getSupplies()
      let selected = supplies.getSelectedSlot().slot
      var held = self.unk2a4
      shown = item
      if held == -1:
        if not supplies.inventoryItem(item + 9).present():
          break clear
        held = self.unk2a4
        if held == -1:
          if supplies.getLinkedSlot(selected) - 9 == item:
            self.unk2a4 = item
            self.selectedSlot = selected
          else:
            shown = self.unk2a4
          break mark
      if selected != self.selectedSlot:
        self.selectedSlot = selected
        self.unk2a4 = item
        break mark
      if held != item:
        let target = item + 9
        let heldLink = supplies.getLinkedSlotForItem(held + 9)
        let targetLink = supplies.getLinkedSlotForItem(target)
        supplies.unlinkSlot(selected)
        supplies.unlinkSlot(heldLink)
        discard supplies.linkSlot(selected, target)
        if supplies.inventoryItem(target).present():
          discard supplies.linkSlot(heldLink, target)
          discard supplies.linkSlot(targetLink, self.unk2a4 + 9)
        supplies.swapSlots(self.unk2a4 + 9, target)
        self.unk2a4 = -1
        pane.unk330 = -1
        return true
    self.unk2a4 = -1
    shown = -1
  pane.unk330 = shown
  self.lastPane = nil
  self.lastItem = -1
  pane.resetHoldTime()
  self.handleAddItem(pane, item, false)

proc handleAddItem(self: InventoryScreen, pane: TouchInventoryPane, item: int32, a2: bool): bool {.impl: "inventoryscreen_handleAddItem".} =
  if self.inventoryPane == pane:
    var index = item
    discard self.addItemForInventoryPane(index)
    return true
  if self.armorPane == pane:
    discard self.addItemArmorScreen(item)
    return true
  if self.craftingPane == pane:
    return self.addItemCraftingScreen(item)
  self.lastItem = item
  self.lastPane = pane
  for category in 0'i32 .. 3:
    if self.creativePanes[category] == pane:
      return self.addItemCreativeScreen(category, item, a2, true)
  false

proc addItemForInventoryPane(self: InventoryScreen, item: var int32): bool {.impl: "inventoryscreen_addItemForInventoryPane".} =
  let supplies = self.client.getLocalPlayer().getSupplies()
  item = item + 9
  if not supplies.inventoryItem(item).present():
    let selected = supplies.getSelectedSlot().slot
    supplies.unlinkSlot(selected)
    supplies.setItem(selected, ItemInstance.EMPTY_ITEM, ContainerID(0))
    return true
  let linked = supplies.getLinkedSlotForItem(item)
  var target: int32
  if linked > -1 and linked < self.client.getGuiData().getNumSlots():
    let current = supplies.getLinkedSlot(supplies.getSelectedSlot().slot)
    if current < 0:
      supplies.unlinkSlot(linked)
    else:
      discard supplies.moveToSelectionSlot(linked, current)
    target = supplies.getSelectedSlot().slot
  else:
    target = supplies.getSelectedSlot().slot
  discard supplies.moveToSelectionSlot(target, item)
  self.minecraftGame.playUI("random.pop2", 1.0, 0.3)
  let selectedItem = supplies.getSelectedItem()
  if selectedItem.present():
    let gui = self.client.getGuiData()
    let name = selectedItem[].getHoverName()
    gui.showPopupNotice(name, selectedItem[].getEffectName())
  let gui = self.client.getGuiData()
  gui.flashSlot(supplies.getSelectedSlot().slot)
  true

proc addItemArmorScreen(self: InventoryScreen, item: int32): bool {.impl: "inventoryscreen_addItemArmorScreen".} =
  if item < 0 or item >= self.armorItems.len:
    return false
  let picked = self.armorItems[item]
  if not picked.present():
    return false
  if picked[].isWearableItem():
    let player = self.client.getLocalPlayer()
    let supplies = player.getSupplies()
    let slot = ArmorItem.getSlotForItem(picked[])
    let worn = player.getArmor(slot)
    var previous = initItemInstance()
    if worn[].isWearableItem():
      discard previous.assign(worn[])
    var one = initItemInstance(picked[])
    one.count = uint8(ord(one.getMaxStackSize() != 0))
    player.setArmor(slot, one)
    supplies.removeItem(supplies.getSlotWithItem(picked[], true, true), 1, ContainerID(0))
    self.armorItems[item] = nil
    if not previous.isNull() and not supplies.add(previous, true):
      player.drop(previous, false)
  elif picked[].isOffhandItem():
    let player = self.client.getLocalPlayer()
    let supplies = player.getSupplies()
    let held = player.getOffhandSlot()
    var previous = initItemInstance()
    if held[].isOffhandItem():
      discard previous.assign(held[])
    player.setOffhandSlot(picked[])
    supplies.setItem(supplies.getSlotWithItem(picked[], true, true), ItemInstance.EMPTY_ITEM, ContainerID(0))
    self.armorItems[item] = nil
    if not previous.isNull() and not supplies.add(previous, true):
      player.drop(previous, false)
  self.inventoryDirty = true
  true

proc addItemCraftingScreen(self: InventoryScreen, item: int32): bool {.impl: "inventoryscreen_addItemCraftingScreen".} =
  let entry = self.craftingItems[item]
  if entry == nil:
    return false
  self.currentItem = entry
  self.setCurrentRecipe(entry.recipe)
  self.minecraftGame.playUI("random.pop2", 1.0, 0.3)
  true

proc addItemCreativeScreen(self: InventoryScreen, item: int32, a1: int32, a2: bool, a3: bool): bool {.impl: "inventoryscreen_addItemCreativeScreen".} =
  if a1 >= 0 and a1 < int32(InventoryScreen.mFilteredItems[item].len):
    self.heldItem = InventoryScreen.mFilteredItems[item][a1].getItemType()
    let slot = self.addItemCreativeScreen(self.heldItem, a2, a3)
    self.lastAddResult = slot
    return slot > -1
  false

proc isAllowed(self: InventoryScreen, item: int32): bool {.impl: "inventoryscreen_isAllowed".} =
  true

proc handleButtonPress(self: InventoryScreen, button: int16) {.impl: "inventoryscreen_handleButtonPress".} =
  if int16(self.client.getInput().getNameId("button.controller_select")) == button:
    self.tabNext()
    self.updateTabButtonSelection()
    self.minecraftGame.playUI("random.click", 1.0, 1.0)
    return
  var cancel = int16(self.client.getInput().getNameId("button.menu_cancel")) == button
  if not cancel:
    cancel = int16(self.client.getInput().getNameId("button.menu_inventory_cancel")) == button
  if cancel:
    discard self.minecraftGame.handleBack(true)
    return
  if int16(self.client.getInput().getNameId("button.menu_ok")) == button:
    let paneType = int32(self.currentPane)
    var pane: TouchInventoryPane
    if paneType == 2:
      if not self.armorListFocused:
        self.takeAndClearArmorSlot(ArmorSlot(self.armorSlotIndex))
        self.armorPane.refreshPane()
        return
      pane = self.armorPane
    elif paneType == 1:
      self.buttonClicked(self.craftButton)
      return
    elif paneType == 0:
      pane = self.inventoryPane
    else:
      self.unk28c[2] = getTimeMs()
      pane = self.creativePanes[int32(self.currentPane) - 3]
    pane.onSelectItem()
    return
  if int16(self.client.getInput().getNameId("button.controller_secondary_select")) != button:
    return
  let paneType = int32(self.currentPane)
  if cast[uint32](paneType - 3) < 4:
    self.onBulkSelectCreativePane()
  elif paneType == 0:
    self.inventoryPane.onSelectItem()
  elif paneType == 2:
    if self.armorListFocused:
      self.armorPane.onSelectItem()
    else:
      self.takeAndClearArmorSlot(ArmorSlot(self.armorSlotIndex))
      self.armorPane.refreshPane()
  else:
    return
  self.minecraftGame.playUI("random.click", 1.0, 1.0)

proc onBulkSelectCreativePane(self: InventoryScreen) {.impl: "inventoryscreen_onBulkSelectCreativePane".} =
  let category = cast[uint32](int32(self.currentPane) - 3)
  if category > 3:
    return
  let pane = self.creativePanes[category]
  let supplies = self.client.getLocalPlayer().getSupplies()
  let index = pane.getSelectedItemId()
  let selected = supplies.getSelectedSlot().slot
  if index < 0:
    return
  if int32(InventoryScreen.mFilteredItems[category].len) <= index:
    return
  let picked = InventoryScreen.mFilteredItems[category][index].getItemType()
  var current = initItemInstance(supplies.inventoryItem(selected)[])
  if not current.valid or current.item == nil or current.isNull() or not picked.sameItemAndAux(current):
    var copy = initItemInstance(picked)
    discard self.addItemCreativeScreen(copy, false, true)
  elif current.count < current.getMaxStackSize():
    let limit = current.getMaxStackSize()
    current.count = current.getMaxStackSize()
    if limit <= current.count:
      current.count = limit
    supplies.setItem(selected, current, ContainerID(0))
  else:
    supplies.setItem(selected, ItemInstance.EMPTY_ITEM, ContainerID(0))
    let linked = supplies.getLinkedSlot(selected)
    if linked > -1:
      supplies.setItem(linked, ItemInstance.EMPTY_ITEM, ContainerID(0))

proc handleBackEvent(self: InventoryScreen, a0: bool): bool {.impl: "inventoryscreen_handleBackEvent".} =
  if not a0:
    self.closeSession()
  true

proc onInternetUpdate(self: InventoryScreen) {.impl: "inventoryscreen_onInternetUpdate".} =
  self.inventoryPane.refreshItems()
  self.updateCraftableItems(true)
  self.craftingPane.refreshItems()
  self.updateArmorItems()

proc getItems(self: InventoryScreen, pane: TouchInventoryPane): seq[ItemGroup] {.impl: "inventoryscreen_getItems".} =
  if self.inventoryPane == pane:
    let size = self.client.getLocalPlayer().getSupplies().getContainerSize(ContainerID(0))
    if size != 0x12:
      var slot = 0x12'i32
      while true:
        let copy = initItemInstance(self.client.getLocalPlayer().getSupplies().inventoryItem(slot - 9)[])
        result.add ItemGroup(item: copy, count: int32(copy.count))
        slot += 1
        if size == slot:
          break
  elif self.armorPane == pane:
    let size = self.client.getLocalPlayer().getSupplies().getContainerSize(ContainerID(0))
    if size != 9:
      var slot = 9'i32
      while true:
        let item = self.client.getLocalPlayer().getSupplies().inventoryItem(slot)
        if item.present() and (item[].isWearableItem() or item[].isOffhandItem()):
          let copy = initItemInstance(item[])
          result.add ItemGroup(item: copy, count: int32(copy.count))
        slot += 1
        if size == slot:
          break
  elif self.craftingPane == pane:
    result = copyItemGroups(self.craftingGroups)
  else:
    for category in 0 .. 3:
      if self.creativePanes[category] == pane:
        return copyItemGroups(InventoryScreen.mFilteredItems[category])

proc renderGridItem(self: InventoryScreen, item: ItemInstance, status: InventoryScreenIngredientSlotStatus, x: int32, y: int32) {.impl: "inventoryscreen_renderGridItem".} =
  if item.valid and item.item != nil and not item.isNull():
    let renderer = ItemRenderer.getInstance()
    var shown = initItemInstance(item)
    if not shown.isDamageableItem() and shown.getAuxValue() == 0x7fff:
      shown.setAuxValue(0)
    renderer.renderGuiItemNew(shown, 0, float32(x), float32(y), 1.0, (if int32(status) == 2: 1.0'f32 else: 0.5'f32), 1.0, false)

proc filterRecipeList(self: InventoryScreen, recipes: seq[Recipe]): seq[Recipe] {.impl: "inventoryscreen_filterRecipeList".} =
  result = newSeqOfCap[Recipe](recipes.len)
  let gridLimit = int32(ord(int32(self.craftingType) != 0))
  for recipe in recipes:
    if recipe.isMultiRecipe():
      result.add recipe
    elif recipe.getCraftingSize() <= gridLimit:
      result.add recipe

proc refreshCraftingItemList(self: InventoryScreen, recipes: seq[Recipe]) {.impl: "inventoryscreen_refreshCraftingItemList".} =
  self.craftingItems.setLen(0)
  self.craftingGroups.setLen(0)
  var pack = self.getPlayerInventoryItemPack()
  for recipe in recipes:
    if recipe.isMultiRecipe():
      continue
    let output = addr recipe.getResultItem()[][0]
    var ingredients = recipe.getItemPack()[].getItemInstances()
    let entry = newCItem(output[], recipe, output[].getName())
    self.craftingItems.add entry
    entry.unk4c = true
    if output.blockObj == Block.mWool:
      entry.sortText = "Wool " & entry.text
    elif output.item == Item.mDye_powder:
      entry.sortText = "ZDye " & entry.text
    elif output.blockObj == Block.mStainedClay:
      entry.sortText = "ZStainedClay " & entry.text
    var total = 0'i32
    for ingredient in ingredients.mitems:
      let owned = self.getNumberOfIngredients(ingredient, pack)
      let needed = initItemInstance(ingredient)
      entry.reqItems.add CItemReqItem(item: needed, count: owned)
      entry.unk4c = entry.unk4c and int32(needed.count) <= owned
      let times = owned div int32(needed.count)
      if times < entry.unk38:
        entry.unk38 = times
      total += owned
    if total == 0:
      self.craftingItems.setLen(self.craftingItems.len - 1)
  stdStableSort(self.craftingItems, proc (x, y: CItem): bool =
    if x.unk4c != y.unk4c: x.unk4c else: x.sortText < y.sortText)
  for entry in self.craftingItems:
    let shown = initItemInstance(entry.inst.getId(), 1, entry.inst.getAuxValue())
    if entry.unk38 == 30000:
      self.craftingGroups.add ItemGroup(item: shown, count: 0)
    else:
      self.craftingGroups.add ItemGroup(item: shown, count: min(entry.unk38, 0xff'i32))
  if self.currentItem == nil and self.craftingItems.len != 0:
    self.currentItem = self.craftingItems[0]
  self.noRecipesLabel.setVisible(self.craftingItems.len == 0 and int32(self.currentPane) == 1)
  self.updateCraftingButtonVisiblity()

proc setCurrentRecipe(self: InventoryScreen, recipe: Recipe) {.impl: "inventoryscreen_setCurrentRecipe".} =
  let output = initItemInstance(recipe.getResultItem()[][0])
  self.label310.setText(output.getName())
  if self.currentItem.unk38 < 1:
    self.label310.setColor(Color(r: cast[float32](0x3f19999a'u32), g: cast[float32](0x3f19999a'u32), b: cast[float32](0x3f19999a'u32), a: 1.0))
  else:
    self.label310.setColor(Color.WHITE)
  self.refreshCraftingGrid(recipe)
  self.updateCraftingButtonVisiblity()
  if self.craftingPane != nil:
    var selected = self.craftingPane.getSelectedItemId()
    for i in 0 ..< self.craftingItems.len:
      if output.sameItemAndAux(self.craftingItems[i].inst) and self.craftingItems[i].recipe == recipe:
        selected = int32(i)
        break
    self.craftingPane.setSelected(selected, true)

proc updateTabButtonSelection(self: InventoryScreen) {.impl: "inventoryscreen_updateTabButtonSelection".} =
  if self.tabElements.len == 0:
    return
  var i = 0
  while true:
    if i == int(cast[uint32](self.buttonIndex)):
      discard self.tabElements[i].isSelected()
      self.buttonClicked(Button(self.tabElements[i]))
    i += 1
    if not (i < self.tabElements.len):
      break

proc getPlayerInventoryItemPack(self: InventoryScreen): ItemPack {.impl: "inventoryscreen_getPlayerInventoryItemPack".} =
  result = initItemPack()
  if self.client.getLocalPlayer() == nil:
    return
  let supplies = self.client.getLocalPlayer().getSupplies()
  let size = supplies.getContainerSize(ContainerID(0))
  if size != 9:
    var slot = 9'i32
    while true:
      let item = supplies.inventoryItem(slot)
      if item.present():
        let ingredient = ItemPack.getRecipeItemInstance(item[])
        result.add(ingredient.getId(), ingredient.getAuxValue(), int32(item.count))
      slot += 1
      if size == slot:
        break

proc getNumberOfIngredients(self: InventoryScreen, item: var ItemInstance, pack: var ItemPack): int32 {.impl: "inventoryscreen_getNumberOfIngredients".} =
  if not Recipe.isAnyAuxValue(item) and item.getAuxValue() == 0x7fff and not item.isDamageableItem():
    for aux in 0'i32 .. 15:
      result += pack.getCount(item.getId(), aux)
    return
  pack.getCount(item.getId(), item.getAuxValue())

proc updateCraftingButtonVisiblity(self: InventoryScreen) {.impl: "inventoryscreen_updateCraftingButtonVisiblity".} =
  var found = false
  for entry in self.craftingItems:
    if entry.recipe == self.currentItem.recipe:
      found = true
      break
  self.craftButton.setActiveAndVisibility(found and int32(self.currentPane) == 1)

proc addItemCreativeScreen(self: InventoryScreen, item: var ItemInstance, a1: bool, a2: bool): int32 {.impl: "inventoryscreen_addItemCreativeScreenV2".} =
  let supplies = self.client.getLocalPlayer().getSupplies()
  let existing = supplies.getLinkedSlotForExactItem(item)
  let numSlots = self.client.getGuiData().getNumSlots()
  let selected = supplies.getSelectedSlot().slot
  block place:
    if existing < 0 or numSlots <= existing:
      if a1:
        return -1
      var slot = supplies.getLinkedSlot(selected)
      if cast[uint32](slot) > 0x2c:
        discard supplies.add(item, false)
        slot = supplies.getSlotWithItem(item, true, true)
        result = -1
        if slot < 0:
          break place
      var count = 1'u8
      if a2:
        count = item.getMaxStackSize()
      let limit = item.getMaxStackSize()
      item.count = if count <= limit: count else: limit
      supplies.setItem(slot, item, ContainerID(0))
      discard supplies.linkSlot(selected, slot)
      supplies.setItem(selected, item, ContainerID(0))
      result = slot
    else:
      result = supplies.getLinkedSlot(selected)
      var current = initItemInstance(supplies.inventoryItem(result)[])
      if not current.valid or current.item == nil or current.isNull() or not current.sameItemAndAux(item):
        if a1:
          return -1
        discard supplies.linkSlot(selected, supplies.getLinkedSlot(existing))
        discard supplies.linkSlot(existing, result)
      elif current.count < current.getMaxStackSize():
        let wanted = if a2: current.getMaxStackSize() else: current.count + 1
        current.count = current.getMaxStackSize()
        if wanted <= current.count:
          current.count = wanted
        supplies.setItem(result, current, ContainerID(0))
  let selectedItem = supplies.getSelectedItem()
  if selectedItem.present():
    let gui = self.client.getGuiData()
    let name = selectedItem[].getName()
    gui.showPopupNotice(name, selectedItem[].getEffectName())
  let gui = self.client.getGuiData()
  gui.flashSlot(supplies.getSelectedSlot().slot)

proc refreshCraftingGrid(self: InventoryScreen, recipe: Recipe) {.impl: "inventoryscreen_refreshCraftingGrid".} =
  var pack = self.getPlayerInventoryItemPack()
  for slot in self.grid.mitems:
    slot.status = 1
    slot.item = nil
  self.updateIngredientCountFromRecipe(recipe, true, pack)
  self.updateIngredientCountFromRecipe(recipe, false, pack)

proc updateIngredientCountFromRecipe(self: InventoryScreen, recipe: Recipe, a1: bool, pack: var ItemPack) {.impl: "inventoryscreen_updateIngredientCountFromRecipe".} =
  for x in 0'i32 .. 2:
    for y in 0'i32 .. 2:
      let ingredient = recipe.getIngredient(x, y, int32(ord(int32(self.craftingType) != 0)))
      let slot = addr self.grid[x + 3 * y]
      if not ingredient.present():
        slot.status = 0
        continue
      if a1:
        if not Recipe.isAnyAuxValue(ingredient[]) and ingredient[].getAuxValue() == 0x7fff:
          for aux in 0'i32 .. 15:
            if pack.remove(ingredient[].getId(), aux, 1):
              slot.status = 2
              break
          var shown = new ItemInstance
          shown[] = initItemInstance(ingredient[])
          slot.item = shown
      else:
        if pack.remove(ingredient[].getId(), ingredient[].getAuxValue(), 1):
          slot.status = 2
        var shown = new ItemInstance
        shown[] = initItemInstance(ingredient[])
        slot.item = shown

proc controllerDirectionChanged(self: InventoryScreen, stick: int32, direction: StickDirection) {.impl: "inventoryscreen_controllerDirectionChanged".} =
  if stick == 1:
    self.selectInDirection(direction)

proc selectInDirection(self: InventoryScreen, direction: StickDirection) {.impl: "inventoryscreen_selectInDirection".} =
  let paneType = int32(self.currentPane)
  if paneType == 2:
    self.handleArmorJoyStickNavigation(direction)
  elif paneType == 1:
    if self.craftingItems.len != 0:
      self.craftingPane.setControllerDirection(direction)
      self.setCurrentRecipe(self.craftingItems[self.craftingPane.getSelectedItemId()].recipe)
      self.currentItem = self.craftingItems[self.craftingPane.getSelectedItemId()]
  else:
    let pane = if paneType == 0: self.inventoryPane else: self.creativePanes[paneType - 3]
    pane.setControllerDirection(direction)

proc controllerDirectionHeld(self: InventoryScreen, stick: int32, direction: StickDirection) {.impl: "inventoryscreen_controllerDirectionHeld".} =
  if stick != 1:
    return
  let paneType = int32(self.currentPane)
  var pane: TouchInventoryPane
  if paneType == 2:

    pane = if self.armorListFocused: self.armorPane else: self.craftingPane
  elif paneType == 1:
    pane = self.craftingPane
  elif paneType == 0:
    pane = self.inventoryPane
  else:
    pane = self.creativePanes[paneType - 3]
  pane.setControllerDirection(direction)

proc handleArmorJoyStickNavigation(self: InventoryScreen, direction: StickDirection) {.impl: "inventoryscreen_handleArmorJoyStickNavigation".} =
  if int32(direction) == 0:
    return
  if self.armorListFocused:
    self.handleArmorInventoryNavigation(direction)
  else:
    self.handleArmorSlotNavigation(direction)

proc handleArmorInventoryNavigation(self: InventoryScreen, direction: StickDirection) {.impl: "inventoryscreen_handleArmorInventoryNavigation".} =
  if self.armorPane.getNumItems() <= self.armorItemIndex:
    self.armorItemIndex = self.armorPane.getSelectedItemId()
  var index: int32
  case int32(direction)
  of 1:
    index = self.armorItemIndex - self.armorPane.getColumns()
    if index < 0:
      return
  of 2:
    index = self.armorPane.getColumns() + self.armorItemIndex
    if cast[uint32](self.armorItems.len) <= cast[uint32](index):
      return
  of 3:
    index = if self.armorItemIndex < 1: int32(self.armorItems.len) - 1 else: self.armorItemIndex - 1
  of 4:
    index = self.armorItemIndex + 1
    if index mod self.armorPane.getColumns() == 0 or index == int32(self.armorItems.len):
      self.armorListFocused = false
      self.armorPane.setRenderSelected(false)
      return
  else:
    return
  self.armorItemIndex = index
  self.armorPane.onNavigate(index)

proc handleArmorSlotNavigation(self: InventoryScreen, direction: StickDirection) {.impl: "inventoryscreen_handleArmorSlotNavigation".} =
  case int32(direction)
  of 1:
    self.armorSlotIndex = if self.armorSlotIndex > 0: self.armorSlotIndex - 1 else: 4
  of 2:
    self.armorSlotIndex = if self.armorSlotIndex > 3: 0'i32 else: self.armorSlotIndex + 1
  of 3, 4:
    if self.armorItems.len != 0:
      self.armorListFocused = true
      self.armorPane.setRenderSelected(true)
  else:
    discard

proc handleScrollWheel(self: InventoryScreen, delta: float32): bool {.impl: "inventoryscreen_handleScrollWheel".} =
  let paneType = int32(self.currentPane)
  var pane: TouchInventoryPane
  if paneType == 2:
    pane = self.armorPane
    if pane == nil:
      return false
  elif paneType == 1:
    pane = self.craftingPane
    if pane == nil:
      return false
  elif paneType == 0:
    pane = self.inventoryPane
    if pane == nil:
      return false
  else:
    pane = self.creativePanes[paneType - 3]
  pane.handleMouseInput(delta)

proc isModal(self: InventoryScreen): bool {.impl: "inventoryscreen_isModal".} =
  true

proc closeOnPlayerHurt(self: InventoryScreen): bool {.impl: "inventoryscreen_closeOnPlayerHurt".} =
  true

proc handleButtonRelease(self: InventoryScreen, button: int16) {.impl: "inventoryscreen_handleButtonRelease".} =
  if int16(self.client.getInput().getNameId("button.menu_ok")) == button:
    self.unk28c[2] = -1
    return
  if int16(self.client.getInput().getNameId("button.menu_up")) == button:
    self.buttonIndex = InventoryScreen.tabAbove[self.buttonIndex]
    self.updateTabButtonSelection()
    self.minecraftGame.playUI("random.click", 1.0, 1.0)
  elif int16(self.client.getInput().getNameId("button.menu_down")) == button:
    self.buttonIndex = InventoryScreen.tabBelow[self.buttonIndex]
    self.updateTabButtonSelection()
    self.minecraftGame.playUI("random.click", 1.0, 1.0)
  else:
    var sideways = int16(self.client.getInput().getNameId("button.menu_left")) == button
    if not sideways:
      sideways = int16(self.client.getInput().getNameId("button.menu_right")) == button
    if not sideways:
      Screen_handleButtonRelease(self, button)
      return
    if not self.client.getLocalPlayer().isInCreativeMode():
      return
    self.buttonIndex = InventoryScreen.tabAcross[self.buttonIndex]
    self.updateTabButtonSelection()
    self.minecraftGame.playUI("random.click", 1.0, 1.0)

proc populateFilteredItems(T: typedesc[InventoryScreen]) {.impl: "inventoryscreen_populateFilteredItems".} =
  for item in InventoryScreen.mItems:
    var category = 1'i32
    if item.blockObj != nil:
      category = int32(item.blockObj.getCreativeCategory())
      if cast[uint32](category - 1) >= 4:
        continue
    elif item.item != nil:
      category = int32(item.item.category)
      if cast[uint32](category - 1) >= 4:
        continue
    let copy = initItemInstance(item)
    InventoryScreen.mFilteredItems[category - 1].add ItemGroup(item: copy, count: int32(copy.count))

proc populateItem(T: typedesc[InventoryScreen], item: ItemInstance) {.impl: "inventoryscreen_populateItem".} =
  InventoryScreen.mItems.add initItemInstance(item)

proc clearPopulatedItems(T: typedesc[InventoryScreen]) {.impl: "inventoryscreen_clearPopulatedItems".} =
  InventoryScreen.mItems.setLen(0)
  for group in InventoryScreen.mFilteredItems.mitems:
    group.setLen(0)

proc getScreenName(self: InventoryScreen): string {.impl: "inventoryscreen_getScreenName".} =
  let crafting = int32(self.craftingType) == 2
  let creative = self.client.getLocalPlayer().isCreative()
  if crafting:
    "crafting_screen"
  elif creative:
    "creative_inventory_screen"
  else:
    "survival_inventory_screen"

proc getScreenNameW(self: InventoryScreen): seq[uint32] {.impl: "inventoryscreen_getScreenNameW".} =
  let crafting = int32(self.craftingType) == 2
  let creative = self.client.getLocalPlayer().isCreative()
  let name = if crafting: "crafting_screen" elif creative: "creative_inventory_screen" else: "survival_inventory_screen"
  for c in name:
    result.add uint32(c)

proc getSendEvents(self: InventoryScreen): bool {.impl: "inventoryscreen_getSendEvents".} =
  int32(self.craftingType) == 2
