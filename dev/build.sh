#!/bin/bash
# Builds "LSPDFR Setup Kit.exe" and the release zip. Needs mono-mcs and python3 with Pillow.
set -e
cd "$(dirname "$0")/.."
v=$(tr -d '\r\n ' < files/version.txt)
t=$(mktemp -d)
sed -i "s/AssemblyVersion(\"[0-9.]*\")/AssemblyVersion(\"$v.0\")/" files/Window.cs
python3 dev/make-resources.py "$v" "$t/kit.res"
mcs -target:winexe -platform:anycpu -optimize+ -win32res:"$t/kit.res" -out:"LSPDFR Setup Kit.exe" -r:System.dll,System.Core.dll,System.Drawing.dll,System.Windows.Forms.dll files/Window.cs files/Controls.cs files/Wizard.cs
out=${1:-$t}/LSPDFR-Setup-Kit.zip; rm -f "$out"
mkdir "$t/LSPDFR-Setup-Kit"
git ls-files --cached --others --exclude-standard | grep -vE '^(dev/|CLAUDE\.md|\.git)' | while read -r f; do mkdir -p "$t/LSPDFR-Setup-Kit/$(dirname "$f")"; cp "$f" "$t/LSPDFR-Setup-Kit/$f"; done
(cd "$t" && python3 -c "import shutil,sys;shutil.make_archive(sys.argv[1][:-4],'zip','.','LSPDFR-Setup-Kit')" "$out")
echo "Built $v: $out"
