import api
import game/components/componentstypes
import ui/controllers/controlbindings

proc construct(self: PortfolioScreenController, model: MinecraftScreenModel) {.impl: "portfolioscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.currentPage = 0
  self.unk1b8 = 0
  self.registerEventHandlers()
  self.registerBindings()
  self.buildPhotoRecords()

proc recordIndex(self: PortfolioScreenController, index: int32): uint32 =
  cast[uint32](self.currentPage * 2 +% index)

proc onCaptionChanged(self: PortfolioScreenController, data: var TextEditScreenEventData, index: int32): UiViewRequest {.raises: [].} =
  if index < 0:
    return UiViewRequest(1)
  let i = self.recordIndex(index)
  if uint32(self.photoRecords.len) <= i:
    return UiViewRequest(1)
  let text = textEditBag(data).propString("#item_name", "")
  if text != self.photoRecords[i].caption:
    self.photoRecords[i].caption = text
    self.photoRecords[i].state = 2
  UiViewRequest(1)

proc registerEventHandlers(self: PortfolioScreenController) {.impl: "portfolioscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.portfolio_export")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.handlePortfolioExport(bag)))
  self.registerButtonClickHandler(int16(self.getNameId("button.portfolio_delete_photo_left")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.deletePhoto(cast[uint32](self.currentPage +% self.currentPage))
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.portfolio_delete_photo_right")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.deletePhoto(cast[uint32](self.currentPage +% self.currentPage +% 1))
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.portfolio_page_prev")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.handlePortfolioPageBack(bag)))
  self.registerButtonClickHandler(int16(self.getNameId("button.portfolio_page_next")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.handlePortfolioPageNext(bag)))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#text_box_photos")), proc (data: var TextEditScreenEventData, index: int32): UiViewRequest {.closure, raises: [].} =
    self.onCaptionChanged(data, index))

proc captionAt(self: PortfolioScreenController, index: int32): string {.raises: [].} =
  if index < 0:
    return ""
  let i = self.recordIndex(index)
  if i >= uint32(self.photoRecords.len):
    return ""
  if self.photoRecords[i].state == 0:
    self.photoRecords[i].state = 1
    let path = self.model.fetchScreenshotsPath() & self.photoRecords[i].path
    if not ImageUtils.loadMetadataJPEG(self.photoRecords[i].caption, path):
      self.photoRecords[i].caption = ""
  self.photoRecords[i].caption

proc registerBindings(self: PortfolioScreenController) {.impl: "portfolioscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindStringForCollection(bindingHash("photos"), bindingHash("#text_box_item_name"), proc (index: int32): string {.closure, raises: [].} =
    self.captionAt(index), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("photos"), bindingHash("#photo_page_item_name_left"), proc (index: int32): string {.closure, raises: [].} =
    let i = self.recordIndex(index)
    if i >= uint32(self.photoRecords.len):
      return ""
    I18n.get("portfolioScreen.page", @[$cast[int32](i + 1)]), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("photos"), bindingHash("#photo_page_item_name_right"), proc (index: int32): string {.closure, raises: [].} =
    if cast[uint32](index +% 1 +% self.currentPage * 2) >= uint32(self.photoRecords.len):
      return ""
    I18n.get("portfolioScreen.page", @[$(index +% self.currentPage * 2 +% 2)]), bindAlwaysAt)
  self.bindBoolForCollection(bindingHash("photos"), bindingHash("#photo_visibility"), proc (index: int32): bool {.closure, raises: [].} =
    self.recordIndex(index) < uint32(self.photoRecords.len), bindAlwaysAt)
  self.bindBool(bindingHash("#trash_visibility_left"), proc (): bool {.closure, raises: [].} =
    cast[uint32](self.currentPage +% self.currentPage) < uint32(self.photoRecords.len), bindAlways)
  self.bindBool(bindingHash("#trash_visibility_right"), proc (): bool {.closure, raises: [].} =
    cast[uint32](self.currentPage +% self.currentPage +% 1) < uint32(self.photoRecords.len), bindAlways)
  self.bindBool(bindingHash("#page_prev_visibility"), proc (): bool {.closure, raises: [].} =
    self.currentPage > 0, bindAlways)
  self.bindBool(bindingHash("#page_next_visibility"), proc (): bool {.closure, raises: [].} =
    self.currentPage < self.unk1b8, bindAlways)
  self.bindBool(bindingHash("#export_visibility"), proc (): bool {.closure, raises: [].} =
    self.photoRecords.len != 0, bindAlways)
  self.bindStringForCollection(bindingHash("photos"), bindingHash("#screenshot_path"), proc (index: int32): string {.closure, raises: [].} =
    let i = self.recordIndex(index)
    if i >= uint32(self.photoRecords.len):
      return ""
    self.photoRecords[i].path, bindAlwaysAt)
  self.bindColor(bindingHash("#edit_box_text_color"), proc (): Color {.closure, raises: [].} =
    Color.BLACK, bindAlways)

proc buildPhotoRecords(self: PortfolioScreenController) {.impl: "portfolioscreencontroller_buildPhotoRecords".} =
  let self {.cursor.} = self
  self.photoRecords.setLen(0)
  var path = self.model.fetchScreenshotsPath()
  path = McFile.cleanPath(path)
  var record: PortfolioScreenControllerPhotoRecord
  let base = path
  discard McFile.forEachIn(path, true, proc (entry: string, info: pointer) {.closure, raises: [].} =
    if McFile.isDirectory(cast[ptr McFileStat](info)[]):
      return
    if not Util.endsWith(entry, ".jpeg"):
      return
    doAssert entry.len >= base.len
    record.path = entry.substr(base.len)
    self.photoRecords.add record)
  if self.photoRecords.len != 0:
    stdSort(self.photoRecords, proc (x, y: PortfolioScreenControllerPhotoRecord): bool = x.path < y.path)
  self.buildLastPage()

proc destruct(self: PortfolioScreenController) {.impl: "portfolioscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)

proc onTerminate(self: PortfolioScreenController) {.impl: "portfolioscreencontroller_onTerminate".} =
  self.saveCaptions()

proc saveCaptions(self: PortfolioScreenController) {.impl: "portfolioscreencontroller_saveCaptions".} =
  let writer = self.model.createJpegCommentWriter()
  self.captionCount = 0
  for record in self.photoRecords.mitems:
    if record.caption.len != 0:
      self.captionCount = self.captionCount + 1
    if record.state == 2:
      discard writer[].execute(self.model.fetchScreenshotsPath() & record.path, record.caption, Color.BLACK)
      record.state = 1

proc isStillValid(self: PortfolioScreenController): bool {.impl: "portfolioscreencontroller_isStillValid".} =
  self.model.isPlayerValid()

proc addStaticScreenVars(self: PortfolioScreenController, vars: var JsonValue) {.impl: "portfolioscreencontroller_addStaticScreenVars".} =
  let slot = addr vars.mget("$screenshot_file_system")
  assign(slot[], toJson(ResourceUtil.stringFromPath(ResourceFileSystem(8))))
  ScreenController_addStaticScreenVars(self, vars)

proc handlePortfolioExport(self: PortfolioScreenController, bag: UIPropertyBag): uint32 {.impl: "portfolioscreencontroller_handlePortfolioExport".} =
  self.saveCaptions()
  self.exportScreenshotsToZipFile()
  self.model.triggerPortfolioExportedTelemetry(int32(self.photoRecords.len), self.captionCount)
  1

proc deletePhoto(self: PortfolioScreenController, index: uint32) {.impl: "portfolioscreencontroller_deletePhoto".} =
  if index >= uint32(self.photoRecords.len):
    return
  let path = self.model.fetchScreenshotsPath() & self.photoRecords[index].path
  discard stdioRemove(path)
  self.photoRecords.delete(int(index))
  let count = uint32(self.photoRecords.len)
  let lastPage = cast[int32](((count and 1) - 1) + (count shr 1))
  self.unk1b8 = lastPage
  let page = self.currentPage
  var clamped = 0'i32
  if page > -1:
    clamped = page
  if lastPage < page:
    clamped = lastPage
  self.currentPage = clamped

proc buildLastPage(self: PortfolioScreenController) {.impl: "portfolioscreencontroller_buildLastPage".} =
  let count = uint32(self.photoRecords.len)
  var last = (count shr 1) - 1
  if (count and 1) != 0:
    last = count shr 1
  self.unk1b8 = cast[int32](last)
  self.requestPage(self.currentPage)

proc handlePhotoDeleteLeftPage(self: PortfolioScreenController, bag: UIPropertyBag): uint32 {.impl: "portfolioscreencontroller_handlePhotoDeleteLeftPage".} =
  self.deletePhoto(cast[uint32](self.currentPage * 2))
  1

proc handlePhotoDeleteRightPage(self: PortfolioScreenController, bag: UIPropertyBag): uint32 {.impl: "portfolioscreencontroller_handlePhotoDeleteRightPage".} =
  self.deletePhoto(cast[uint32](self.currentPage * 2 + 1))
  1

proc handlePortfolioPageBack(self: PortfolioScreenController, bag: UIPropertyBag): uint32 {.impl: "portfolioscreencontroller_handlePortfolioPageBack".} =
  self.saveCaptions()
  self.requestPage(self.currentPage - 1)
  1

proc requestPage(self: PortfolioScreenController, page: int32) {.impl: "portfolioscreencontroller_requestPage".} =
  var value = 0'i32
  if -1 < page:
    value = page
  if self.unk1b8 < page:
    value = self.unk1b8
  self.currentPage = value

proc handlePortfolioPageNext(self: PortfolioScreenController, bag: UIPropertyBag): uint32 {.impl: "portfolioscreencontroller_handlePortfolioPageNext".} =
  self.saveCaptions()
  var value = self.currentPage + 1
  if value < 0:
    value = 0
  if self.unk1b8 <= self.currentPage:
    value = self.unk1b8
  self.currentPage = value
  1
