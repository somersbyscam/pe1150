import api
import game/components/componentstypes

proc parseData(self: ContainerDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "containerdescription_parseData".} =
  var typeName = ""
  parser.parse(doc, json, typeName, "container_type", "none", "Type of container this entity has. Can be horse, minecart_chest, minecart_hopper, inventory, container or hopper")
  self.containerType = Container.StringToContainerType(typeName)
  parser.parse(doc, json, self.inventorySize, "inventory_size", 5, "Number of slots the container has")
  parser.parse(doc, json, self.linkedSlotsSize, "linked_slots_size", 0, "Number of linked slots (e.g. Player Hotbar) the container has")
  parser.parse(doc, json, self.canBeSiphonedFrom, "can_be_siphoned_from", false, "If true, the contents of this inventory can be removed by a hopper")
  parser.parse(doc, json, self.private, "private", false, "If true, only the entity can access the inventory")
  parser.parse(doc, json, self.restrictToOwner, "restrict_to_owner", false, "If true, the entity's inventory can only be accessed by its owner or itself")
  self.additionalSlotsPerStrength = json["additional_slots_per_strength"].asInt(self.additionalSlotsPerStrength)

proc destruct(self: ContainerDescription) {.impl: "containerdescription_destruct".} = discard
