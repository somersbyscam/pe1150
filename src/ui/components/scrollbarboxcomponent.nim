import api
import ui/core/uicoretypes

proc construct(self: ScrollbarBoxComponent, owner: UIControl) {.impl: "scrollbarboxcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.scrollView.reset()

proc clone(self: ScrollbarBoxComponent, owner: UIControl): UIComponent {.impl: "scrollbarboxcomponent_clone".} = newScrollbarBoxComponent(owner)

proc getScrollView(self: ScrollbarBoxComponent): WeakRef[UIControl] {.impl: "scrollbarboxcomponent_getScrollView".} = self.scrollView

proc setScrollView(self: ScrollbarBoxComponent, control: WeakRef[UIControl]) {.impl: "scrollbarboxcomponent_setScrollView".} = self.scrollView = control

proc receive(self: ScrollbarBoxComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "scrollbarboxcomponent_receive".} =
  result = ComponentReceiveActionType(1)
  if event.kind != 1:
    return ComponentReceiveActionType(0)
  let view = self.scrollView.lock()
  if view == nil:
    return
  let scroll = view.getComponent(ScrollViewComponent)
  if scroll == nil:
    return
  if event.data[5] == 0:
    scroll.setScrollBoxPressed(ButtonState(0))
  elif event.data[5] == 1:
    scroll.setScrollBoxPressed(ButtonState(1))
  result = ComponentReceiveActionType(0)

proc destruct(self: ScrollbarBoxComponent) {.impl: "scrollbarboxcomponent_destruct".} = discard
