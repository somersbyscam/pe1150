import api
import game/components/componentstypes
import core/util/jsontext

const
  languagesFile = "texts/languages.json"
  languageNamesFile = "texts/language_names.json"

proc findAvailableLanguages(T: typedesc[I18n], packs: ResourcePackManager): seq[string] {.impl: "i18n_findAvailableLanguages".} =
  var root = jsonNull()
  var reader = initJsonReader()
  for version in packs.loadAllVersionsOf(ResourceLocation(path: languagesFile, fileSystem: ResourceFileSystem(0), unk8: "")):
    if reader.parse(version, root, true):
      I18n.findAvailableLanguages(root, result)

proc findAvailableLanguages(T: typedesc[I18n], json: JsonValue, dest: var seq[string]) {.impl: "i18n_findAvailableLanguagesV2".} =
  for item in json:
    let code = item.asString("")
    if code notin dest:
      dest.add code

proc generatePackKeyPrefix(T: typedesc[I18n], manifest: PackManifest): string {.impl: "i18n_generatePackKeyPrefix".} =
  manifest.getIdentity().id.asString() & manifest.getIdentity().version.asString()

proc findAvailableLanguageNames(T: typedesc[I18n], packs: ResourcePackManager): HashMap[string, string] {.impl: "i18n_findAvailableLanguageNames".} =
  var root = jsonNull()
  var reader = initJsonReader()
  for version in packs.loadAllVersionsOf(ResourceLocation(path: languageNamesFile, fileSystem: ResourceFileSystem(0), unk8: "")):
    if reader.parse(version, root, true):
      I18n.findAvailableLanguageNames(root, result)

proc findAvailableLanguageNames(T: typedesc[I18n], json: JsonValue, dest: var HashMap[string, string]) {.impl: "i18n_findAvailableLanguageNamesV2".} =
  for item in json:
    if item.isArray():
      let key = item[0].asString("")
      let value = item[1].asString("")
      if value.len != 0:
        dest[key] = value
      elif dest.mgetOrPut(key, "").len == 0:
        dest[key] = value

proc loadLanguages(T: typedesc[I18n], packs: ResourcePackManager, skins: SkinRepository, code: string) {.impl: "i18n_loadLanguages".} =
  let previous = if I18n.mCurrentLanguage == nil: "" else: I18n.mCurrentLanguage.getFullLanguageCode()
  I18n.mCurrentLanguage = nil
  I18n.mLanguages.setLen(0)
  I18n.mAdditionalTranslationsBackup.setLen(0)
  I18n.mSkinRepository = skins
  I18n.mResourcePackManager = packs
  I18n.mLanguageCodes = I18n.findAvailableLanguages(packs)
  I18n.mLanguageNames = I18n.findAvailableLanguageNames(packs)
  let first = newLocalization(I18n.mLanguageCodes[0], nil)
  first.loadFromResourcePackManager(packs, I18n.mPackReservedKeys)
  I18n.mLanguages.add first
  I18n.mPackKeywordLanguages.add newLocalization(I18n.mLanguageCodes[0], nil)
  let chosen = I18n.getLocaleCodeFor2(if code.len == 0: previous else: code)
  if chosen != I18n.mLanguageCodes[0]:
    let loc = newLocalization(chosen, I18n.mLanguages[0])
    loc.loadFromResourcePackManager(packs, I18n.mPackReservedKeys)
    I18n.mLanguages.add loc
  I18n.chooseLanguage(I18n.mLanguages[^1])
  if skins != nil:
    skins.refreshPremiumSkinPacks()

proc getLocaleCodeFor(T: typedesc[I18n], code: string): string {.impl: "i18n_getLocaleCodeFor".} =
  I18n.getLocaleCodeFor2(code)

proc chooseLanguage(T: typedesc[I18n], language: Localization) {.impl: "i18n_chooseLanguage".} =
  I18n.mCurrentLanguage = language
  I18n.mCurrentPackMetaLanguage = I18n.getPackKeywordLocale(language.getFullLanguageCode())
  I18n.setLanguageSupportsHypenSplitting(language)

proc loadAllLanguages(T: typedesc[I18n], packs: ResourcePackManager) {.impl: "i18n_loadAllLanguages".} =
  I18n.mLanguageCodes = I18n.findAvailableLanguages(packs)
  I18n.mLanguageNames = I18n.findAvailableLanguageNames(packs)
  for code in I18n.mLanguageCodes:
    let fallback = if I18n.mLanguages.len > 0: I18n.mLanguages[0] else: nil
    let loc = newLocalization(code, fallback)
    loc.loadFromResourcePackManager(packs, I18n.mPackReservedKeys)
    I18n.mLanguages.add loc

