# Opens the LSPDFR Setup Kit window.
try {
    Add-Type -Path (Join-Path $PSScriptRoot 'Window.cs'), (Join-Path $PSScriptRoot 'Controls.cs'), (Join-Path $PSScriptRoot 'Wizard.cs') -ReferencedAssemblies System, System.Core, System.Drawing, System.Windows.Forms
    [LspdfrKit.App]::Run((Split-Path $PSScriptRoot -Parent))
} catch {
    Add-Type -AssemblyName System.Windows.Forms
    [void][Windows.Forms.MessageBox]::Show("The window could not open. Use Text menu.bat in the files folder instead.`n`n$($_.Exception.Message)", 'LSPDFR Setup Kit')
}
