import api
import ui/components/controlhelpers
import ui/core/uicoretypes

proc construct(self: ScrollTrackComponent, owner: UIControl) {.impl: "scrolltrackcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.scrollView.reset()

proc destruct(self: ScrollTrackComponent) {.impl: "scrolltrackcomponent_destruct".} = discard

proc clone(self: ScrollTrackComponent, owner: UIControl): UIComponent {.impl: "scrolltrackcomponent_clone".} = newScrollTrackComponent(owner)

proc receive(self: ScrollTrackComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "scrolltrackcomponent_receive".} =
  result = ComponentReceiveActionType(1)
  let view = self.scrollView.lock()
  if view == nil:
    return
  let scroll = view.getComponent(ScrollViewComponent)
  if scroll != nil and event.kind == 1 and event.getI16(0) == scroll.getScrollbarBoxTrackButton():
    result = scroll.receive(tree, inputContext, animationController, event)

proc getScrollView(self: ScrollTrackComponent): WeakRef[UIControl] {.impl: "scrolltrackcomponent_getScrollView".} = self.scrollView

proc setScrollView(self: ScrollTrackComponent, control: WeakRef[UIControl]) {.impl: "scrolltrackcomponent_setScrollView".} = self.scrollView = control
