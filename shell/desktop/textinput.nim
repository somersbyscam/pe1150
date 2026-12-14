proc activeEditor(self: DesktopClient): tuple[view: ScreenView, edit: TextEditComponent] =
  if not self.keyboardVisible or self.game == nil or self.game.screenStack == nil or self.game.screenStack[].screens.len == 0:
    return
  let screen = self.game.screenStack[].getScreen()
  if screen of ScreenView:
    let view = ScreenView(screen)
    let control = view.selectedControl.lock()
    if view.unk144 and control != nil:
      return (view, control.getComponent(TextEditComponent))

proc moveTextCaret(self: DesktopClient, pos: int32) =
  self.textCaret = pos
  Keyboard.inputCaretLocation.add pos

proc editCharacter(self: DesktopClient, view: ScreenView, edit: TextEditComponent, text: string, pos: int32) =
  if edit.isNumbersOnly() and text != "\b":
    for c in text:
      if c notin {'0'..'9'}: return
  let outcome = edit.editTextAt(text, pos)
  case int32(outcome)
  of 2: self.moveTextCaret(max(0'i32, pos - 1))
  of 3: self.moveTextCaret(pos + Util.utf8len(text, true))
  else: self.moveTextCaret(pos)
  view.fireTextChangedEventTextEditControl(edit, false, outcome)

proc pasteText(self: DesktopClient) =
  let (view, edit) = self.activeEditor()
  if edit == nil:
    return

  let source = self.clipboardText()
  let length = Util.utf8len(edit.getText(), true)
  let multiline = edit.getEnabledNewline()
  let numbers = edit.isNumbersOnly()
  var text = ""
  for i, c in source:
    if numbers:
      if c in {'0'..'9'}: text.add c
    elif c in {'\r', '\n'}:
      if not multiline: break
      if c == '\r' or i == 0 or source[i - 1] != '\r':
        text.add '\n'
    elif c >= ' ' and c != '\x7f':
      text.add c
  if not edit.getConstrainedToRect():
    let remaining = int64(edit.getMaxLength()) - int64(length)
    if remaining <= 0: return
    if int64(Util.utf8len(text, true)) > remaining:
      text = Util.utf8substring(text, 0, int32(remaining))
  if text.len != 0:
    self.editCharacter(view, edit, text, min(self.textCaret, length))

proc editKey(self: DesktopClient, code: int32, down: bool): bool =
  if code in [35'i32, 36, 37, 39, 46]:
    let (view, edit) = self.activeEditor()
    if edit != nil:
      if down:
        let length = Util.utf8len(edit.getText(), true)
        let pos = min(self.textCaret, length)
        case code
        of 35: self.moveTextCaret(length)
        of 36: self.moveTextCaret(0)
        of 37: self.moveTextCaret(max(0'i32, pos - 1))
        of 39: self.moveTextCaret(min(length, pos + 1))
        of 46:
          if pos < length: self.editCharacter(view, edit, "\b", pos + 1)
        else: discard
      return true

proc typeText(self: DesktopClient, code: int32, text: string) =
  if code == 0x16:
    self.pasteText()
  elif code == 13:
    let (view, edit) = self.activeEditor()
    if edit != nil and edit.getEnabledNewline():
      self.editCharacter(view, edit, "\n", min(self.textCaret, Util.utf8len(edit.getText(), true)))
    else:
      feedText("\n")
  elif code == 8 or (code >= 0x20 and code != 0x7f):
    let (view, edit) = self.activeEditor()
    if edit != nil:
      self.editCharacter(view, edit, text, min(self.textCaret, Util.utf8len(edit.getText(), true)))
    else:
      feedText(text)
