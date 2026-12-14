import api
import game/components/componentstypes
import ui/core/uicoretypes

proc defTypeFromString(s: string): int32 =
  const names = ["button", "custom", "dropdown", "edit_box", "factory", "grid", "image",
    "input_panel", "label", "panel", "screen", "scrollbar_box", "scroll_track", "scroll_view",
    "slider", "slider_box", "stack_panel", "toggle"]
  for i, n in names:
    if s == n:
      return int32(i)
  0x12

proc rawValue(self: UIResolvedDef, name: string): ptr JsonValue =
  result = jsonNullPtr()
  if not self.ignored:
    var v = jsonGet(self.baseDef[], name)
    if isNull(v[]):
      v = jsonGet(self.def[], name)
      if isNull(v[]):
        v = jsonNullPtr()
    result = v

proc floatAt(v: JsonValue, i: int, d: float32): float32 =
  if i < int(size(v)): asFloat(jsonAt(v, i)[], 0.0'f32) else: d

proc stringIf(v: JsonValue, s: var string): bool =
  result = isString(v)
  if result:
    s = asString(v, "")

proc lookupRefVar(name: string, variableStack: ptr seq[ptr JsonValue]): string =
  if variableStack != nil and name.len != 0 and variableStack[].len != 0:
    for i in countdown(variableStack[].len - 1, 0):
      let v = jsonGet(variableStack[][i][], name)
      if isString(v[]):
        return asString(v[], "")
    for i in countdown(variableStack[].len - 1, 0):
      let v = jsonGet(variableStack[][i][], name & "|default")
      if not isNull(v[]):
        return asString(v[], "")
  name

proc applyVariables(self: var UIResolvedDef, vars: ptr JsonValue) =
  let requires = self.evaluate(jsonGet(vars[], "requires"), true)[]
  if (isNumeric(requires) or isString(requires) or empty(requires)) and
     (not isNumeric(requires) or zfEq(asDouble(requires, 0.0), 0.0)):
    if not isString(requires):
      return
    if asString(requires, "").len == 0:
      return
  for member in getMemberNames(vars[]):
    jsonMut(self.variables[], member)[] = jsonGet(vars[], member)[]

proc construct(self: var UIResolvedDef, variableStack: ptr seq[ptr JsonValue], nameRegistry: ptr NameRegistry, namespace: string, name: string, def: ptr JsonValue, baseDef: ptr JsonValue) {.impl: "uiresolveddef_construct".} =
  self.ignored = false
  self.namespace = namespace
  self.name = name
  self.def = def
  self.baseDef = baseDef
  self.nameRegistry = nameRegistry
  new(self.variables)
  self.variableStack = variableStack
  self.unk2c.clear()
  let ignored = self.getValue("ignored", true)
  if isIntegral(ignored[]):
    self.ignored = asBool(ignored[], false)
  if not self.ignored:
    self.pushVariables()

proc getValue(self: UIResolvedDef, name: string, a1: bool): ptr JsonValue {.impl: "uiresolveddef_getValue".} =
  result = self.rawValue(name)
  if not isNull(result[]):
    result = self.evaluate(result, a1)

proc pushVariables(self: var UIResolvedDef) {.impl: "uiresolveddef_pushVariables".} =
  let selfPtr = addr self
  self.foreachMemberNames(proc (member: cstring) {.closure, raises: [].} =
    let m = $member
    if m.len != 0 and m[0] == '$':
      let value = selfPtr[].getValue(m, false)
      jsonMut(selfPtr.variables[], m)[] = value[])
  let vars = self.getValue("variables", false)
  if not isNull(vars[]):
    if isArray(vars[]):
      for item in vars[].items:
        if isObject(item):
          self.applyVariables(unsafeAddr item)
    elif isObject(vars[]):
      self.applyVariables(vars)
  if self.variableStack != nil and not isNull(self.variables[]):
    self.variableStack[].add addr self.variables[]

proc construct(self: var UIResolvedDef, variableStack: ptr seq[ptr JsonValue], def: ptr JsonValue) {.impl: "uiresolveddef_constructV2".} = construct(self, variableStack, nil, "", "", def, def)

proc destruct(self: var UIResolvedDef) {.impl: "uiresolveddef_destruct".} =
  if not self.ignored:
    if self.variableStack != nil and self.variables != nil and not isNull(self.variables[]):
      self.variableStack[].setLen(self.variableStack[].len - 1)

proc popVariables(self: var UIResolvedDef) {.impl: "uiresolveddef_popVariables".} =
  if self.variableStack != nil and not isNull(self.variables[]):
    self.variableStack[].setLen(self.variableStack[].len - 1)

proc parseName(T: typedesc[UIResolvedDef], fullName: string, a1: var string, a2: var string, a3: var string, variableStack: ptr seq[ptr JsonValue]) {.impl: "uiresolveddef_parseName".} =
  a3 = ""
  a2 = ""
  a1 = ""
  var text = UIResolvedDef.replaceVarsInRefString(fullName, variableStack)
  let at = text.find('@')
  if at == -1:
    a1 = text
  else:
    a1 = text[0 ..< at]
    text = text[min(at + 1, text.len) .. ^1]
    a3 = text
  if a3.len != 0:
    let dot = a3.find('.')
    if dot != -1:
      a2 = a3[0 ..< dot]
      a3 = a3[min(dot + 1, a3.len) .. ^1]
  else:
    let dot = a1.find('.')
    if dot != -1:
      a2 = a1[0 ..< dot]
      a1 = a1[min(dot + 1, a1.len) .. ^1]

proc replaceVarsInRefString(T: typedesc[UIResolvedDef], text: string, variableStack: ptr seq[ptr JsonValue]): string {.impl: "uiresolveddef_replaceVarsInRefString".} =
  if variableStack == nil or text.find('$') == -1:
    return text
  var i = 0
  var start = -1
  while i < text.len:
    let c = text[i]
    if start == -1:
      if c == '$':
        start = i
      else:
        result.add c
    elif c == '@' or c == '$':
      result.add lookupRefVar(text[start ..< i], variableStack)
      dec i
      start = -1
    inc i
  if start != -1:
    result.add lookupRefVar(text[start .. ^1], variableStack)

proc create(T: typedesc[UIResolvedDef], repository: UIDefRepository, variableStack: ptr seq[ptr JsonValue], nameRegistry: var NameRegistry, namespace: string, name: string): UIResolvedDef {.impl: "uiresolveddef_create".} =
  var defName, ns, baseName: string
  UIResolvedDef.parseName(name, defName, ns, baseName, variableStack)
  if ns.len == 0:
    ns = namespace
  let lookup = if baseName.len != 0: baseName else: defName
  let def = repository.findDef(ns, lookup)
  construct(result, variableStack, addr nameRegistry, ns, lookup, def, def)

proc create(T: typedesc[UIResolvedDef], repository: UIDefRepository, variableStack: ptr seq[ptr JsonValue], nameRegistry: var NameRegistry, namespace: string, def: ptr JsonValue): UIResolvedDef {.impl: "uiresolveddef_createV2".} =
  if not isObject(def[]) or int(size(def[])) != 1:
    construct(result, nil, jsonNullPtr())
    return
  let members = getMemberNames(def[])
  let key = if members.len != 0: members[0] else: ""
  var defName, ns, baseName: string
  UIResolvedDef.parseName(key, defName, ns, baseName, variableStack)
  if ns.len == 0:
    ns = namespace
  let own = jsonGet(def[], key)
  var base = own
  if baseName.len != 0:
    base = repository.findDef(ns, baseName)
    if isNull(base[]):
      base = own
  construct(result, variableStack, addr nameRegistry, ns, defName, base, own)

proc construct(self: var UIResolvedDef, other: UIResolvedDef) {.impl: "uiresolveddef_constructV3".} =
  self.ignored = other.ignored
  self.namespace = other.namespace
  self.name = other.name
  self.def = other.def
  self.baseDef = other.baseDef
  self.nameRegistry = other.nameRegistry
  new(self.variables)
  if other.variables != nil:
    self.variables[] = other.variables[]
  self.variableStack = other.variableStack
  self.unk2c = other.unk2c

proc isIgnored(self: UIResolvedDef): bool {.impl: "uiresolveddef_isIgnored".} = self.ignored

proc isNamed(self: UIResolvedDef): bool {.impl: "uiresolveddef_isNamed".} = self.name.len != 0

proc isValid(self: UIResolvedDef): bool {.impl: "uiresolveddef_isValid".} =
  if isNull(self.baseDef[]): not isNull(self.def[]) else: true

proc getName(self: UIResolvedDef): string {.impl: "uiresolveddef_getName".} = self.name

proc getNamespace(self: UIResolvedDef): string {.impl: "uiresolveddef_getNamespace".} = self.namespace

proc hasValue(self: UIResolvedDef, name: string): bool {.impl: "uiresolveddef_hasValue".} =
  not (self.getValue(name, false)[] == jsonNullPtr()[])

proc getDefType(self: UIResolvedDef): int32 {.impl: "uiresolveddef_getDefType".} =
  let v = self.getValue("type", false)
  result = 0x12
  if isString(v[]):
    result = defTypeFromString(asString(v[], ""))

proc foreachMemberNames(self: UIResolvedDef, callback: proc (a0: cstring) {.closure, raises: [].}) {.impl: "uiresolveddef_foreachMemberNames".} =
  var names = getMemberNames(self.def[])
  for n in getMemberNames(self.baseDef[]):
    names.add n
  for n in names:
    callback(cstring(n))

proc getBaseValue(self: UIResolvedDef, name: string): ptr JsonValue {.impl: "uiresolveddef_getBaseValue".} =
  self.rawValue(name)

proc evaluate(self: UIResolvedDef, value: ptr JsonValue, a1: bool): ptr JsonValue {.impl: "uiresolveddef_evaluate".} =
  var v = value
  let stack = self.variableStack
  if isString(v[]) and stack != nil:
    let s = asString(v[], "")
    if s.len != 0 and s[0] == '$':
      v = UIEval.evalVariable(s, stack[], self.variables[])
  while true:
    if not isString(v[]) or stack == nil:
      break
    let s = asString(v[], "")
    var again = false
    if s.len != 0 and s[0] == '(':
      let expr = UIEval.evalExpression(s, stack[], self.variables[])
      if expr.isStatic() or a1:
        let top = stack[][^1]
        jsonMut(top[], s)[] = expr.evaluate(nil)
        v = jsonMut(top[], s)
        again = true
    if v == nil or not again:
      break
  if v != nil: v else: value

proc getAsAnchorPoint(self: UIResolvedDef, name: string, default: UiAnchorPoint): UiAnchorPoint {.impl: "uiresolveddef_getAsAnchorPoint".} =
  var s: string
  if stringIf(self.getValue(name, false)[], s):
    case s
    of "top_left": return UiAnchorPoint.TopLeft
    of "top_middle": return UiAnchorPoint.TopMiddle
    of "top_right": return UiAnchorPoint.TopRight
    of "right_middle": return UiAnchorPoint.RightMiddle
    of "bottom_right": return UiAnchorPoint.BottomRight
    of "bottom_middle": return UiAnchorPoint.BottomMiddle
    of "bottom_left": return UiAnchorPoint.BottomLeft
    of "left_middle": return UiAnchorPoint.LeftMiddle
    of "center": return UiAnchorPoint.Center
    else: discard
  default

proc getAsAnimationType(self: UIResolvedDef, name: string, default: UiAnimationType): UiAnimationType {.impl: "uiresolveddef_getAsAnimationType".} =
  var s: string
  if stringIf(self.getValue(name, false)[], s):
    case s
    of "alpha": return UiAnimationType.Alpha
    of "clip": return UiAnimationType.Clip
    of "color": return UiAnimationType.Color
    of "flip_book": return UiAnimationType.FlipBook
    of "offset": return UiAnimationType.Offset
    of "size": return UiAnimationType.Size
    of "uv": return UiAnimationType.Uv
    of "wait": return UiAnimationType.Wait
    else: discard
  default

proc getAsClipDirection(self: UIResolvedDef, name: string, default: UiClipDirection): UiClipDirection {.impl: "uiresolveddef_getAsClipDirection".} =
  var s: string
  if stringIf(self.getValue(name, false)[], s):
    case s
    of "left": return UiClipDirection.Left
    of "right": return UiClipDirection.Right
    of "up": return UiClipDirection.Up
    of "down": return UiClipDirection.Down
    of "center": return UiClipDirection.Center
    else: discard
  default

proc getAsColor(self: UIResolvedDef, name: string, default: Color): Color {.impl: "uiresolveddef_getAsColor".} =
  let v = self.getValue(name, false)
  if isString(v[]):
    let s = asString(v[], "")
    case s
    of "white": return cast[Color](Color.WHITE)
    of "grey", "gray": return cast[Color](Color.GREY)
    of "black": return cast[Color](Color.BLACK)
    of "red": return cast[Color](Color.RED)
    of "green": return cast[Color](Color.GREEN)
    of "blue": return cast[Color](Color.BLUE)
    of "yellow": return cast[Color](Color.YELLOW)
    of "orange": return cast[Color](Color.ORANGE)
    of "purple": return cast[Color](Color.PURPLE)
    of "cyan": return cast[Color](Color.CYAN)
    of "nil": return cast[Color](Color.NIL)
    else: return cast[Color](Color.WHITE)
  elif isArray(v[]) and not isNull(v[]):
    return Color(r: floatAt(v[], 0, 1.0'f32), g: floatAt(v[], 1, 1.0'f32),
      b: floatAt(v[], 2, 1.0'f32), a: floatAt(v[], 3, 1.0'f32))
  default

proc getAsBool(self: UIResolvedDef, name: string, default: bool): bool {.impl: "uiresolveddef_getAsBool".} =
  let v = self.getValue(name, false)
  if isIntegral(v[]): asBool(v[], false) else: default

proc getAsTextAlignment(self: UIResolvedDef, name: string, default: UiTextAlignment): UiTextAlignment {.impl: "uiresolveddef_getAsTextAlignment".} =
  var s: string
  if stringIf(self.getValue(name, false)[], s):
    case s
    of "right": return UiTextAlignment.Right
    of "center": return UiTextAlignment.Center
    of "left": return UiTextAlignment.Left
    else: discard
  default

proc getAsButtonId(self: UIResolvedDef, name: string, default: int16): int16 {.impl: "uiresolveddef_getAsButtonId".} =
  let v = self.getValue(name, false)
  result = default
  if isString(v[]) and self.nameRegistry != nil:
    result = self.nameRegistry[].getNameId(asString(v[], ""))

proc getAsInt(self: UIResolvedDef, name: string, default: int32): int32 {.impl: "uiresolveddef_getAsInt".} =
  let v = self.getValue(name, false)
  if isInt(v[]): asInt(v[], 0) else: default

proc getAsFloat(self: UIResolvedDef, name: string, default: float32): float32 {.impl: "uiresolveddef_getAsFloat".} =
  let v = self.getValue(name, false)
  if isNumeric(v[]): asFloat(v[], 0.0'f32) else: default

proc getAsSize(self: UIResolvedDef, name: string, default: GlmVec2): GlmVec2 {.impl: "uiresolveddef_getAsSize".} =
  let v = self.getValue(name, false)
  if not isArray(v[]):
    return default
  GlmVec2(x: floatAt(v[], 0, default.x), y: floatAt(v[], 1, default.y))

proc getAsClipOffset(self: UIResolvedDef, name: string, default: Vec2): Vec2 {.impl: "uiresolveddef_getAsClipOffset".} =
  let v = self.getValue(name, false)
  if not isArray(v[]):
    return default
  result.x = floatAt(v[], 0, 0.0'f32)
  result.y = floatAt(v[], 1, 0.0'f32)

proc getAsLayoutSize(self: UIResolvedDef, name: string, default: UiLayoutOffset): UiLayoutOffset {.impl: "uiresolveddef_getAsLayoutSize".} =
  let v = self.getValue(name, false)
  if isArray(v[]): initUiLayoutOffset(v[]) else: initUiLayoutOffset(default)

proc getAsString(self: UIResolvedDef, name: string, default: string): string {.impl: "uiresolveddef_getAsString".} =
  let v = self.getValue(name, false)
  if isString(v[]): asString(v[], "") else: default

proc getAsStringVector(self: UIResolvedDef, name: string, default: seq[string]): seq[string] {.impl: "uiresolveddef_getAsStringVector".} =
  let v = self.getValue(name, false)
  if not isArray(v[]):
    return default
  let n = int(size(v[]))
  result = newSeq[string](n)
  for i in 0 ..< n:
    result[i] = asString(jsonAt(v[], i)[], "")

proc getAsUV(self: UIResolvedDef, name: string, default: GlmVec2): GlmVec2 {.impl: "uiresolveddef_getAsUV".} =
  let v = self.getValue(name, false)
  if not isArray(v[]):
    return default
  GlmVec2(x: floatAt(v[], 0, 0.0'f32), y: floatAt(v[], 1, 0.0'f32))

proc getAsUVSize(self: UIResolvedDef, name: string, default: GlmVec2): GlmVec2 {.impl: "uiresolveddef_getAsUVSize".} =
  let v = self.getValue(name, false)
  if not isArray(v[]):
    return default
  GlmVec2(x: floatAt(v[], 0, 0.0'f32), y: floatAt(v[], 1, 0.0'f32))

proc getAsSliceSize(self: UIResolvedDef, name: string, default: UiSliceSize): UiSliceSize {.impl: "uiresolveddef_getAsSliceSize".} =
  let v = self.getValue(name, false)
  if isArray(v[]):
    return initUiSliceSize(floatAt(v[], 0, 0.0'f32), floatAt(v[], 1, 0.0'f32),
      floatAt(v[], 2, 0.0'f32), floatAt(v[], 3, 0.0'f32))
  if isNumeric(v[]):
    let f = asFloat(v[], 0.0'f32)
    return initUiSliceSize(f, f, f, f)
  default

proc getAsGridSize(self: UIResolvedDef, name: string, default: GlmIVec2): GlmIVec2 {.impl: "uiresolveddef_getAsGridSize".} =
  let v = self.getValue(name, false)
  if not isArray(v[]):
    return default
  let n = int(size(v[]))
  result.x = if 0 < n: asInt(jsonAt(v[], 0)[], 0) else: default.x
  result.y = if 1 < n: asInt(jsonAt(v[], 1)[], 0) else: default.y

proc getAsDraggable(self: UIResolvedDef, name: string, default: UiDraggable): UiDraggable {.impl: "uiresolveddef_getAsDraggable".} =
  var s: string
  if stringIf(self.getValue(name, false)[], s):
    case s
    of "not_draggable": return UiDraggable.NotDraggable
    of "horizontal": return UiDraggable.Horizontal
    of "vertical": return UiDraggable.Vertical
    of "both": return UiDraggable.Both
    else: discard
  default

proc getAsFontSize(self: UIResolvedDef, name: string, default: UiFontSize): UiFontSize {.impl: "uiresolveddef_getAsFontSize".} =
  var s: string
  if stringIf(self.getValue(name, false)[], s):
    case s
    of "small": return UiFontSize.Small
    of "normal": return UiFontSize.Normal
    of "large": return UiFontSize.Large
    of "extra_large": return UiFontSize.ExtraLarge
    of "hud": return UiFontSize.Hud
    else: discard
  default

proc getAsOrientation(self: UIResolvedDef, name: string, default: UiOrientationType): UiOrientationType {.impl: "uiresolveddef_getAsOrientation".} =
  var s: string
  if stringIf(self.getValue(name, false)[], s):
    case s
    of "horizontal": return UiOrientationType.Horizontal
    of "vertical": return UiOrientationType.Vertical
    of "none": return UiOrientationType.None
    else: discard
  default

proc getAsBindingCondition(self: UIResolvedDef, name: string, default: BindingCondition): BindingCondition {.impl: "uiresolveddef_getAsBindingCondition".} =
  var s: string
  if stringIf(self.getValue(name, false)[], s):
    case s
    of "none": return BindingCondition.None
    of "always": return BindingCondition.Always
    of "always_when_visible": return BindingCondition.AlwaysWhenVisible
    of "once": return BindingCondition.Once
    of "visible": return BindingCondition.Visible
    of "visibility_changed": return BindingCondition.VisibilityChanged
    else: discard
  default

proc getAsBindingType(self: UIResolvedDef, name: string, default: BindingType): BindingType {.impl: "uiresolveddef_getAsBindingType".} =
  var s: string
  if stringIf(self.getValue(name, false)[], s):
    case s
    of "global": return BindingType.Global
    of "collection": return BindingType.Collection
    of "collection_details": return BindingType.CollectionDetails
    of "view": return BindingType.View
    of "none": return BindingType.None
    else: discard
  default

proc getAsToggleManagerBehavior(self: UIResolvedDef, name: string, default: ToggleManagerBehavior): ToggleManagerBehavior {.impl: "uiresolveddef_getAsToggleManagerBehavior".} =
  var s: string
  if stringIf(self.getValue(name, false)[], s):
    case s
    of "clear": return ToggleManagerBehavior.Clear
    of "select": return ToggleManagerBehavior.Select
    of "gather": return ToggleManagerBehavior.Gather
    of "default": return ToggleManagerBehavior.Default
    else: discard
  default

proc getAsSliderManagerBehavior(self: UIResolvedDef, name: string, default: SliderManagerBehavior): SliderManagerBehavior {.impl: "uiresolveddef_getAsSliderManagerBehavior".} =
  var s: string
  if stringIf(self.getValue(name, false)[], s):
    if s == "gather":
      return SliderManagerBehavior(0)
  default

proc getAsPropertyBag(self: UIResolvedDef, name: string, default: UIPropertyBag): UIPropertyBag {.impl: "uiresolveddef_getAsPropertyBag".} =
  var value = self.getValue(name, false)[]
  if not isNull(value) and isObject(value):
    for member in getMemberNames(value):
      let slot = jsonMut(value, member)
      slot[] = self.evaluate(slot, false)[]
    return newUIPropertyBag(value)
  default

proc getAsPropetyEvaluation(self: UIResolvedDef, name: string, default: UiExpression): UiExpression {.impl: "uiresolveddef_getAsPropetyEvaluation".} =
  let raw = self.rawValue(name)
  var v = raw
  let stack = self.variableStack
  var state = 0
  while true:
    state = 0
    if v == nil or not isString(v[]) or stack == nil:
      break
    let s = asString(v[], "")
    if s.len != 0 and s[0] == '(':
      result = UIEval.evalExpression(s, stack[], self.variables[])
      state = 1
      if result.isStatic():
        let top = stack[][^1]
        jsonMut(top[], s)[] = result.evaluate(nil)
        v = jsonMut(top[], s)
        result.tokens.setLen(0)
        state = 2
    elif s.len != 0 and s[0] == '$':
      v = UIEval.evalVariable(s, stack[], self.variables[])
      state = 2
    if state != 2:
      break
  if state == 0:
    if v == nil:
      v = raw
    if isString(v[]):
      let s = asString(v[], "")
      if s.len != 0 and s[0] == '#':
        result = UiExpression(tokens: @[], isStaticFlag: true)
        result.addToken(newExprToken(s))
        result.setStatic(true)
        return
    result = default
