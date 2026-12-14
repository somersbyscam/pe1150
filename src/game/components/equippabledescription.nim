import api
import game/components/componentstypes

proc addAccepted(slot: var SlotDescriptor, item: Item) =
  if item != nil:
    var ii: ItemInstance
    construct(ii, item)
    slot.acceptedItems.add ii

proc parseData(self: EquippableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "equippabledescription_parseData".} =
  var list = JsonValue(kind: jvNull)
  parser.parse(doc, json, list, "slots", "List of slots and the item that can be equipped")
  if not list.isNull and list.isArray:
    for v in list:
      var entry = v
      if entry.isObject:
        var slot: SlotDescriptor
        construct(slot)
        slot.slot = entry["slot"].asInt(0)
        let accepted = entry["accepted_items"]
        if not accepted.isNull:
          if not accepted.isString:
            if accepted.isArray:
              for a in accepted:
                if not a.isString:
                  if a.isObject:
                    addAccepted(slot, Item.lookupByName(a["item"].asString(""), true))
                else:
                  addAccepted(slot, Item.lookupByName(a.asString(""), true))
          else:
            addAccepted(slot, Item.lookupByName(accepted.asString(""), true))
        parser.parse(doc, entry, slot.item, "item", "", "Name of the item that can be equipped for this slot")
        if slot.item != nil:
          parser.parse(doc, entry, slot.interactText, "interact_text", "", "Text to be displayed when the entity can be equipped with this item")
          parser.parse(doc, entry, slot.onEquip, "on_equip", "Event to trigger when this entity is equipped with this item")
          parser.parse(doc, entry, slot.onUnequip, "on_unequip", "Event to trigger when this item is removed from this entity")
          self.slots.add slot

proc destruct(self: EquippableDescription) {.impl: "equippabledescription_destruct".} = discard
