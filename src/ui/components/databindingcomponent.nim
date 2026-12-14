import api
import ui/core/uicoretypes
import ui/components/controlhelpers
import game/components/componentstypes

proc nameHash(s: string): uint32 =
  result = 0x811c9dc5'u32
  for c in s:
    if c == '\0':
      break
    result = (cast[uint32](int32(int8(c))) xor result) * 0x1000193'u32

proc copyTokens(tokens: seq[ExprToken]): seq[ExprToken] =
  for t in tokens:
    result.add ExprToken(value: t.value, expression: copyTokens(t.expression), unk1c: t.unk1c,
      operatorType: t.operatorType, literalType: t.literalType, tokenType: t.tokenType)

proc copyExpression(e: UiExpression): UiExpression =
  UiExpression(tokens: copyTokens(e.tokens), isStaticFlag: e.isStaticFlag)

proc defaultBinding(kind: BindingType): DataBindingComponentDataBinding =
  result.bindingType = kind
  result.expression.isStaticFlag = true
  result.viewExpression.isStaticFlag = true
  result.collectionIndex = -1

proc copyBinding(b: DataBindingComponentDataBinding): DataBindingComponentDataBinding =
  result = b
  result.expression = copyExpression(b.expression)
  result.viewExpression = copyExpression(b.viewExpression)

