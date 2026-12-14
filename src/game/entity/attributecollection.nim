import api

proc instance(T: typedesc[AttributeCollection]): ptr AttributeCollection {.impl: "attributecollection_instance".} =
  if not AttributeCollection.mInstanceInit:
    AttributeCollection.mInstanceInit = true
  addr AttributeCollection.mInstance

proc addAttribute(self: var AttributeCollection, name: string, attribute: ptr Attribute) {.impl: "attributecollection_addAttribute".} =
  self.attributes[name] = attribute

proc getAttribute(self: var AttributeCollection, name: string): ptr Attribute {.impl: "attributecollection_getAttribute".} =
  if name in self.attributes:
    return self.attributes.getOrDefault(name, nil)

  for a in self.attributes.values:
    return a
  nil

proc destruct(self: var AttributeCollection) {.impl: "attributecollection_destruct".} =
  self.attributes.clear()

proc hasAttribute(T: typedesc[AttributeCollection], name: string): bool {.impl: "attributecollection_hasAttribute".} =
  name in AttributeCollection.instance()[].attributes
