param(
    [Parameter(Mandatory)]
    [string]$SourceDir
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$translationRevision = 'd86c7af921f3a391e49028c7a364fc8d49be816d'
$translationPath = Join-Path $SourceDir 'data/strings/zh_Hans.ini'
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/aseprite/strings/$translationRevision/zh_Hans.ini" -OutFile $translationPath
if (-not (Select-String -LiteralPath $translationPath -Pattern '^display_name\s*=' -Quiet)) {
    throw 'Invalid Simplified Chinese translation'
}

$prefsPath = Join-Path $SourceDir 'data/pref.xml'
$prefs = [xml](Get-Content -LiteralPath $prefsPath -Raw)
$language = $prefs.SelectSingleNode('//section[@id="general"]/option[@id="language"]')
if (-not $language) { throw 'Upstream language preference was not found' }
$language.SetAttribute('default', '"zh_Hans"')
$prefs.Save((Resolve-Path -LiteralPath $prefsPath).Path)

# Bundle a font so the Chinese interface works without optional Windows language fonts.
$fontRevision = '523d033d6cb47f4a80c58a35753646f5c3608a78'
$fontRepo = "https://raw.githubusercontent.com/notofonts/noto-cjk/$fontRevision"
$fontDir = Join-Path $SourceDir 'data/fonts'
$fontFile = 'NotoSansCJKsc-Regular.otf'
Invoke-WebRequest -Uri "$fontRepo/Sans/OTF/SimplifiedChinese/$fontFile" -OutFile (Join-Path $fontDir $fontFile)
Invoke-WebRequest -Uri "$fontRepo/LICENSE" -OutFile (Join-Path $fontDir 'NotoSansCJK-LICENSE.txt')

$fontsPath = Join-Path $fontDir 'fonts.xml'
$fonts = [xml](Get-Content -LiteralPath $fontsPath -Raw)
$unicodeFont = $fonts.SelectSingleNode('/fonts/font[@name="Unicode"]')
$existingFallback = $unicodeFont.SelectSingleNode('fallback')
$chineseFont = $fonts.CreateElement('font')
$chineseFont.SetAttribute('name', 'Noto Sans CJK SC')
$chineseFont.SetAttribute('type', 'truetype')
$chineseFont.SetAttribute('file', $fontFile)
$null = $chineseFont.AppendChild($existingFallback.CloneNode($true))
$null = $unicodeFont.ParentNode.InsertBefore($chineseFont, $unicodeFont)
$existingFallback.SetAttribute('font', 'Noto Sans CJK SC')
$fonts.Save((Resolve-Path -LiteralPath $fontsPath).Path)
