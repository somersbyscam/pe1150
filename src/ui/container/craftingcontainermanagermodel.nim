import std/strutils
import api
import ui/container/uicontainertypes

proc construct(self: CraftingContainerManagerModel, containerId: ContainerID, player: Player, isWorkBench: bool, pos: BlockPos) {.impl: "craftingcontainermanagermodel_construct".} =
  construct(ContainerManagerModel(self), containerId, player)
  self.blockPos = pos
  self.isWorkBench = isWorkBench
  CraftingContainerManagerModel_init(self)

proc destruct(self: CraftingContainerManagerModel) {.impl: "craftingcontainermanagermodel_destruct".} =
  self.searchString = ""
  self.unk8c.setLen(0)
  for list in self.unk38.mitems:
    list.setLen(0)
  ContainerManagerModel_destruct(self)

proc getItems(self: CraftingContainerManagerModel): seq[ItemInstance] {.impl: "craftingcontainermanagermodel_getItems".} =
  @[]

proc setSlot(self: CraftingContainerManagerModel, slot: int32, item: ItemInstance) {.impl: "craftingcontainermanagermodel_setSlot".} =
  discard

proc getSlot(self: CraftingContainerManagerModel, slot: int32): var ItemInstance {.impl: "craftingcontainermanagermodel_getSlot".} =
  ItemInstance.EMPTY_ITEM

proc setData(self: CraftingContainerManagerModel, id: int32, value: int32) {.impl: "craftingcontainermanagermodel_setData".} =
  discard

proc broadcastChanges(self: CraftingContainerManagerModel) {.impl: "craftingcontainermanagermodel_broadcastChanges".} =
  discard

proc matchesSearch(self: CraftingContainerManagerModel, item: ItemInstance): bool =
  let search = Util.toLower(self.searchString)
  if search.len == 0:
    return true
  if not present(item):
    return false
  if Util.toLower(item.getName()).find(search) != -1:
    return true
  Util.toLower(item.getEffectName()).find(search) != -1

proc fillModel(model: ContainerModel, items: seq[ItemInstance]) =
  for i in 0 ..< items.len:
    model.setItem(int32(i), items[i])

proc init(self: CraftingContainerManagerModel) {.impl: "craftingcontainermanagermodel_init".} =
  let self {.cursor.} = self
  if not self.isWorkBench:
    self.addContainer(createModel(newArmorContainerModel(cenArmor, 4, self.player)))
    self.addContainer(createModel(newOffhandContainerModel(cenOffhand, 1, self.player)))
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  self.addContainer(createModel(newContainerModel(cenCraftingInput, if self.isWorkBench: 9'i32 else: 4'i32, 0)))
  self.addContainer(createModel(newContainerModel(cenCraftingOutput, 1, 0)))
  if not self.isWorkBench:

    for i in 0 .. 4:
      self.unk38[i].setLen(0)
    self.unk8c.setLen(0)
    if self.player.isCreative():
      for entry in Item.mCreativeList:
        let category =
          if entry.blockObj != nil: entry.blockObj.getCreativeCategory()
          else: entry.item.category
        var copy = initItemInstance(entry)
        copy.count = if copy.getMaxStackSize() != 0: 1'u8 else: 0'u8
        self.unk38[int(category)].add initItemInstance(copy)
        self.unk8c.add initItemInstance(copy)
    let building = createModel(newContainerModel(cenCreativeBuildingBlocks, int32(self.unk38[1].len), 0))
    let decorations = createModel(newContainerModel(cenCreativeDecorations, int32(self.unk38[2].len), 0))
    let tools = createModel(newContainerModel(cenCreativeTools, int32(self.unk38[3].len), 0))
    let misc = createModel(newContainerModel(cenCreativeMiscellaneous, int32(self.unk38[4].len), 0))
    let filter = proc (item: ItemInstance): bool {.closure, raises: [].} =
      self.matchesSearch(item)
    let search = createModel(newFilteredContainerModel(cenCreativeSearch, int32(self.unk8c.len), filter))
    fillModel(building, self.unk38[1])
    fillModel(decorations, self.unk38[2])
    fillModel(tools, self.unk38[3])
    fillModel(misc, self.unk38[4])
    fillModel(search, self.unk8c)
    self.addContainer(building)
    self.addContainer(decorations)
    self.addContainer(tools)
    self.addContainer(misc)
    self.addContainer(search)
  MinecraftEventing.fireEventCraftingSessionStart(self.getPlayer(), if self.isWorkBench: 2'u32 else: 0'u32)

proc closeCraftingScreen(self: CraftingContainerManagerModel) {.impl: "craftingcontainermanagermodel_closeCraftingScreen".} =
  MinecraftEventing.fireEventCraftingSessionEnd(self.getPlayer())

proc getIsWorkBench(self: CraftingContainerManagerModel): bool {.impl: "craftingcontainermanagermodel_getIsWorkBench".} =
  self.isWorkBench

proc isValid(self: CraftingContainerManagerModel, distance: float32): bool {.impl: "craftingcontainermanagermodel_isValid".} =
  if not ContainerManagerModel_isValid(self, distance):
    return false
  if self.isWorkBench:
    if self.player.getRegion().getBlockAndData(self.blockPos).id.value != Block.mWorkBench.blockId.value:
      return false
    let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
    let center = initVec3(BlockPos(x: half.x +% self.blockPos.x, y: half.y +% self.blockPos.y, z: half.z +% self.blockPos.z))
    if distance * distance < self.player.distanceSqrToBlockPosCenter(initBlockPos(center)):
      return false
  true

proc isWorkbenchValid(self: CraftingContainerManagerModel): bool {.impl: "craftingcontainermanagermodel_isWorkbenchValid".} =
  self.player.getRegion().getBlockAndData(self.blockPos).id.value == Block.mWorkBench.blockId.value

proc fireItemCraftedEvent(self: CraftingContainerManagerModel, item: ItemInstance) {.impl: "craftingcontainermanagermodel_fireItemCraftedEvent".} =
  MinecraftEventing.fireEventItemCrafted(self.getPlayer(), item)

proc fireItemAcquiredEvent(self: CraftingContainerManagerModel, item: ItemInstance, count: int32) {.impl: "craftingcontainermanagermodel_fireItemAcquiredEvent".} =
  MinecraftEventing.fireEventItemAcquired(self.getPlayer(), item, uint32(count), MinecraftEventingAcquisitionMethod(2))

proc sendCraftedPacket(self: CraftingContainerManagerModel, packet: CraftingEventPacket) {.impl: "craftingcontainermanagermodel_sendCraftedPacket".} =
  self.player.getLevel().getPacketSender().send(packet)

proc setSearchString(self: CraftingContainerManagerModel, search: string) {.impl: "craftingcontainermanagermodel_setSearchString".} =
  self.searchString = search
  self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenCreativeSearch]).containerContentChanged(0)

proc getSearchString(self: CraftingContainerManagerModel): string {.impl: "craftingcontainermanagermodel_getSearchString".} =
  self.searchString
