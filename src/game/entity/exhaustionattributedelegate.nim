import api

proc construct(self: ExhaustionAttributeDelegate, instance: AttributeInstance) {.impl: "exhaustionattributedelegate_construct".} =
  construct(AttributeInstanceDelegate(self), instance)

proc tick(self: ExhaustionAttributeDelegate) {.impl: "exhaustionattributedelegate_tick".} =
  let instance = self.getMutableInstance()
  if instance != nil:

    if 4.0'f32 <= instance.getCurrentValue():
      instance.addBuff(newInstantaneousAttributeBuff(-4.0, AttributeBuffType(8)))
      for handle in instance.getListeners():
        let listener = handle.getMutableInstance()
        if listener != nil:
          listener.notify(0)

proc destruct(self: ExhaustionAttributeDelegate) {.impl: "exhaustionattributedelegate_destruct".} =
  discard
