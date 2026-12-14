import api
import ui/components/controlhelpers
import ui/core/uicoretypes

proc construct(self: GridComponent, owner: UIControl, controlFactory: UIControlFactory) {.impl: "gridcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.controlFactory = weak(controlFactory)
  self.gridRescalingType = UiOrientationType(2)
  self.gridFillDirection = UiOrientationType(2)
  self.maximumGridItems = 0

proc clone(self: GridComponent, owner: UIControl): UIComponent {.impl: "gridcomponent_clone".} =
  let copy = newGridComponent(owner, self.controlFactory.lock())
  copy.gridDimensions = self.gridDimensions
  if self.gridItemTemplate != nil:
    copy.gridItemTemplate = self.gridItemTemplate.clone(owner)
  copy.controlFactory = self.controlFactory
  copy.gridDimensionBinding = self.gridDimensionBinding
  copy.collectionName = self.collectionName
  copy.gridRescalingType = self.gridRescalingType
  copy.gridFillDirection = self.gridFillDirection
  copy.maximumGridItems = self.maximumGridItems
  copy

proc onNotifyChildAdded(self: GridComponent) {.impl: "gridcomponent_onNotifyChildAdded".} = self.reassignGridPositions()

proc reassignGridPositions(self: GridComponent) {.impl: "gridcomponent_reassignGridPositions".} =
  let count = int32(self.getOwner().getChildren().len)
  self.gridDimensions.x = 1
  self.gridDimensions.y = count
  var column = 0'i32
  var row = 0'i32
  for child in self.getOwner().getChildren():
    let item = child.getComponent(GridItemComponent)
    if item != nil:
      item.setCollectionIndex(self.gridDimensions.x * row + column)
      let position = GlmIVec2(x: column, y: row)
      inc column
      item.setGridPosition(position)
      if column == self.gridDimensions.x:
        column = 0
        inc row

proc onNotifyChildRemoved(self: GridComponent) {.impl: "gridcomponent_onNotifyChildRemoved".} = self.reassignGridPositions()

proc getGridDimensions(self: GridComponent): GlmIVec2 {.impl: "gridcomponent_getGridDimensions".} = self.gridDimensions

proc setGridDimensions(self: GridComponent, dimensions: GlmIVec2) {.impl: "gridcomponent_setGridDimensions".} = self.gridDimensions = dimensions

proc getGridItemTemplate(self: GridComponent): UIControl {.impl: "gridcomponent_getGridItemTemplate".} = self.gridItemTemplate

proc setGridItemTemplate(self: GridComponent, control: UIControl) {.impl: "gridcomponent_setGridItemTemplate".} =
  self.gridItemTemplate = control
  self.gridItemTemplate.setIsTemplate(true)

proc getGridDimensionBinding(self: GridComponent): string {.impl: "gridcomponent_getGridDimensionBinding".} = self.gridDimensionBinding

proc setGridDimensionBinding(self: GridComponent, binding: string) {.impl: "gridcomponent_setGridDimensionBinding".} = self.gridDimensionBinding = binding

proc getCollectionName(self: GridComponent): string {.impl: "gridcomponent_getCollectionName".} = self.collectionName

proc setCollectionName(self: GridComponent, name: string) {.impl: "gridcomponent_setCollectionName".} = self.collectionName = name

proc getGridItemTemplateSize(self: GridComponent): UiLayoutOffset {.impl: "gridcomponent_getGridItemTemplateSize".} =
  self.gridItemTemplate.getComponent(LayoutComponent).getSize()

proc refreshGridItems(self: GridComponent) {.impl: "gridcomponent_refreshGridItems".} =
  let self {.cursor.} = self
  let owner = self.getOwner()
  var event: ScreenEvent
  construct(event)
  event.kind = 6
  discard owner.broadcastEvent(self, event)
  if self.gridItemTemplate == nil:
    self.assignStaticGridItemIndexes()
    return
  var target = 0'i32
  if cast[uint32](int32(self.gridRescalingType)) < 2:
    target = self.maximumGridItems
  elif int32(self.gridRescalingType) == 2:
    target = self.gridDimensions.y *% self.gridDimensions.x
  setBagInt(owner.getPropertyBag(), "#grid_number_size", target)
  var count = 0'i32
  for child in owner.getChildren():
    if child.getComponent(GridItemComponent) != nil:
      inc count
  var index = 0'i32
  if target > 0 and owner.getChildren().len != 0:
    while true:
      let item = owner.getChildren()[index].getComponent(GridItemComponent)
      if item == nil:

        if index == int32(owner.getChildren().len):
          break
        continue
      item.setCollectionIndex(index)
      let child = owner.getChildren()[index]
      child.setPropertyBag(self.gridItemTemplate.getPropertyBag())
      let binding = child.getComponent(DataBindingComponent)
      if binding != nil:
        binding.resetBindings()
      owner.getChildren()[index].applyToChildren2(proc (control: UIControl) {.closure, raises: [].} =
        control.setPropertyBag(self.gridItemTemplate.getPropertyBag())
        let nested = control.getComponent(DataBindingComponent)
        if nested != nil:
          nested.resetBindings())
      self.getOwner().getScreenAction().updateControlCollection(owner.getChildren()[index])
      inc index
      if index >= target or index == int32(owner.getChildren().len):
        break
  if target < count:
    while index != int32(owner.getChildren().len):
      owner.removeChild(index)
  elif count < target:
    var i = count
    while true:
      self.createGridItemAt(i)
      inc i
      if i == target:
        break

proc assignStaticGridItemIndexes(self: GridComponent) {.impl: "gridcomponent_assignStaticGridItemIndexes".} =
  for child in self.getOwner().getChildren():
    let item = child.getComponent(GridItemComponent)
    if item != nil:
      let position = item.getGridPosition()
      item.setCollectionIndex(self.gridDimensions.x * position.y + position.x)

proc createGridItemAt(self: GridComponent, index: int32) {.impl: "gridcomponent_createGridItemAt".} =
  let factory = self.controlFactory.lock()
  let source = self.gridItemTemplate
  if source == nil or factory == nil:
    return
  let created = factory.createControlTree(source, self.getOwner(), ChildInsertPosition(1))
  self.getOwner().getScreenAction().updateControlCollection(created)

  created.getComponent(GridItemComponent).setCollectionIndex(index)

proc getItemBoundingBox(self: GridComponent): GlmVec2 {.impl: "gridcomponent_getItemBoundingBox".} =
  var found = false
  var minX, minY, maxX, maxY: float32
  for child in self.getOwnerConst().getChildrenConst():
    if child.getComponent(GridItemComponent) != nil:
      let position = child.getPosition()
      let size = child.getSize()
      let right = size.x + position.x
      let bottom = size.y + position.y
      if found:

        if not (position.y >= minY) or not (position.x >= minX):
          minY = position.y
          minX = position.x
        if maxY < bottom or maxX < right:
          maxX = right
          maxY = bottom
      else:
        found = true
        maxX = right
        minX = position.x
        maxY = bottom
        minY = position.y
  GlmVec2(x: maxX - minX, y: maxY - minY)

proc isDynamic(self: GridComponent): bool {.impl: "gridcomponent_isDynamic".} = self.gridItemTemplate != nil

proc getNeedsRescaling(self: GridComponent): bool {.impl: "gridcomponent_getNeedsRescaling".} = int32(self.gridRescalingType) != 2

proc getGridRescalingType(self: GridComponent): UiOrientationType {.impl: "gridcomponent_getGridRescalingType".} = self.gridRescalingType

proc setGridRescalingType(self: GridComponent, orientation: UiOrientationType) {.impl: "gridcomponent_setGridRescalingType".} = self.gridRescalingType = orientation

proc getGridFillDirection(self: GridComponent): UiOrientationType {.impl: "gridcomponent_getGridFillDirection".} = self.gridFillDirection

proc setGridFillDirection(self: GridComponent, orientation: UiOrientationType) {.impl: "gridcomponent_setGridFillDirection".} = self.gridFillDirection = orientation

proc getMaximumGridItems(self: GridComponent): int32 {.impl: "gridcomponent_getMaximumGridItems".} = self.maximumGridItems

proc setMaximumGridItems(self: GridComponent, count: int32) {.impl: "gridcomponent_setMaximumGridItems".} = self.maximumGridItems = count

proc destruct(self: GridComponent) {.impl: "gridcomponent_destruct".} = discard
