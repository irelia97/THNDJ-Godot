# Bake only the lettering used by the in-world shop flags and wooden signs.
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
$face=[Windows.Media.Typeface]::new("KaiTi")
$culture=[Globalization.CultureInfo]::InvariantCulture
$letters=@{}
foreach($key in "酒武药杂妹红辉夜白玉楼吉原旧都有顶天守矢神社地灵殿文新闻寺子屋永远亭花映塚星莲船".ToCharArray()){
 $label=[Windows.Media.FormattedText]::new([string]$key,$culture,[Windows.FlowDirection]::LeftToRight,$face,12,[Windows.Media.Brushes]::Black,1.0)
 $letters[[string]$key]=$label.BuildGeometry([Windows.Point]::new(0,0)).GetOutlinedPathGeometry().ToString($culture) -replace '^F[01]\s*',''
}
[IO.File]::WriteAllText("$PSScriptRoot/sign_type.json",($letters|ConvertTo-Json -Compress))