proc construct(self: DataBindingComponent, owner: UIControl) {.impl: "databindingcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.bindings = @[]
  self.highPriorityBindings = @[]
  self.alwaysBindings = @[]

proc clone(self: DataBindingComponent, owner: UIControl): UIComponent {.impl: "databindingcomponent_clone".} =
  let copy = newDataBindingComponent(owner)
  for b in self.bindings:
    if b.bindingType != BindingType.View:
      copy.bindings.add copyBinding(b)
  for b in self.highPriorityBindings:
    if b.bindingType != BindingType.View:
      copy.highPriorityBindings.add copyBinding(b)
  for b in self.alwaysBindings:
    if b.bindingType != BindingType.View:
      copy.alwaysBindings.add copyBinding(b)
  copy

proc addCollectionBinding(self: DataBindingComponent, collectionName: string, expression: UiExpression, targetName: string, condition: BindingCondition) {.impl: "databindingcomponent_addCollectionBinding".} =
  var expr = expression
  let properties = expr.getProperties()
  expr.updatePropertiesWithOverride(targetName)
  for property in properties:
    var binding = defaultBinding(BindingType.Collection)
    binding.collectionName = collectionName
    binding.collectionNameHash = nameHash(collectionName)
    binding.sourceName = property
    if expr.isStatic():
      binding.expression = UiExpression(isStaticFlag: true)
    else:
      binding.expression = copyExpression(expr)
    binding.sourceNameHash = nameHash(property)
    binding.targetName = targetName
    binding.condition = condition
    if (int32(condition) and not 1'i32) == 2:
      self.alwaysBindings.add binding
    elif self.isCollectionSizeBinding(binding):
      self.highPriorityBindings.add binding
    else:
      self.bindings.add binding

proc addBinding(self: DataBindingComponent, binding: DataBindingComponentDataBinding) {.impl: "databindingcomponent_addBinding".} =
  if (int32(binding.condition) and not 1'i32) == 2:
    self.alwaysBindings.add copyBinding(binding)
  elif self.isCollectionSizeBinding(binding):
    self.highPriorityBindings.add copyBinding(binding)
  else:
    self.bindings.add copyBinding(binding)

proc destruct(self: var DataBindingComponentDataBinding) {.impl: "databindingcomponent_destruct".} = discard

proc addCollectionDetailsBinding(self: DataBindingComponent, collectionName: string, a1: string, condition: BindingCondition) {.impl: "databindingcomponent_addCollectionDetailsBinding".} =
  var binding = defaultBinding(BindingType.CollectionDetails)
  binding.collectionName = collectionName
  binding.collectionNameHash = nameHash(collectionName)
  binding.detailsName = a1
  binding.condition = condition
  self.bindings.add binding

proc addGlobalBinding(self: DataBindingComponent, expression: UiExpression, targetName: string, condition: BindingCondition) {.impl: "databindingcomponent_addGlobalBinding".} =
  var expr = expression
  let properties = expr.getProperties()
  expr.updatePropertiesWithOverride(targetName)
  for property in properties:
    var binding = defaultBinding(BindingType.Global)
    binding.sourceName = property
    if expr.isStatic():
      binding.expression = UiExpression(isStaticFlag: true)
    else:
      binding.expression = copyExpression(expr)
    binding.sourceNameHash = nameHash(property)
    binding.targetName = targetName
    binding.condition = condition
    if (int32(condition) and not 1'i32) == 2:
      self.alwaysBindings.add binding
    elif self.isCollectionSizeBinding(binding):
      self.highPriorityBindings.add binding
    else:
      self.bindings.add binding

proc addViewBinding(self: DataBindingComponent, control: var UIControl, expression: UiExpression, targetName: string) {.impl: "databindingcomponent_addViewBinding".} =
  var binding = defaultBinding(BindingType.View)
  binding.viewControl = weak(control)
  binding.viewExpression = copyExpression(expression)
  binding.viewTargetName = targetName
  self.bindings.add binding

proc hasAlwaysBinds(self: DataBindingComponent): bool {.impl: "databindingcomponent_hasAlwaysBinds".} = self.alwaysBindings.len != 0

proc bindAlwaysBinds(self: DataBindingComponent, controller: ScreenController, a1: bool) {.impl: "databindingcomponent_bindAlwaysBinds".} = self.`bind`(controller, a1, self.alwaysBindings)

proc `bind`(self: DataBindingComponent, controller: ScreenController, a1: bool, bindings: var seq[DataBindingComponentDataBinding]) {.impl: "databindingcomponent_bind".} =
  for binding in bindings.mitems:
    let name = if binding.targetName.len == 0: binding.sourceName else: binding.targetName
    let condition = int32(binding.condition)
    var skip = false
    if condition == 3 or condition == 4:
      skip = not a1
    elif condition == 5:
      if a1 == binding.lastVisible:
        skip = true
      else:
        binding.lastVisible = a1
    elif condition == 1:
      if binding.bound:
        skip = true
      else:
        binding.bound = true
    if skip:
      continue
    if binding.bindingType == BindingType.Collection:
      discard controller.`bind`(binding.collectionName, binding.collectionNameHash, binding.collectionIndex,
        binding.sourceName, binding.sourceNameHash, name, self.getOwner().getPropertyBag())
    elif binding.bindingType == BindingType.Global:
      discard controller.`bind`(binding.sourceName, binding.sourceNameHash, name, self.getOwner().getPropertyBag())
    self.updateCustomComponentsPostBinding(name, self.getOwner(), copyExpression(binding.expression))

proc bindHighPriorityBinds(self: DataBindingComponent, controller: ScreenController, a1: bool) {.impl: "databindingcomponent_bindHighPriorityBinds".} = self.`bind`(controller, a1, self.highPriorityBindings)

proc bindLowPriorityBinds(self: DataBindingComponent, controller: ScreenController, a1: bool) {.impl: "databindingcomponent_bindLowPriorityBinds".} = self.`bind`(controller, a1, self.bindings)

proc registerViewBindings(self: DataBindingComponent) {.impl: "databindingcomponent_registerViewBindings".} =
  let self {.cursor.} = self
  for binding in self.bindings:
    if binding.bindingType != BindingType.View:
      continue
    let source = binding.viewControl.lock()
    if source == nil:
      continue
    source.getPropertyBag().registerForPropertyChangedNotification(copyExpression(binding.viewExpression),
      binding.viewTargetName, weak(self.getOwner()),
      proc (target: WeakRef[UIControl], name: string, value: JsonValue, context: UIPropertyBagContextObject) {.closure, raises: [].} =
        let control = target.lock()
        if control != nil:
          control.getPropertyBag().set(name, value, context)
          self.updateCustomComponentsPostBinding(name, control, UiExpression(isStaticFlag: true)))

proc resetBindings(self: DataBindingComponent) {.impl: "databindingcomponent_resetBindings".} =
  for binding in self.bindings.mitems:
    if binding.condition == BindingCondition.Once:
      binding.bound = false

proc getBindings(self: DataBindingComponent): var seq[DataBindingComponentDataBinding] {.impl: "databindingcomponent_getBindings".} = self.bindings

proc boundBool(value: JsonValue, default: bool): bool =
  if not isNull(value) and isBool(value): asBool(value, false) else: default

proc boundInt(value: JsonValue, default: int32): int32 =
  if not isNull(value) and (isInt(value) or isUInt(value)): asInt(value, 0) else: default

proc boundFloat(value: JsonValue): float32 =
  if not isNull(value) and isNumeric(value): asFloat(value, 0.0'f32) else: 0.0'f32

proc boundString(value: JsonValue): string =
  if not isNull(value) and isString(value): asString(value, "") else: ""

proc boundColor(value: JsonValue): Color =
  if not isNull(value) and isArray(value) and value.size() == 4:
    Color(r: asFloat(value[0], 0.0'f32), g: asFloat(value[1], 0.0'f32), b: asFloat(value[2], 0.0'f32), a: asFloat(value[3], 0.0'f32))
  else:
    Color.WHITE

func sameColor(a, b: Color): bool =
  not (a.r < b.r or a.r > b.r) and not (a.g < b.g or a.g > b.g) and not (a.b < b.b or a.b > b.b) and not (a.a < b.a or a.a > b.a)

proc updateCustomComponentsPostBinding(self: DataBindingComponent, name: string, control: UIControl, expression: UiExpression) {.impl: "databindingcomponent_updateCustomComponentsPostBinding".} =
  let screenAction = control.getScreenAction()
  let bag = control.getPropertyBag()
  var value = jsonNull()
  if not isNull(bag.bag.json) and isObject(bag.bag.json):

    value = jsonGet(bag.bag.json, name)[]
  if not expression.empty():
    value = expression.evaluate(control.getPropertyBag())
  let hash = nameHash(name)
  let grid = control.getComponent(GridComponent)
  let collection = control.getComponent(CollectionComponent)
  if grid != nil:
    if name == grid.getGridDimensionBinding():
      let old = grid.getGridDimensions()
      var dimensions = GlmIVec2(x: 0, y: 0)
      if control.isVisibleInTree():
        if not isNull(value) and isArray(value):
          dimensions = GlmIVec2(x: asInt(value.cget(0), 0), y: asInt(value.cget(1), 0))
        else:
          dimensions = old
      if old.x != dimensions.x or old.y != dimensions.y:
        grid.setGridDimensions(dimensions)
        grid.refreshGridItems()
        screenAction.addDirtyFlag(UiDirtyFlag(4))
      return
    if hash == 0xc1e6da12'u32:
      let old = grid.getMaximumGridItems()
      var count = 0'i32
      if control.isVisibleInTree():
        count = boundInt(value, 0)
      if old != count:
        grid.setMaximumGridItems(count)
        grid.refreshGridItems()
        screenAction.addDirtyFlag(UiDirtyFlag(4))
      return
  if collection != nil and name == "#collection_length":
    let oldLength = collection.getLength()
    var names: seq[string]
    var length = 0'i32
    if control.isVisibleInTree():
      var counted = false
      if not isNull(value) and (isInt(value) or isUInt(value)):
        length = asInt(value, 0)
        counted = length != -1
      if not counted:
        if not isNull(value) and isArray(value):
          for i in 0 ..< value.size():
            names.add asString(value.cget(int(i)), "")
        else:
          names = @[""]
        if names.len == 1 and names[0].len == 0:
          length = oldLength
        else:
          length = int32(names.len)
    var sameNames = collection.getControlBindings() == names
    if not sameNames or oldLength != length:
      collection.setLength(length)
      if not sameNames:
        collection.setControlBindings(names)
      collection.refreshPanelItems()
      screenAction.addDirtyFlag(UiDirtyFlag(4))
    return
  case hash
  of 0x43227fe5'u32:
    let sprite = control.getComponent(SpriteComponent)
    if sprite != nil:
      let path = boundString(value)
      if path != sprite.getResourceLocation().path:
        sprite.setResourceLocation(ResourceLocation(path: path, fileSystem: sprite.getResourceLocation().fileSystem, unk8: ""))
  of 0x46c12dca'u32:
    var alpha = 1.0'f32
    let json = addr control.getPropertyBag().bag.json
    if not isNull(json[]) and isObject(json[]):
      let member = jsonGet(json[], name)
      if isNumeric(member[]):
        alpha = asFloat(member[], 0.0'f32)
    let current = control.getAlpha()
    if alpha < current or alpha > current:
      control.setAlpha(alpha)
  of 0x4c2f578c'u32:
    let sprite = control.getComponent(SpriteComponent)
    if sprite != nil:
      let fileSystem = ResourceUtil.pathFromString(boundString(value))
      if int32(fileSystem) != int32(sprite.getResourceLocation().fileSystem):
        sprite.setResourceLocation(ResourceLocation(path: sprite.getResourceLocation().path, fileSystem: fileSystem, unk8: ""))
  of 0x52ab770d'u32:
    let focus = control.getComponent(FocusComponent)
    if focus != nil:
      let precedence = boundInt(value, 0)
      if precedence != focus.getDefaultFocusPrecedence():
        focus.setDefaultFocusPrecedence(precedence)
  of 0x519966e5'u32:
    let sprite = control.getComponent(SpriteComponent)
    if sprite != nil:
      let color = boundColor(value)
      if not sameColor(sprite.getColor(), color):
        sprite.setColor(color)
    let text = control.getComponent(TextComponent)
    if text != nil:
      let color = boundColor(value)
      if not sameColor(text.getColor(), color):
        text.setColor(color)
  of 0x7e2cd241'u32:
    let slider = control.getComponent(SliderComponent)
    if slider != nil:
      slider.setSliderValue(boundFloat(value))
  of 0x5a338454'u32:
    let visible = boundBool(value, true)
    if control.getVisible() != visible:
      control.setVisible(visible, true, true)
  of 0x80e16853'u32:
    let slider = control.getComponent(SliderComponent)
    if slider != nil:
      slider.setNumberSteps(boundInt(value, 1))
  of 0x80ef1fd5'u32:
    let scrollView = control.getComponent(ScrollViewComponent)
    if scrollView != nil:
      var enabled = false
      let json = addr control.getPropertyBag().bag.json
      if not isNull(json[]) and isObject(json[]):
        let member = jsonGet(json[], name)
        if isBool(member[]):
          enabled = asBool(member[], false)
      scrollView.setGestureControlMode(enabled)
  of 0xa79a3c9f'u32:
    let enabled = boundBool(value, true)
    if control.getEnabled() != enabled:
      control.setEnabled(enabled, true)
  of 0x21592b48'u32:
    let sprite = control.getComponent(SpriteComponent)
    if sprite != nil:
      let raw = boundFloat(value)
      let current = sprite.getClipRatio()
      let ratio = if 1.0'f32 < raw: 1.0'f32 else: maxss(0.0'f32, raw)
      if ratio < current or ratio > current:
        sprite.setClipRatio(ratio)
  of 0x1c8f8e00'u32:
    let toggle = control.getComponent(ToggleComponent)
    if toggle != nil:
      let checked = boundBool(value, false)
      if toggle.isChecked() != checked:
        toggle.setChecked(checked)
  of 0xc3987d4b'u32:
    let input = control.getComponent(InputComponent)
    if input != nil:
      let modal = boundBool(value, false)
      if input.getModal() != modal:
        input.setModal(modal)
  of 0xb49b00aa'u32:
    let sprite = control.getComponent(SpriteComponent)
    if sprite != nil:
      let folder = boundString(value)
      if folder != sprite.getZipFolder():
        sprite.setZipFolder(folder)
  else:
    if name == "#grayscale":
      let sprite = control.getComponent(SpriteComponent)
      if sprite != nil:
        sprite.setGrayscaleEnabled(boundBool(value, false))
    elif hash == 0x69fbe9b6'u32:
      let anchored = control.getComponent(AnchoredOffsetComponent)
      if anchored != nil:
        anchored.updateLayoutFromPropertyValue()

proc updateBindingIndices(owner: UIControl, bindings: var seq[DataBindingComponentDataBinding]) =
  for binding in bindings.mitems:
    if binding.bindingType == BindingType.Collection:
      binding.collectionIndex = owner.findCollectionIndex(binding.collectionName)
    elif binding.bindingType == BindingType.CollectionDetails:
      var prefix = ""
      if binding.detailsName.len != 0:
        prefix = binding.detailsName & "_"
      if binding.collectionName.len != 0:
        binding.collectionIndex = owner.findCollectionIndex(binding.collectionName)
        setBagString(owner.getPropertyBag(), "#" & prefix & "collection_name", binding.collectionName)
        setBagInt(owner.getPropertyBag(), "#" & prefix & "collection_index", binding.collectionIndex)
      else:
        var indices = jsonNull()
        let sink = addr indices
        let captured = prefix
        owner.findAllCollectionIndices(proc (name: string, index: int32) {.closure, raises: [].} =
          sink[][captured & name] = toJson(index))
        owner.getPropertyBag().set("#" & prefix & "collections", indices, UIPropertyBagContextObject(0))

proc updateCollectionBindingIndicies(self: DataBindingComponent) {.impl: "databindingcomponent_updateCollectionBindingIndicies".} =
  let owner = self.getOwner()
  updateBindingIndices(owner, self.bindings)
  updateBindingIndices(owner, self.highPriorityBindings)
  updateBindingIndices(owner, self.alwaysBindings)

proc isCollectionSizeBinding(self: DataBindingComponent, binding: DataBindingComponentDataBinding): bool {.impl: "databindingcomponent_isCollectionSizeBinding".} =
  let name = if binding.targetName.len == 0: binding.sourceName else: binding.targetName
  let hash = nameHash(name)
  let owner = self.getOwnerConst()
  let grid = owner.getComponent(GridComponent)
  if grid != nil:
    if hash == 0xc1e6da12'u32 or name == grid.getGridDimensionBinding():
      return true
  let collection = owner.getComponent(CollectionComponent)
  collection != nil and hash == 0xd2db8f87'u32

proc destruct(self: DataBindingComponent) {.impl: "databindingcomponent_destructV2".} = discard

proc construct(self: var DataBindingComponentDataBinding, other: DataBindingComponentDataBinding) {.impl: "databindingcomponent_constructV2".} = self = copyBinding(other)
