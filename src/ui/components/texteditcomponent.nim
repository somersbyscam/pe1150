import api
import game/components/componentstypes
import ui/components/controlhelpers
import ui/core/uicoretypes

proc labelText(label: WeakRef[UIControl]): TextComponent =
  let control = label.lock()
  if control != nil:
    result = control.getComponent(TextComponent)

proc construct(self: TextEditComponent, owner: UIControl) {.impl: "texteditcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.maxLength = 0x80
  self.constrainedToRect = false
  self.textType = TextType(0)
  self.gridCollectionName = ""
  self.textEditComponentId = -1
  self.canBeDeselectedFlag = true
  self.unk2f = false

proc destruct(self: TextEditComponent) {.impl: "texteditcomponent_destruct".} = discard

proc clone(self: TextEditComponent, owner: UIControl): UIComponent {.impl: "texteditcomponent_clone".} =
  let copy = newTextEditComponent(owner)
  copy.maxLength = self.maxLength
  copy.constrainedToRect = self.constrainedToRect
  copy.textType = self.textType
  copy.font = self.font
  copy.gridCollectionName = self.gridCollectionName
  copy.textEditComponentId = self.textEditComponentId
  copy.canBeDeselectedFlag = self.canBeDeselectedFlag
  copy

proc receive(self: TextEditComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "texteditcomponent_receive".} =
  result = ComponentReceiveActionType(1)
  if event.kind != 1 or event.data[5] != 0:
    return
  let owner = self.getOwner()
  if owner.getSelected():
    if event.data[6] == 0:
      return
    if self.canBeDeselectedFlag:
      owner.setSelected(false)
    result = ComponentReceiveActionType(0)
  else:
    if event.data[7] == 0:
      return
    owner.setSelected(true)
    result = ComponentReceiveActionType(0)

proc canBeDeselected(self: TextEditComponent): bool {.impl: "texteditcomponent_canBeDeselected".} = self.canBeDeselectedFlag

proc updateCaretBlink(self: TextEditComponent, dt: float32) {.impl: "texteditcomponent_updateCaretBlink".} =
  let text = labelText(self.labelControl)
  if text != nil:
    text.updateCaretBlink(dt)

proc selectControl(self: TextEditComponent) {.impl: "texteditcomponent_selectControl".} =
  let control = self.labelControl.lock()
  if control != nil:
    let text = control.getComponent(TextComponent)
    if text != nil:
      self.hidePlaceHolderControl()
      setBagBool(control.getPropertyBag(), "#text_edit_selected", true)
      text.setShouldRenderCaret(true)
      self.unk2f = true

proc hidePlaceHolderControl(self: TextEditComponent) {.impl: "texteditcomponent_hidePlaceHolderControl".} =
  let placeHolder = self.placeHolderControl.lock()
  if placeHolder != nil:
    placeHolder.setVisible(false, true, true)

proc deselectControl(self: TextEditComponent) {.impl: "texteditcomponent_deselectControl".} =
  let control = self.labelControl.lock()
  if control != nil:
    let text = control.getComponent(TextComponent)
    if text != nil:
      if text.calculateUpdatedText().len == 0:
        self.showPlaceHolderControl()
      text.setShouldRenderCaret(false)
      self.unk2f = false
    setBagBool(control.getPropertyBag(), "#text_edit_selected", false)
    if text != nil:
      text.setShouldRenderCaret(false)
    self.unk2f = false

proc showPlaceHolderControl(self: TextEditComponent) {.impl: "texteditcomponent_showPlaceHolderControl".} =
  let placeHolder = self.placeHolderControl.lock()
  if placeHolder != nil:
    placeHolder.setVisible(true, true, true)

proc setLabelControl(self: TextEditComponent, control: WeakRef[UIControl]) {.impl: "texteditcomponent_setLabelControl".} = self.labelControl = control

proc setPlaceHolderControl(self: TextEditComponent, control: WeakRef[UIControl]) {.impl: "texteditcomponent_setPlaceHolderControl".} = self.placeHolderControl = control

proc setTextEditComponentId(self: TextEditComponent, id: int16) {.impl: "texteditcomponent_setTextEditComponentId".} = self.textEditComponentId = id

proc getTextEditComponentId(self: TextEditComponent): int16 {.impl: "texteditcomponent_getTextEditComponentId".} = self.textEditComponentId

proc getGridCollectionName(self: TextEditComponent): string {.impl: "texteditcomponent_getGridCollectionName".} = self.gridCollectionName

proc setGridCollectionName(self: TextEditComponent, name: string) {.impl: "texteditcomponent_setGridCollectionName".} = self.gridCollectionName = name

proc getText(self: TextEditComponent): string {.impl: "texteditcomponent_getText".} =
  let label = labelText(self.labelControl)
  if label == nil:
    return ""
  label.calculateUpdatedText()

proc getFont(self: TextEditComponent): Font {.impl: "texteditcomponent_getFont".} = self.font

proc setFont(self: TextEditComponent, font: Font) {.impl: "texteditcomponent_setFont".} = self.font = font

proc setText(self: TextEditComponent, text: string) {.impl: "texteditcomponent_setText".} =
  let label = labelText(self.labelControl)
  if label != nil:
    label.setText(text)
    if text.len == 0 and not self.unk2f:
      self.showPlaceHolderControl()
    else:
      self.hidePlaceHolderControl()

proc getTextType(self: TextEditComponent): TextType {.impl: "texteditcomponent_getTextType".} = self.textType

proc setTextType(self: TextEditComponent, textType: TextType) {.impl: "texteditcomponent_setTextType".} = self.textType = textType

proc isNumbersOnly(self: TextEditComponent): bool {.impl: "texteditcomponent_isNumbersOnly".} = int32(self.textType) == 2

proc getMaxLength(self: TextEditComponent): uint32 {.impl: "texteditcomponent_getMaxLength".} = self.maxLength

proc setMaxLength(self: TextEditComponent, maxLength: uint32) {.impl: "texteditcomponent_setMaxLength".} = self.maxLength = maxLength

proc getConstrainedToRect(self: TextEditComponent): bool {.impl: "texteditcomponent_getConstrainedToRect".} = self.constrainedToRect

proc setConstrainedToRect(self: TextEditComponent, value: bool) {.impl: "texteditcomponent_setConstrainedToRect".} = self.constrainedToRect = value

proc setCaretPosition(self: TextEditComponent, position: int32) {.impl: "texteditcomponent_setCaretPosition".} =
  let label = labelText(self.labelControl)
  if label != nil:
    label.setCaretPosition(position)

proc editTextAt*(self: TextEditComponent, text: string, position: int32 = -1): TextCharEventResult {.raises: [].} =
  var isEnter = false
  var isBackspace = false
  if text.len >= 1:
    isEnter = text[0] == '\r' or text[0] == '\n'
    isBackspace = text[0] == '\b'
  var current = self.getText()
  if not self.enabledNewline and isEnter:
    return TextCharEventResult(1)
  let length = Util.utf8len(current, true)
  let caret = if position < 0: length else: min(position, length)
  if isBackspace:
    if caret > 0:
      current = Util.utf8substring(current, 0, caret - 1) & Util.utf8substring(current, caret, -1)
      self.setText(current)
    return TextCharEventResult(2)
  if caret == length:
    current.add text
  else:
    current = Util.utf8substring(current, 0, caret) & text & Util.utf8substring(current, caret, -1)
  if not self.constrainedToRect:
    if Util.utf8len(current, true) <= cast[int32](self.maxLength):
      self.setText(current)
      return TextCharEventResult(3)
  else:
    let label = self.labelControl.lock()
    if label != nil:
      let size = self.getOwner().getSize()
      let scale = label.getComponent(TextComponent).getFontScale()
      let height = self.font.getTextHeight(current, ftoi(size.x), scale, true)
      let wrap = self.font.getWrapHeight()
      if not (scale * wrap + float32(height) > size.y):
        self.setText(current)
        return TextCharEventResult(3)
  current = if position >= 0: self.getText() else: Util.utf8substring(current, 0, Util.utf8len(current, true) - 1)
  AppPlatform.singleton().updateTextBoxText(current)
  TextCharEventResult(4)

proc handleTextCharEvent(self: TextEditComponent, tree: VisualTree, text: string, a2: bool): TextCharEventResult {.impl: "texteditcomponent_handleTextCharEvent".} =
  self.editTextAt(text)

proc getEnabledNewline(self: TextEditComponent): bool {.impl: "texteditcomponent_getEnabledNewline".} = self.enabledNewline

proc getCollectionIndex(self: TextEditComponent): int32 {.impl: "texteditcomponent_getCollectionIndex".} = self.getOwnerConst().findCollectionIndex(self.gridCollectionName)

proc setEnabledNewline(self: TextEditComponent, value: bool) {.impl: "texteditcomponent_setEnabledNewline".} = self.enabledNewline = value

proc getLabelPropertyBag(self: TextEditComponent): UIPropertyBag {.impl: "texteditcomponent_getLabelPropertyBag".} =
  let label = self.labelControl.lock()
  if label != nil:
    result = label.getPropertyBag()

proc setCanBeDeselected(self: TextEditComponent, value: bool) {.impl: "texteditcomponent_setCanBeDeselected".} = self.canBeDeselectedFlag = value

proc registerPropertyChangedNotifications(self: TextEditComponent) {.impl: "texteditcomponent_registerPropertyChangedNotifications".} =
  let self {.cursor.} = self
  let label = self.labelControl.lock()
  if label == nil:
    return
  let bag = label.getPropertyBag()
  var field = ""
  if not isNull(bag.bag.json) and isObject(bag.bag.json):
    let item = jsonGet(bag.bag.json, "#property_field")
    if isString(item[]):
      field = asString(item[], "")
  label.getPropertyBag().registerForPropertyChangedNotification(field, "", self.labelControl,
    proc (control: WeakRef[UIControl], name: string, value: JsonValue, context: UIPropertyBagContextObject) {.closure, raises: [].} =
      if self.getText().len == 0 and not self.unk2f:
        self.showPlaceHolderControl()
      else:
        self.hidePlaceHolderControl())

proc getCaretHeightOffset(self: TextEditComponent): float32 {.impl: "texteditcomponent_getCaretHeightOffset".} =
  let text = labelText(self.labelControl)
  if text != nil:
    return text.getCaretHeightOffset()
  0.0'f32

proc getTextPos(self: TextEditComponent): GlmVec2 {.impl: "texteditcomponent_getTextPos".} =
  let control = self.labelControl.lock()
  if control != nil:
    return control.getPosition()
  GlmVec2()
