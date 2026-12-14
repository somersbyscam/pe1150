import api
import ui/components/controlhelpers
import ui/core/uicoretypes

proc construct(self: CollectionComponent, owner: UIControl) {.impl: "collectioncomponent_construct".} =
  construct(UIComponent(self), owner)
  self.length = 0
  self.collectionName = ""
  self.controlBindings = @[]

proc clone(self: CollectionComponent, owner: UIControl): UIComponent {.impl: "collectioncomponent_clone".} =
  let copy = newCollectionComponent(owner)
  copy.collectionName = self.collectionName
  copy.controlBindings = self.controlBindings
  copy.length = self.length
  copy

proc getLength(self: CollectionComponent): int32 {.impl: "collectioncomponent_getLength".} = self.length

proc setLength(self: CollectionComponent, length: int32) {.impl: "collectioncomponent_setLength".} = self.length = length

proc getCollectionName(self: CollectionComponent): string {.impl: "collectioncomponent_getCollectionName".} = self.collectionName

proc setCollectionName(self: CollectionComponent, name: string) {.impl: "collectioncomponent_setCollectionName".} = self.collectionName = name

proc setControlBindings(self: CollectionComponent, bindings: seq[string]) {.impl: "collectioncomponent_setControlBindings".} =
  self.controlBindings = bindings
  self.getOwner().getComponent(FactoryComponent).destroyAll()

proc getControlBindings(self: CollectionComponent): seq[string] {.impl: "collectioncomponent_getControlBindings".} = self.controlBindings

proc refreshPanelItems(self: CollectionComponent) {.impl: "collectioncomponent_refreshPanelItems".} =
  let owner = self.getOwner()
  discard owner.broadcastEvent(self, newEvent(6))
  owner.getComponent(FactoryComponent).setFactoryIsChild(false)
  let length = self.length
  setBagInt(owner.getPropertyBag(), "#collection_number_size", length)
  var count = 0'i32
  for child in owner.getChildren():
    if child.getComponent(CollectionItemComponent) != nil:
      inc count
  if length < count:
    let factory = owner.getComponent(FactoryComponent)
    if factory != nil:
      factory.destroyAll()
      count = 0
  while count < length:
    let factory = owner.getComponent(FactoryComponent)
    if factory != nil:
      let bag = newUIPropertyBag()
      if count < int32(self.controlBindings.len):
        setBagString(bag, "name", self.controlBindings[count])
        setBagString(bag, "control_id", self.controlBindings[count])
      let created = factory.create(bag, true)
      if created != nil:
        owner.getScreenAction().updateControlCollection(created)
        created.getComponent(CollectionItemComponent).setCollectionIndex(count)
    inc count

proc destruct(self: CollectionComponent) {.impl: "collectioncomponent_destruct".} = discard
