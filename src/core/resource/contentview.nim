import api

proc destruct(self: ContentView) {.impl: "contentview_destruct".} =
  discard

proc construct(self: ContentView, contentManager: var ContentManager) {.impl: "contentview_construct".} =
  self.contentManager = addr contentManager
  self.items = @[]
  self.reloadCallback = nil
  self.collections = @[]
  self.viewSources = @[]

proc getNumberOfItems(self: ContentView): int32 {.impl: "contentview_getNumberOfItems".} =
  int32(self.items.len)

proc getItem(self: ContentView, index: uint32): ptr ContentItem {.impl: "contentview_getItem".} =
  if index < uint32(self.items.len): self.items[int(index)] else: nil

proc getItemConst(self: ContentView, index: uint32): ptr ContentItem {.impl: "contentview_getItemConst".} =
  if index < uint32(self.items.len): self.items[int(index)] else: nil

proc getTotalSize(self: ContentView): uint64 {.impl: "contentview_getTotalSize".} =
  for item in self.items:
    result += item[].size

proc reload(self: ContentView) {.impl: "contentview_reload".} =
  self.items.setLen(0)
  for collection in self.collections:
    collection.items.setLen(0)
  if self.viewSources.len == 0:
    for entry in self.contentManager[].getContentItems():
      let item = addr entry[]
      doAssert self.filter != nil
      if self.filter(item):
        self.items.add item
      for collection in self.collections:
        doAssert collection.filter != nil
        if collection.filter(item):
          collection.items.add item
  else:
    for viewSource in self.viewSources:
      for item in viewSource.items:
        doAssert self.filter != nil
        if self.filter(item):
          self.items.add item
        for collection in self.collections:
          doAssert collection.filter != nil
          if collection.filter(item):
            collection.items.add item
  for collection in self.collections:
    if collection.items.len != 0:
      var total = 0'u64
      for item in collection.items:
        total = total + item[].size
      if total != 0:
        collection.item[].size = total
        self.items.add addr collection.item[]
  if self.sortFunc != nil:
    let order = self.sortFunc
    stdSort(self.items, proc (a: ptr ContentItem, b: ptr ContentItem): bool = order(a, b))
  if self.reloadCallback != nil:
    self.reloadCallback()

proc setSortFunc(self: ContentView, sortFunc: proc (a0: ptr ContentItem, a1: ptr ContentItem): bool {.closure, raises: [].}) {.impl: "contentview_setSortFunc".} =
  self.sortFunc = sortFunc
  let order = self.sortFunc

  stdSort(self.items, proc (a: ptr ContentItem, b: ptr ContentItem): bool =
    doAssert order != nil
    order(a, b))

proc addViewSource(self: ContentView, source: ContentView) {.impl: "contentview_addViewSource".} =
  self.viewSources.add unowned(source)

proc onReload(self: ContentView, callback: proc () {.closure, raises: [].}) {.impl: "contentview_onReload".} =
  self.reloadCallback = callback

proc createItemCollection(self: ContentView, item: ref ContentItem, filter: proc (a0: ptr ContentItem): bool {.closure, raises: [].}) {.impl: "contentview_createItemCollection".} =
  item.contentType = ContentType(6)
  item.contentId = self.contentManager[].generateContentId()
  let collection = ContentViewItemCollection(item: item, filter: filter)
  self.collections.add collection
  self.reload()