proc loadLanguageKeywordsFromPack(T: typedesc[I18n], manifest: PackManifest, access: PackAccessStrategy) {.impl: "i18n_loadLanguageKeywordsFromPack".} =
  var root = jsonNull()
  var text = ""
  if access.getAsset(languagesFile, text) and jsonParse(text, root, true):
    var codes: seq[string]
    I18n.findAvailableLanguages(root, codes)
    for code in codes:
      let locale = I18n.getPackKeywordLocale(code)
      locale.loadFromPack(I18n.generatePackKeyPrefix(manifest), access, I18n.mPackReservedKeys)

proc getPackKeywordLocale(T: typedesc[I18n], code: string): Localization {.impl: "i18n_getPackKeywordLocale".} =
  for l in I18n.mPackKeywordLanguages:
    if l.getFullLanguageCode() == code:
      return l
  result = newLocalization(code)
  I18n.mPackKeywordLanguages.add result

proc appendAdditionalTranslations(T: typedesc[I18n], translations: HashMap[string, string], prefix: string) {.impl: "i18n_appendAdditionalTranslations".} =
  for code, text in translations.pairs:
    let found = I18n.findLocaleFor(code)
    if found == nil or found != I18n.mLanguages[0]:
      let backup = I18n.getAdditionalTranslationsBackupLocale(code, true)
      backup.appendTranslations(text, @[], @[], prefix)
      if found != nil:
        found.appendTranslations(backup)
    else:
      found.appendTranslations(text, @[], @[], prefix)

proc findLocaleFor(T: typedesc[I18n], code: string): Localization {.impl: "i18n_findLocaleFor".} =
  let wanted = I18n.getLocaleCodeFor2(code)
  for l in I18n.mLanguages:
    if l.getFullLanguageCode() == wanted:
      return l
  nil

proc getAdditionalTranslationsBackupLocale(T: typedesc[I18n], code: string, create: bool): Localization {.impl: "i18n_getAdditionalTranslationsBackupLocale".} =
  for backup in I18n.mAdditionalTranslationsBackup:
    if backup.getFullLanguageCode() == code:
      return backup
  if create:
    result = newLocalization(code)
    I18n.mAdditionalTranslationsBackup.add result

proc appendLanguageStrings(T: typedesc[I18n], access: PackAccessStrategy) {.impl: "i18n_appendLanguageStrings".} =
  for language in I18n.mLanguages:
    let code = language.getFullLanguageCode()
    var text = ""
    if access.getAsset("texts/" & code & ".lang", text):
      var target = I18n.findLocaleFor(code)
      if target == nil:
        target = I18n.mLanguages[0]
      target.appendTranslations(text, I18n.mPackReservedKeys, @[], "")

proc getLocaleFor(T: typedesc[I18n], code: string): Localization {.impl: "i18n_getLocaleFor".} =
  result = I18n.findLocaleFor(code)
  if result == nil:
    result = I18n.mLanguages[0]

proc setLanguageSupportsHypenSplitting(T: typedesc[I18n], language: Localization) {.impl: "i18n_setLanguageSupportsHypenSplitting".} =
  let code = language.getFullLanguageCode()
  I18n.mLanguageSupportsHypenSplitting = not (code == "ja_JP" or code == "ko_KR" or code == "zh_CN" or code == "zh_TW")

proc chooseLanguage(T: typedesc[I18n], code: string) {.impl: "i18n_chooseLanguageV2".} =
  let found = I18n.findLocaleFor(code)
  if found != nil:
    I18n.chooseLanguage(found)
    return
  if I18n.mResourcePackManager == nil:
    return
  let chosen = I18n.getLocaleCodeFor2(code)
  let fallback = if I18n.mLanguages.len > 0: I18n.mLanguages[0] else: nil
  let loc = newLocalization(chosen, fallback)
  loc.loadFromResourcePackManager(I18n.mResourcePackManager, I18n.mPackReservedKeys)
  for backup in I18n.mAdditionalTranslationsBackup:
    if backup.getFullLanguageCode() == chosen:
      if backup != nil:
        loc.appendTranslations(backup)
      break
  if I18n.mLanguages.len < 2:
    I18n.mLanguages.add loc
  else:
    I18n.mLanguages[1] = loc
  I18n.chooseLanguage(I18n.mLanguages[^1])
  if I18n.mSkinRepository != nil:
    I18n.mSkinRepository.refreshPremiumSkinPacks()

