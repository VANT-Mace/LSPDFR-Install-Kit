#!/bin/bash
# Builds "LSPDFR Setup Kit.exe" and the release zip. Needs git, mono-mcs and python3 with Pillow.
# It compiles against the .NET Framework 4.8 reference files, not the ones Mono runs on. Mono has extra
# methods that do not exist on Windows, so an exe built against those can crash there.
set -e
cd "$(dirname "$0")/.."
v=$(tr -d '\r\n ' < files/version.txt)
t=$(mktemp -d)
ref=${NET48_REF:-$HOME/.cache/net48-ref}
if [ ! -f "$ref/v4.8/mscorlib.dll" ]; then
  git clone -q --depth 1 --filter=blob:none --sparse https://github.com/mono/reference-assemblies "$ref"
  git -C "$ref" sparse-checkout set v4.8
fi
r=$ref/v4.8
sed -i "s/AssemblyVersion(\"[0-9.]*\")/AssemblyVersion(\"$v.0\")/" files/Window.cs
python3 dev/make-resources.py "$v" "$t/kit.res"
mcs -nostdlib -noconfig -langversion:5 -target:winexe -platform:anycpu -optimize+ -win32res:"$t/kit.res" -out:"LSPDFR Setup Kit.exe" \
  -r:"$r/mscorlib.dll,$r/System.dll,$r/System.Core.dll,$r/System.Drawing.dll,$r/System.Windows.Forms.dll" files/Window.cs files/Controls.cs files/Wizard.cs
# The scripts compile their own C# on the user's PC with the old C# 5 compiler, so check that code the same way
python3 - "$t" files/*.ps1 <<'PY'
import re, sys
n = 0
for f in sys.argv[2:]:
    for c in re.findall(r"Add-Type -TypeDefinition @'\r?\n(.*?)\r?\n'@", open(f, encoding='utf-8', newline='').read(), re.S):
        n += 1; open(f'{sys.argv[1]}/inline{n}.cs', 'w').write(c)
PY
for c in "$t"/inline*.cs; do mcs -nostdlib -noconfig -langversion:5 -target:library -out:"$c.dll" -r:"$r/mscorlib.dll,$r/System.dll" "$c"; done
out=${1:-$t}/LSPDFR-Setup-Kit.zip; rm -f "$out"
mkdir "$t/LSPDFR-Setup-Kit"
git ls-files --cached --others --exclude-standard | grep -vE '^(dev/|CLAUDE\.md|\.git)' | while read -r f; do mkdir -p "$t/LSPDFR-Setup-Kit/$(dirname "$f")"; cp "$f" "$t/LSPDFR-Setup-Kit/$f"; done
(cd "$t" && python3 -c "import shutil,sys;shutil.make_archive(sys.argv[1][:-4],'zip','.','LSPDFR-Setup-Kit')" "$out")
echo "Built $v: $out"
