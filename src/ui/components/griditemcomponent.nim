import api

proc construct(self: GridItemComponent, owner: UIControl) {.impl: "griditemcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.collectionIndex = -1
  self.gridPosition = GlmIVec2()

proc clone(self: GridItemComponent, owner: UIControl): UIComponent {.impl: "griditemcomponent_clone".} =
  let copy = newGridItemComponent(owner)
  copy.gridPosition = self.gridPosition
  copy.collectionIndex = self.collectionIndex
  copy

proc getCollectionIndex(self: GridItemComponent): int32 {.impl: "griditemcomponent_getCollectionIndex".} = self.collectionIndex

proc setCollectionIndex(self: GridItemComponent, index: int32) {.impl: "griditemcomponent_setCollectionIndex".} = self.collectionIndex = index

proc getGridPosition(self: GridItemComponent): GlmIVec2 {.impl: "griditemcomponent_getGridPosition".} = self.gridPosition

proc setGridPosition(self: GridItemComponent, position: GlmIVec2) {.impl: "griditemcomponent_setGridPosition".} = self.gridPosition = position

proc destruct(self: GridItemComponent) {.impl: "griditemcomponent_destruct".} = discard
