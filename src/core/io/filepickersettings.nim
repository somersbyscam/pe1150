import api

proc construct(self: var FilePickerSettings, other: FilePickerSettings) {.impl: "filepickersettings_construct".} =
  self = other

proc destruct(self: var FilePickerSettings) {.impl: "filepickersettings_destruct".} =
  discard

proc construct(self: var FilePickerSettings) {.impl: "filepickersettings_constructV2".} =
  self.onOperationComplete = proc (success: bool) {.closure, raises: [].} = discard
  self.onFilePicked = proc (settings: FilePickerSettings, path: string) {.closure, raises: [].} = discard
  self.fileDescriptions = @[]
  self.defaultFileDescription = -1
  self.pickerType = FilePickerSettingsPickerType(0)
  self.defaultFileName = ""
  self.pickerTitle = ""

proc addFileDescription(self: var FilePickerSettings, extension: string, description: string, isDefault: bool) {.impl: "filepickersettings_addFileDescription".} =
  self.fileDescriptions.add FilePickerSettingsFileDescription(extension: extension, description: description)
  if self.defaultFileDescription == -1 or isDefault:
    self.defaultFileDescription = int32(self.fileDescriptions.len) - 1

proc getPickerType(self: FilePickerSettings): FilePickerSettingsPickerType {.impl: "filepickersettings_getPickerType".} =
  self.pickerType

proc setPickerType(self: var FilePickerSettings, pickerType: FilePickerSettingsPickerType) {.impl: "filepickersettings_setPickerType".} =
  self.pickerType = pickerType

proc getFileDescriptions(self: FilePickerSettings): seq[FilePickerSettingsFileDescription] {.impl: "filepickersettings_getFileDescriptions".} =
  self.fileDescriptions

proc getDefaultFileDescription(self: FilePickerSettings): FilePickerSettingsFileDescription {.impl: "filepickersettings_getDefaultFileDescription".} =
  if self.defaultFileDescription >= 0 and self.defaultFileDescription < self.fileDescriptions.len:
    result = self.fileDescriptions[self.defaultFileDescription]

proc setDefaultFileName(self: var FilePickerSettings, name: string) {.impl: "filepickersettings_setDefaultFileName".} =
  self.defaultFileName = name

proc getDefaultFileName(self: FilePickerSettings): string {.impl: "filepickersettings_getDefaultFileName".} =
  self.defaultFileName

proc getPickerTitle(self: FilePickerSettings): string {.impl: "filepickersettings_getPickerTitle".} =
  self.pickerTitle

proc setPickerTitle(self: var FilePickerSettings, title: string) {.impl: "filepickersettings_setPickerTitle".} =
  self.pickerTitle = title
