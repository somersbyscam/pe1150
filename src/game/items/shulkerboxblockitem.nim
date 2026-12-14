import api, itemutil

proc construct(self: ShulkerBoxBlockItem, name: string, id: int32, parentBlock: Block) {.impl: "shulkerboxblockitem_construct".} =
  construct(AuxDataBlockItem(self), name, id, parentBlock)

proc appendFormattedHovertext(self: ShulkerBoxBlockItem, inst: ItemInstance, level: Level, text: var string, showCategory: bool) {.impl: "shulkerboxblockitem_appendFormattedHovertext".} =
  Item_appendFormattedHovertext(self, inst, level, text, showCategory)
  let list = self.buildContainedItemList(inst)
  if list.len != 0:
    text.add("\n" & list)

proc buildContainedItemList(self: ShulkerBoxBlockItem, inst: ItemInstance): string {.impl: "shulkerboxblockitem_buildContainedItemList".} =
  result = ""
  let data = inst.getUserData()
  if not inst.hasUserData():
    return
  if not data.contains("Items"):
    return
  let list = data.getList("Items")
  if list == nil:
    return
  var extra = 0'i32
  var i = 0'i32
  while list.size() > i:
    if i >= 5:
      extra = extra + 1
      i = i + 1
      continue
    let tag = list.get(i)
    if int32(tag.getId()) != 10:
      i = i + 1
      continue
    var item = initItemInstance()
    item.load(CompoundTag(tag))
    if i != 0:
      result.add("\n")
    result.add(formatGray & item.getName() & " x" & $item.count)
    i = i + 1
  if extra < 1:
    return
  result.add("\nand " & formatGray & $extra & " more...")

proc buildDescriptionName(self: ShulkerBoxBlockItem, inst: ItemInstance): string {.impl: "shulkerboxblockitem_buildDescriptionName".} =
  let aux = int32(cast[int16](uint16(inst.getAuxValue() and 0xffff)))
  I18n.get("tile.shulkerBox" & DyePowderItem.COLOR_DESCS_MIXED_CASE[0xf - aux] & ".name")

proc buildEffectDescriptionName(self: ShulkerBoxBlockItem, inst: ItemInstance): string {.impl: "shulkerboxblockitem_buildEffectDescriptionName".} =
  result = ""
  let list = self.buildContainedItemList(inst)
  if list.len != 0:
    result.add(list & formatReset)

proc destruct(self: ShulkerBoxBlockItem) {.impl: "shulkerboxblockitem_destruct".} = Item_destruct(self)
