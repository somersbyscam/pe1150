import api

proc construct(self: ComplexItem, name: string, id: int32) {.impl: "complexitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))

proc destruct(self: ComplexItem) {.impl: "complexitem_destruct".} = Item_destruct(self)

proc isComplex(self: ComplexItem): bool {.impl: "complexitem_isComplex".} = true

proc getUpdatePacket(self: ComplexItem, inst: ItemInstance, level: Level, entity: Entity): Packet {.impl: "complexitem_getUpdatePacket".} = nil
