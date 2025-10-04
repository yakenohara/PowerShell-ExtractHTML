# <CAUTION!>
# このファイルは UTF-8 (BOM 付き) で保存すること。
# </CAUTION!>

<#
    .SYNOPSIS
    HTML 文字内の指定属性を抽出する

    .PARAMETER AttrName
    抽出対象の属性名を指定します

    .DESCRIPTION
    クリップボード内に保存された文字列を HTML 文字列としてパースし、指定された属性値を抽出してクリップボードに上書きします。
    指定された属性値が見つからなかった場合は、アクションしません。
#>
Param(
    [Parameter(Mandatory=$true)]
    [System.String]$AttrName
)

$str_wraptag = 'div'

try{
    # DLL をロード
    Add-Type -Path 'HtmlAgilityPack.1.12.3\lib\net45\HtmlAgilityPack.dll'

    # クリップボードからテキストを取得
    $clipText = "<$str_wraptag>`r`n$(Get-Clipboard -Format Text)`r`n</$str_wraptag>" #note トップ階層に複数のノードが存在する場合のため、強制的にラップ

}catch{ # DLL エラー発生の場合 -> DLL 読み込みエラー or クリップボード文字列取得失敗
    
    Write-Error $_ # エラー内容をそのまま表示

    $parent = Get-CimInstance Win32_Process -Filter "ProcessId = $PID" |
        ForEach-Object {
            Get-CimInstance Win32_Process -Filter "ProcessId = $($_.ParentProcessId)"
        }
    if ($parent.Name -eq 'cmd.exe') { # バッチから起動された場合
        exit 1

    } else { # 直接 or 別のプロセスから起動された場合
        Read-Host "Press Enter key to continue..."
        return
    }
}

# HtmlDocument オブジェクトを作成して HTML をロード
$doc = New-Object HtmlAgilityPack.HtmlDocument
$doc.LoadHtml($clipText)

# 変換結果格納用Array
$convertedLines = New-Object System.Collections.Generic.List[System.String]

# 再帰的にノードを巡回する関数
function Traverse-Nodes($node, $depth=0) {

    $href = $node.GetAttributeValue($AttrName, '')

    if ($href -ne ''){
        $indent = "  " * $depth
        Write-Output "$indent$href"
        $convertedLines.Add($href)
    }

    foreach ($child in $node.ChildNodes) {
        Traverse-Nodes $child ($depth+1)
    }
}

# documentNode から巡回開始
foreach ($child in $doc.DocumentNode.SelectSingleNode("/$str_wraptag").ChildNodes) {
    Traverse-Nodes $child
}

if ($convertedLines.Count -ne 0){ # 抽出結果が 0 件の場合
    $convertedText = $convertedLines -join "`r`n" # 改行コードを CRLF で、連結
    
    #変換結果をクリップボードに保存
    Set-Clipboard $convertedText
    
}
