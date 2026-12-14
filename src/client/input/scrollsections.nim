import api
import ui/core/uicoretypes

proc haveSameScrollSection(T: typedesc[GlobalScope], a: WeakRef[UIControl], b: WeakRef[UIControl]): bool {.impl: "scrollsections_haveSameScrollSection".} =
  var first = a.lock().getParent()
  var clipped = false
  while first != nil:
    if first.getClipsChildren():
      clipped = true
      break
    first = first.getParentConst()
  var second = b.lock().getParent()
  while second != nil:
    if second.getClipsChildren():
      break
    second = second.getParentConst()
  clipped and first == second
