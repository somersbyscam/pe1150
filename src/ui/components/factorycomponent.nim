import api
import ui/core/uicoretypes
import game/components/componentstypes

proc construct(self: FactoryComponent, owner: UIControl, controlFactory: UIControlFactory) {.impl: "factorycomponent_construct".} =
  construct(UIComponent(self), owner)
  self.controlFactory = weak(controlFactory)
  self.factoryName = ""
  self.factoryIsChild = true
  self.maxSize = 0
  self.insertPosition = ChildInsertPosition(1)

proc clone(self: FactoryComponent, owner: UIControl): UIComponent {.impl: "factorycomponent_clone".} =
  let copy = newFactoryComponent(owner, self.controlFactory.lock())
  if self.controlTemplate != nil:
    copy.controlTemplate = self.controlTemplate.clone(owner)
    copy.controlTemplate.setIsTemplate(true)
  copy.controlIdToTemplateName = self.controlIdToTemplateName
  copy.createdControls = self.createdControls
  copy

proc setControlTemplate(self: FactoryComponent, control: UIControl) {.impl: "factorycomponent_setControlTemplate".} =
  self.controlTemplate = control
  self.controlTemplate.setIsTemplate(true)

proc getControlTemplate(self: FactoryComponent): UIControl {.impl: "factorycomponent_getControlTemplate".} = self.controlTemplate

proc addControlIdToTemplateName(self: FactoryComponent, controlId: string, templateName: string) {.impl: "factorycomponent_addControlIdToTemplateName".} = self.controlIdToTemplateName[controlId] = templateName

proc setFactoryName(self: FactoryComponent, name: string) {.impl: "factorycomponent_setFactoryName".} = self.factoryName = name

proc getFactoryName(self: FactoryComponent): string {.impl: "factorycomponent_getFactoryName".} = self.factoryName

proc setFactoryIsChild(self: FactoryComponent, isChild: bool) {.impl: "factorycomponent_setFactoryIsChild".} = self.factoryIsChild = isChild

proc getFactoryIsChild(self: FactoryComponent): bool {.impl: "factorycomponent_getFactoryIsChild".} = self.factoryIsChild

proc bagStringOf(bag: UIPropertyBag, name: string): string =
  if not isNull(bag.bag.json) and isObject(bag.bag.json):
    let member = jsonGet(bag.bag.json, name)
    if isString(member[]):
      result = asString(member[], "")

proc bagBoolOf(bag: UIPropertyBag, name: string): bool =
  if not isNull(bag.bag.json) and isObject(bag.bag.json):
    let member = jsonGet(bag.bag.json, name)
    if isBool(member[]):
      result = asBool(member[], false)

proc create(self: FactoryComponent, bag: UIPropertyBag, a1: bool): UIControl {.impl: "factorycomponent_create".} =
  let factory = self.controlFactory.lock()
  if factory == nil:
    return nil
  self.trim()
  let name = bagStringOf(bag, "name")
  if bagBoolOf(bag, "exclusive"):
    self.destroy(name)
  var templateName = ""
  if self.controlTemplate == nil:
    let controlId = bagStringOf(bag, "control_id")
    if controlId.len != 0 and controlId in self.controlIdToTemplateName:
      templateName = self.controlIdToTemplateName.getOrDefault(controlId)
  var parent = self.getOwner()
  if self.factoryIsChild:
    parent = self.getOwner().getParent()
    if parent == nil:
      return nil
  var control: UIControl = nil
  if self.controlTemplate == nil:
    if templateName.len != 0:
      var variables = jsonNull()
      let source = bag.bag.toJsonValue()
      for (memberName, value) in jsonMembers(source):
        if memberName.len != 0 and memberName[0] == '$':
          variables[memberName] = value
      control = factory.createControlTree(templateName, parent.getScreenAction(), parent, self.insertPosition, addr variables)
  else:
    control = factory.createControlTree(self.controlTemplate, parent, self.insertPosition)
  if control != nil:
    if name.len != 0:
      control.setName(name)
    control.applyToChildren(proc (child: UIControl) {.closure, raises: [].} =
      child.setPropertyBag(bag)
      let animation = child.getComponent(AnimationComponent)
      if animation != nil:
        animation.updateProperties())
    control.onAdded()
    control.getScreenAction().updateControlCollection(control)
    parent.notifyChildAdded()
    self.createdControls.add weak(control)
  self.removeExcessControls()
  control

proc trim(self: FactoryComponent) {.impl: "factorycomponent_trim".} =
  var kept: seq[WeakRef[UIControl]]
  for item in self.createdControls:
    if item.lock() != nil:
      kept.add item
  self.createdControls = kept

proc destroy(self: FactoryComponent, name: string) {.impl: "factorycomponent_destroy".} =
  var i = 0
  while i < self.createdControls.len:
    let control = self.createdControls[i].lock()
    if control == nil:
      self.createdControls.delete(i)
    elif control.getName() == name:
      self.createdControls.delete(i)
      let parent = control.getParent()
      if parent != nil:
        control.getScreenAction().removeFromControlCollection(control)
        discard parent.removeChild(control)
    else:
      inc i

proc removeExcessControls(self: FactoryComponent) {.impl: "factorycomponent_removeExcessControls".} =
  if 0 < self.maxSize:
    var panel = self.getOwner()
    if self.factoryIsChild:
      panel = self.getOwner().getParent()
    while self.maxSize < int32(panel.getChildren().len):
      if int32(self.insertPosition) == 1:
        panel.popFrontChild()
      else:
        panel.popBackChild()

proc destroyAll(self: FactoryComponent) {.impl: "factorycomponent_destroyAll".} =
  for item in self.createdControls:
    let control = item.lock()
    if control != nil:
      control.getScreenAction().removeFromControlCollection(control)
      let parent = control.getParent()
      if parent != nil:
        discard parent.removeChild(control)
  self.createdControls.setLen(0)

proc setMaxSize(self: FactoryComponent, maxSize: int32) {.impl: "factorycomponent_setMaxSize".} = self.maxSize = maxSize

proc getMaxSize(self: FactoryComponent): int32 {.impl: "factorycomponent_getMaxSize".} = self.maxSize

proc setInsertPosition(self: FactoryComponent, position: ChildInsertPosition) {.impl: "factorycomponent_setInsertPosition".} = self.insertPosition = position

proc destruct(self: FactoryComponent) {.impl: "factorycomponent_destruct".} = discard
