import api

proc construct(self: SliderBoxComponent, owner: UIControl) {.impl: "sliderboxcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.hover = false

proc clone(self: SliderBoxComponent, owner: UIControl): UIComponent {.impl: "sliderboxcomponent_clone".} =
  let copy = newSliderBoxComponent(owner)
  copy.defaultControl = self.defaultControl
  copy.hoverControl = self.hoverControl
  copy.lockedControl = self.lockedControl
  copy

proc getSliderControl(self: SliderBoxComponent): WeakRef[UIControl] {.impl: "sliderboxcomponent_getSliderControl".} = self.sliderControl

proc setSliderControl(self: SliderBoxComponent, control: WeakRef[UIControl]) {.impl: "sliderboxcomponent_setSliderControl".} =
  self.sliderControl = control
  self.updateControlVisibility()

proc updateControlVisibility(self: SliderBoxComponent) {.impl: "sliderboxcomponent_updateControlVisibility".} =
  let locked = self.isLocked()
  let normal = self.defaultControl.lock()
  if normal != nil:
    normal.setVisible(not locked and not self.hover, false, true)
  let hovered = self.hoverControl.lock()
  if hovered != nil:
    hovered.setVisible(self.hover and not locked, false, true)
  let disabled = self.lockedControl.lock()
  if disabled != nil:
    disabled.setVisible(locked, false, true)

proc getDefaultControl(self: SliderBoxComponent): WeakRef[UIControl] {.impl: "sliderboxcomponent_getDefaultControl".} = self.defaultControl

proc setDefaultControl(self: SliderBoxComponent, control: WeakRef[UIControl]) {.impl: "sliderboxcomponent_setDefaultControl".} =
  self.defaultControl = control
  self.updateControlVisibility()

proc getHoverControl(self: SliderBoxComponent): WeakRef[UIControl] {.impl: "sliderboxcomponent_getHoverControl".} = self.hoverControl

proc setHoverControl(self: SliderBoxComponent, control: WeakRef[UIControl]) {.impl: "sliderboxcomponent_setHoverControl".} =
  self.hoverControl = control
  self.updateControlVisibility()

proc getLockedControl(self: SliderBoxComponent): WeakRef[UIControl] {.impl: "sliderboxcomponent_getLockedControl".} = self.lockedControl

proc setLockedControl(self: SliderBoxComponent, control: WeakRef[UIControl]) {.impl: "sliderboxcomponent_setLockedControl".} =
  self.lockedControl = control
  self.updateControlVisibility()

proc setHover(self: SliderBoxComponent, hover: bool) {.impl: "sliderboxcomponent_setHover".} =
  self.hover = hover
  self.updateControlVisibility()

proc destruct(self: SliderBoxComponent) {.impl: "sliderboxcomponent_destruct".} = discard
