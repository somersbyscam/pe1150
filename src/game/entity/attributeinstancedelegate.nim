import api

proc construct(self: AttributeInstanceDelegate, instance: AttributeInstance) {.impl: "attributeinstancedelegate_construct".} =
  self.handle = instance.getHandle()

proc destruct(self: AttributeInstanceDelegate) {.impl: "attributeinstancedelegate_destruct".} =
  discard

proc tick(self: AttributeInstanceDelegate) {.impl: "attributeinstancedelegate_tick".} =
  discard

proc notify(self: AttributeInstanceDelegate, kind: int64) {.impl: "attributeinstancedelegate_notify".} =
  discard

proc change(self: AttributeInstanceDelegate, oldValue: float32, newValue: float32, info: AttributeBuffInfo): bool {.impl: "attributeinstancedelegate_change".} =
  true

proc getBuffValue(self: AttributeInstanceDelegate, buff: AttributeBuff): float32 {.impl: "attributeinstancedelegate_getBuffValue".} =
  buff.getAmount()

proc getInstance(self: AttributeInstanceDelegate): AttributeInstance {.impl: "attributeinstancedelegate_getInstance".} =
  self.handle.getInstance()

proc getMutableInstance(self: AttributeInstanceDelegate): AttributeInstance {.impl: "attributeinstancedelegate_getMutableInstance".} =
  self.handle.getMutableInstance()
