import api

proc getMutableInstance(self: var BaseAttributeMap, attribute: Attribute): AttributeInstance {.impl: "baseattributemap_getMutableInstance".} =
  self.instances.getOrDefault(attribute.name, nil)

proc getMutableInstance(self: var BaseAttributeMap, name: string): AttributeInstance {.impl: "baseattributemap_getMutableInstanceV2".} =
  self.instances.getOrDefault(name, nil)

proc getInstance(self: BaseAttributeMap, attribute: Attribute): AttributeInstance {.impl: "baseattributemap_getInstance".} =
  if attribute.name in self.instances:
    return self.instances.getOrDefault(attribute.name, nil)
  BaseAttributeMap.mInvalidInstance

proc getInstance(self: BaseAttributeMap, name: string): AttributeInstance {.impl: "baseattributemap_getInstanceV2".} =
  if name in self.instances:
    return self.instances.getOrDefault(name, nil)
  BaseAttributeMap.mInvalidInstance

proc registerAttribute(self: var BaseAttributeMap, attribute: Attribute): AttributeInstance {.impl: "baseattributemap_registerAttribute".} =
  let name = attribute.getName()
  if name notin self.instances:

    let coll = AttributeCollection.instance()
    var p: ptr Attribute = nil
    if name in coll[].attributes:
      p = coll[].attributes.getOrDefault(name, nil)
    if p == nil:
      p = create(Attribute)
      p[] = attribute
      coll[].addAttribute(name, p)
    self.instances[name] = newAttributeInstance(addr self, p)
  self.instances.getOrDefault(name, nil)

proc onAttributeModified(self: var BaseAttributeMap, instance: AttributeInstance) {.impl: "baseattributemap_onAttributeModified".} =
  if instance.attribute[].isClientSyncable():
    self.dirtyAttributes.add instance.getHandle()

proc removeAttributeModifier(self: var BaseAttributeMap, name: string, modifier: AttributeModifier) {.impl: "baseattributemap_removeAttributeModifier".} =
  let instance = self.instances.getOrDefault(name, nil)
  if instance != nil:
    instance.removeModifier(modifier)

proc addAttributeModifier(self: var BaseAttributeMap, name: string, modifier: AttributeModifier) {.impl: "baseattributemap_addAttributeModifier".} =
  let instance = self.instances.getOrDefault(name, nil)
  if instance != nil:
    instance.removeModifier(modifier)
    instance.addModifier2(modifier)

proc getDirtyAttributes(self: var BaseAttributeMap): seq[AttributeInstanceHandle] {.impl: "baseattributemap_getDirtyAttributes".} =
  self.dirtyAttributes

proc clearDirtyAttributes(self: var BaseAttributeMap) {.impl: "baseattributemap_clearDirtyAttributes".} =
  self.dirtyAttributes.setLen(0)

proc getSyncableAttributes(self: BaseAttributeMap): seq[AttributeInstanceHandle] {.impl: "baseattributemap_getSyncableAttributes".} =
  for instance in self.instances.values:
    if instance.getAttribute()[].isClientSyncable():
      result.add instance.getHandle()

proc begin(self: BaseAttributeMap): int32 {.impl: "baseattributemap_begin".} =
  self.instances.firstNode()

proc begin(self: var BaseAttributeMap): int32 {.impl: "baseattributemap_beginV2".} =
  self.instances.firstNode()

proc `end`(self: BaseAttributeMap): int32 {.impl: "baseattributemap_end".} =
  0

proc `end`(self: var BaseAttributeMap): int32 {.impl: "baseattributemap_endV2".} =
  0
