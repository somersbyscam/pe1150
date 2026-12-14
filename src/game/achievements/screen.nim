import std/[strutils, unicode]
import api
import ui/controllers/controlbindings
import game/achievements/goals
import game/achievements/rendering

{.push raises: [].}

type
  LocalAchievementScreenController* = ref object of MinecraftScreenController
    state: LocalAchMapState

proc ownView(self: LocalAchievementScreenController): ScreenView =
  let game = self.model.game
  if game == nil or game.screenStack == nil:
    return nil
  for screen in game.screenStack[].screens:
    if screen of ScreenView and ScreenView(screen).controller == ScreenController(self):
      return ScreenView(screen)

proc newLocalAchievementScreenController*(model: MinecraftScreenModel): LocalAchievementScreenController =
  result = LocalAchievementScreenController()
  construct(MinecraftScreenController(result), model)
  result.state = newLocalAchMapState()

method tick*(self: LocalAchievementScreenController): uint32 =
  var arrows: array[4, int16]
  for i in 0 .. 3:
    arrows[i] = int16(self.getNameId(arrowButtons[i]))
  let view = self.ownView()
  self.state.attach(view, int16(self.getNameId(pressButton)), arrows)
  self.state.step(if view != nil: view.inputMode else: self.model.client.getCurrentInputMode())
  MinecraftScreenController_tick(self)

method getButtonBDescription*(self: LocalAchievementScreenController): string =
  "controller.buttonTip.back"

proc toastHasIcon(toast: ToastMessage): bool =
  if toast == nil:
    return false
  if int32(toast.kind) == 0:
    return true

  toast.data.find("\"icon_path\":\"") >= 0

proc wrapToast(font: Font, text: string, width: int32): string =
  if font == nil or font.getLineLength(text, 1.0'f32, false) <= width:
    return text
  var lines: seq[string]
  for paragraph in text.splitLines:
    var start = 0
    while font.getLineLength(paragraph.substr(start), 1.0'f32, false) > width:
      var low = 1
      var high = paragraph.len - start
      while low < high:
        let mid = (low + high + 1) div 2
        var stop = start + mid
        while stop < paragraph.len and (ord(paragraph[stop]) and 0xc0) == 0x80:
          inc stop
        if font.getLineLength(paragraph[start ..< stop], 1.0'f32, false) <= width:
          low = mid
        else:
          high = mid - 1
      let stop = max(start + runeLenAt(paragraph, start), start + low)
      let space = paragraph.rfind(' ', start, min(stop, paragraph.high))
      if space > start:
        lines.add paragraph[start ..< space]
        start = space + 1
      else:
        lines.add paragraph[start ..< stop]
        start = stop
    lines.add paragraph.substr(start)
  lines.join("\n")

proc toastText*(model: MinecraftScreenModel, toast: ToastMessage): string =
  if toast == nil:
    return ""
  var text = I18n.get(toast.title)
  if toast.subtitle.len != 0:
    text.add "\n" & I18n.get(toast.subtitle)
  let window = int32(float32(model.client.getUIWidth()) * GuiData.getInvGuiScale())
  let margins = 2 * 4 + 12 + (if toastHasIcon(toast): 20 else: 0)
  wrapToast(model.getFont(), text, max(1'i32, window - int32(margins)))

proc achievementsBindToast*(controller: ToastScreenController) =
  controller.bindInt(bindingHash("#local_toast_item_id_aux"), proc (): int32 {.closure, raises: [].} =
    let toast = controller.model.getCurrentToast()
    if toast == nil: 0'i32 else: toastItemAux(toast.data), bindAlways)
  controller.bindString(bindingHash("#local_toast_text"), proc (): string {.closure, raises: [].} =
    toastText(controller.model, controller.model.getCurrentToast()), bindAlways)
  controller.bindBool(bindingHash("#local_toast_has_icon"), proc (): bool {.closure, raises: [].} =
    toastHasIcon(controller.model.getCurrentToast()), bindAlways)
  controller.bindBool(bindingHash("#local_toast_no_icon"), proc (): bool {.closure, raises: [].} =
    not toastHasIcon(controller.model.getCurrentToast()), bindAlways)

proc findNamed(control: UIControl, name: string): UIControl =
  if control == nil:
    return nil
  if control.name == name:
    return control
  for child in control.children:
    let found = findNamed(child, name)
    if found != nil:
      return found

proc achievementsToastHit*(game: MinecraftGame, area: RectangleArea, point: Vec2): bool =
  if game != nil and game.screenStack != nil:
    for screen in game.screenStack[].screens:
      if screen of ScreenView:
        let tree = ScreenView(screen).visualTree
        if tree != nil:
          let panel = findNamed(tree.rootControl, "local_toast")
          if panel != nil:
            let scale = GuiData.getGuiScale()
            let position = panel.getPosition()
            let size = panel.getSize()
            return point.x >= position.x * scale and point.x < (position.x + size.x) * scale and
              point.y >= position.y * scale and point.y < (position.y + size.y) * scale
  area.isInside(point.x, point.y)

{.pop.}
