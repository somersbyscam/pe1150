import api

proc construct(self: var SlotDescriptor) {.impl: "slotdescriptor_construct".} =
  self.onEquip.filter.environment.every.unk4 = 1.0
  self.onEquip.filter.environment.every.unk8 = 0x1000000
  self.onEquip.filter.environment.any.unk4 = 1.0
  self.onEquip.filter.environment.any.unk8 = 0x1000000
  self.onUnequip.filter.environment.every.unk4 = 1.0
  self.onUnequip.filter.environment.every.unk8 = 0x1000000
  self.onUnequip.filter.environment.any.unk4 = 1.0
  self.onUnequip.filter.environment.any.unk8 = 0x1000000

proc destruct(self: var SlotDescriptor) {.impl: "slotdescriptor_destruct".} = discard

proc construct(self: var SlotDescriptor, other: SlotDescriptor) {.impl: "slotdescriptor_constructV2".} =
  self = other
  self.acceptedItems = copyItems(other.acceptedItems)

proc assign(self: var SlotDescriptor, other: SlotDescriptor): var SlotDescriptor {.impl: "slotdescriptor_assign".} =
  self = other
  self.acceptedItems = copyItems(other.acceptedItems)
  self
