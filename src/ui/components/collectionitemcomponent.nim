import api

proc construct(self: CollectionItemComponent, owner: UIControl) {.impl: "collectionitemcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.collectionIndex = -1

proc clone(self: CollectionItemComponent, owner: UIControl): UIComponent {.impl: "collectionitemcomponent_clone".} =
  let copy = newCollectionItemComponent(owner)
  copy.collectionIndex = self.collectionIndex
  copy

proc getCollectionIndex(self: CollectionItemComponent): int32 {.impl: "collectionitemcomponent_getCollectionIndex".} = self.collectionIndex

proc setCollectionIndex(self: CollectionItemComponent, index: int32) {.impl: "collectionitemcomponent_setCollectionIndex".} = self.collectionIndex = index

proc destruct(self: CollectionItemComponent) {.impl: "collectionitemcomponent_destruct".} = discard
