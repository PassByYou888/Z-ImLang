param(
  [string]$DemoDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'demos\lazarus\_343_ImLangWorkbench')
)
# Generates ImLangWorkbenchData.pas from data\examples\*.ims and data\docs\*.txt
# so the Workbench executable embeds all examples and learning documents.
$ErrorActionPreference = 'Stop'
$DemoDir = (Resolve-Path -LiteralPath $DemoDir).Path
$base = Join-Path $DemoDir 'data'
function PStr([string]$s) {
  $s = $s.Replace("`r`n", "`n").Replace("`r", "`n")
  $lines = $s.Split("`n")
  $parts = @()
  foreach ($l in $lines) { $parts += "'" + $l.Replace("'", "''") + "'" }
  return ($parts -join ' + #10 + ')
}
$ex = Get-ChildItem (Join-Path $base 'examples') -Filter '*.ims' | Sort-Object Name
$dc = Get-ChildItem (Join-Path $base 'docs') -Filter '*.txt' | Sort-Object Name
if ($ex.Count -eq 0 -or $dc.Count -eq 0) { throw 'examples or docs folder is empty' }
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('unit ImLangWorkbenchData;')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('{ Auto-generated from data/examples/*.ims and data/docs/*.txt.')
[void]$sb.AppendLine('  Embedded so the Workbench is a single self-contained executable.')
[void]$sb.AppendLine('  Regenerate with tools/build_workbench_data.ps1 after editing the text files. }')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('interface')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('type')
[void]$sb.AppendLine('  TWbTextItem = record')
[void]$sb.AppendLine('    Title: string;')
[void]$sb.AppendLine('    Body: string;')
[void]$sb.AppendLine('  end;')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('const')
[void]$sb.AppendLine("  WbExamples: array [0 .. $($ex.Count-1)] of TWbTextItem = (")
for ($i = 0; $i -lt $ex.Count; $i++) {
  $title = [IO.Path]::GetFileNameWithoutExtension($ex[$i].Name) -replace '^\d+_', ''
  $body = [IO.File]::ReadAllText($ex[$i].FullName)
  $end = if ($i -eq $ex.Count - 1) { '' } else { ',' }
  [void]$sb.AppendLine("    (Title: '" + $title.Replace("'", "''") + "'; Body: " + (PStr $body) + ")" + $end)
}
[void]$sb.AppendLine('  );')
[void]$sb.AppendLine('')
[void]$sb.AppendLine("  WbDocs: array [0 .. $($dc.Count-1)] of TWbTextItem = (")
for ($i = 0; $i -lt $dc.Count; $i++) {
  $title = [IO.Path]::GetFileNameWithoutExtension($dc[$i].Name) -replace '^\d+_', ''
  $body = [IO.File]::ReadAllText($dc[$i].FullName)
  $end = if ($i -eq $dc.Count - 1) { '' } else { ',' }
  [void]$sb.AppendLine("    (Title: '" + $title.Replace("'", "''") + "'; Body: " + (PStr $body) + ")" + $end)
}
[void]$sb.AppendLine('  );')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('function WbFindDoc(const Title: string): string;')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('implementation')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('function WbFindDoc(const Title: string): string;')
[void]$sb.AppendLine('var')
[void]$sb.AppendLine('  I: Integer;')
[void]$sb.AppendLine('begin')
[void]$sb.AppendLine("  Result := '';")
[void]$sb.AppendLine('  for I := 0 to High(WbDocs) do')
[void]$sb.AppendLine('    if WbDocs[I].Title = Title then')
[void]$sb.AppendLine('      begin')
[void]$sb.AppendLine('        Result := WbDocs[I].Body;')
[void]$sb.AppendLine('        Exit;')
[void]$sb.AppendLine('      end;')
[void]$sb.AppendLine('end;')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('end.')
$out = Join-Path $DemoDir 'ImLangWorkbenchData.pas'
[IO.File]::WriteAllText($out, $sb.ToString(), (New-Object Text.UTF8Encoding($false)))
Write-Output ('WROTE ' + $out + ' examples=' + $ex.Count + ' docs=' + $dc.Count)