proc getSupportedLanguageCodes(T: typedesc[I18n]): seq[string] {.impl: "i18n_getSupportedLanguageCodes".} =
  I18n.mLanguageCodes

proc getLanguageName(T: typedesc[I18n], code: string): string {.impl: "i18n_getLanguageName".} =
  let p = I18n.mLanguageNames.getPtr(code)
  if p == nil: "" else: p[]

proc getLocaleFor2(T: typedesc[I18n], code: string): Localization {.impl: "i18n_getLocaleFor2".} =
  result = I18n.findLocaleFor(code)
  if result == nil:
    result = I18n.mLanguages[0]

proc getLocaleCodeFor2(T: typedesc[I18n], code: string): string {.impl: "i18n_getLocaleCodeFor2".} =
  let at = I18n.mLanguageCodes.find(code)
  if at >= 0:
    return I18n.mLanguageCodes[at]
  let part = I18n.mLanguageCodes.find(Localization.getLanguageCode(code))
  if part >= 0:
    return I18n.mLanguageCodes[part]
  I18n.mLanguageCodes[0]

proc get(T: typedesc[I18n], key: string, params: seq[string]): string {.impl: "i18n_get".} =
  if I18n.mCurrentLanguage != nil:
    var text = ""
    if I18n.mCurrentLanguage.get(key, text, params):
      return text
  key

proc get(T: typedesc[I18n], key: string): string {.impl: "i18n_getV2".} =
  var params: seq[string]
  I18n.getFormatParmas(key, params)
  I18n.get(key, params)

proc getFormatParmas(T: typedesc[I18n], key: string, dest: var seq[string]) {.impl: "i18n_getFormatParmas".} =
  let p = I18n.mFormatDictionary.getPtr(key)
  if p != nil:
    dest = p[]

proc getPackKeywordValue(T: typedesc[I18n], manifest: PackManifest, key: string): string {.impl: "i18n_getPackKeywordValue".} =
  result = key
  if I18n.mCurrentPackMetaLanguage == nil:
    return
  let fullKey = I18n.generatePackKeyPrefix(manifest) & key
  if I18n.mCurrentPackMetaLanguage.getStringIdExists(fullKey):
    discard I18n.mCurrentPackMetaLanguage.get(fullKey, result, @[])
  elif I18n.mPackKeywordLanguages[0].getStringIdExists(fullKey):
    discard I18n.mPackKeywordLanguages[0].get(fullKey, result, @[])

proc hasPackKeyEntry(T: typedesc[I18n], manifest: PackManifest, key: string): bool {.impl: "i18n_hasPackKeyEntry".} =
  if I18n.mCurrentPackMetaLanguage == nil:
    return false
  let fullKey = I18n.generatePackKeyPrefix(manifest) & key
  I18n.mCurrentPackMetaLanguage.getStringIdExists(fullKey) or
    I18n.mPackKeywordLanguages[0].getStringIdExists(fullKey)

proc getCurrentLanguage(T: typedesc[I18n]): Localization {.impl: "i18n_getCurrentLanguage".} =
  I18n.mCurrentLanguage

proc languageSupportsHypenSplitting(T: typedesc[I18n]): bool {.impl: "i18n_languageSupportsHypenSplitting".} =
  I18n.mLanguageSupportsHypenSplitting

proc getLocalizedAssetFileWithFallback(T: typedesc[I18n], path: string, extension: string): string {.impl: "i18n_getLocalizedAssetFileWithFallback".} =
  var file = path & I18n.mCurrentLanguage.getFullLanguageCode() & extension
  result = AppPlatform.singleton().readAssetFile(AppPlatform.singleton().getAssetFileFullPath(file))
  if result.len == 0:
    file = path & "en_US" & extension
    result = AppPlatform.singleton().readAssetFile(AppPlatform.singleton().getAssetFileFullPath(file))
  Util.normalizeLineEndings(result)

proc addFormatToDictionary(T: typedesc[I18n], key: string, params: seq[string]) {.impl: "i18n_addFormatToDictionary".} =
  I18n.mFormatDictionary[key] = params

proc getKeyExists(T: typedesc[I18n], key: string): bool {.impl: "i18n_getKeyExists".} =
  I18n.mLanguages[0].getStringIdExists(key)

proc isPackKeyword(T: typedesc[I18n], key: string): bool {.impl: "i18n_isPackKeyword".} =
  key in I18n.mPackReservedKeys
