import api, itemutil

proc construct(self: CoalItem, name: string, id: int32) {.impl: "coalitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.charcoalIcon = initTextureUVCoordinateSet()
  discard self.setStackedByData(true)
  discard self.setMaxDamage(0)

proc destruct(self: CoalItem) {.impl: "coalitem_destruct".} = Item_destruct(self)

proc setIcon(self: CoalItem, name: string, index: int32): Item {.impl: "coalitem_setIcon".} =
  self.icon = firstUv(Item.getTextureItem(name)[], index)
  self.charcoalIcon = Item.mItemTextureAtlas.getTextureItem("charcoal").uvs[0][0]
  self

proc buildDescriptionName(self: CoalItem, inst: ItemInstance): string {.impl: "coalitem_buildDescriptionName".} =
  if cast[int16](uint16(inst.getAuxValue() and 0xffff)) == 1:
    return I18n.get(Item.ICON_DESCRIPTION_PREFIX & "charcoal.name")
  I18n.get(Item.ICON_DESCRIPTION_PREFIX & "coal.name")

proc getIcon(self: CoalItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "coalitem_getIcon".} =
  if aux == 1:
    return addr self.charcoalIcon
  self.icon
