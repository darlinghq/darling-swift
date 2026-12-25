#!/usr/bin/env python3
"""Stage OpenSwiftUI's two Swift targets as SwiftUICore and SwiftUI.

Apple ships SwiftUICore.framework and SwiftUI.framework (which re-exports
SwiftUICore) as two modules sharing the ABI module name `SwiftUI`, so both
targets stay separate and keep their `SwiftUICore` import boundary.
"""
import os, re, shutil, sys

if len(sys.argv) != 3:
    sys.exit(f'usage: {sys.argv[0]} <OpenSwiftUI/Sources> <staging dir>')
SRC, DST = sys.argv[1], sys.argv[2]
# Rewrite imports of OpenSwiftUICore (including scoped/kind imports) to SwiftUICore,
# preserving any attributes (e.g. @_exported, @_spi(...), @preconcurrency, @testable) and access-level modifiers.
IMPORT = re.compile(r'^(\s*(?:@[\w]+(?:\([^)]*\))?\s+)*(?:(?:package|public|internal|fileprivate|private)\s+)?import\s+(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?)OpenSwiftUICore\b')
# Drop only same-target self-aliases (e.g. `typealias Foo = OpenSwiftUICore.Foo` inside
# OpenSwiftUICore); cross-target aliases like `UniqueID = OpenSwiftUICore.UniqueID` stay.
SELF_ALIAS = re.compile(r'^\s*(?:(?:package|public|internal|fileprivate|private)\s+)?typealias\s+(\w+)\s*=\s*(OpenSwiftUICore|OpenSwiftUI)\.\1(?:\s*//.*)?\s*$')
# Rewrite module-qualified references to the ABI module names (`SwiftUICore.` before `SwiftUI.`).
# Intentionally also rewrites "OpenSwiftUI.*" string literals (e.g. AttributedStringKey.name) to "SwiftUI.*".
QUAL_CORE = re.compile(r'(?<![\w.])OpenSwiftUICore\.(?=\w)')
QUAL_UI = re.compile(r'(?<![\w.])OpenSwiftUI\.(?=\w)')
# SwiftUI is neither built after Darling's Accessibility module nor linked to it. canImport would turn on the code that
# needs both as soon as that module, or only a module map for its headers, is found, so it stays off here.
ACCESSIBILITY = re.compile(r'^(\s*#if\s+)canImport\(Accessibility\)\s*$')
ANY_ACCESSIBILITY = re.compile(r'^\s*#(?:if|elseif)\b.*\bcanImport\s*\(\s*Accessibility\b')
ATTR_ONLY_LINE = re.compile(r'^(@[\w]+(?:\([^)]*\))?(?:\s+@[\w]+(?:\([^)]*\))?)*)\s*(?://.*)?$')
SPI_FOR_OSUI = re.compile(r'@_spi\s*\(\s*ForOpenSwiftUIOnly\s*\)')


def has_preceding_spi_attr(prev_lines):
    for prev in reversed(prev_lines):
        stripped = prev.strip()
        if not stripped or stripped.startswith('//'):
            continue
        m = ATTR_ONLY_LINE.match(stripped)
        if not m:
            return False
        if SPI_FOR_OSUI.search(m.group(1)):
            return True
    return False

if os.path.exists(DST):
    shutil.rmtree(DST)
rewritten_imports = requalified = files = renamed = dropped = disabled = 0
# swiftc rejects two sources with the same file name in one module. Check per target so
# OpenSwiftUICore and OpenSwiftUI each stay collision-free without renaming across targets.
for target in ('OpenSwiftUICore', 'OpenSwiftUI'):
    seen = set()
    for root, dirs, names in os.walk(os.path.join(SRC, target)):
        dirs.sort()
        for n in sorted(names):
            s = os.path.join(root, n)
            d = os.path.join(DST, os.path.relpath(s, SRC))
            os.makedirs(os.path.dirname(d), exist_ok=True)
            if not n.endswith('.swift'):
                shutil.copy2(s, d); continue
            files += 1
            if n in seen:
                d = os.path.join(os.path.dirname(d), f'{n[:-6]}+{target}.swift')
                renamed += 1
            if os.path.basename(d) in seen:
                sys.exit(f'{s}: another file was already staged under the name {os.path.basename(d)}')
            seen.add(os.path.basename(d))
            out = []
            text = open(s).read().split('\n')
            if text and text[-1] == '':
                text.pop()
            rel = os.path.relpath(s, SRC).replace(os.sep, '/')
            is_offscreen = rel == 'OpenSwiftUICore/Render/DisplayList/DisplayList.Offscreen.swift'
            is_image_renderer = rel == 'OpenSwiftUI/Render/DisplayList/ImageRenderer.swift'
            for line in text:
                alias_match = SELF_ALIAS.match(line)
                if alias_match and alias_match.group(2) == target:
                    dropped += 1
                    continue
                # Bridge pinned OpenSwiftUI commits whose package drawOffscreen() relied on SwiftUI's @_exported CoreGraphics.
                if is_offscreen and line == 'import CoreGraphics':
                    line = 'package import CoreGraphics'
                # Bridge pinned OpenSwiftUI commits where ImageRenderer calls GraphHost's package methods without importing its SPI.
                if is_image_renderer and line == 'public import OpenSwiftUICore' and not has_preceding_spi_attr(out):
                    line = '@_spi(ForOpenSwiftUIOnly) public import OpenSwiftUICore'
                line, count = IMPORT.subn(r'\1SwiftUICore', line)
                rewritten_imports += count
                line, count = ACCESSIBILITY.subn(r'\1false', line)
                disabled += count
                if ANY_ACCESSIBILITY.match(line):
                    sys.exit(f'{s}: cannot turn off this condition: {line.strip()}')
                line, count = QUAL_CORE.subn('SwiftUICore.', line)
                requalified += count
                line, count = QUAL_UI.subn('SwiftUI.', line)
                requalified += count
                out.append(line)
            open(d, 'w').write('\n'.join(out) + '\n')
print(f'staged {files} swift files, rewrote {rewritten_imports} OpenSwiftUICore imports, requalified {requalified} module-qualified references, renamed {renamed} duplicate file names, dropped {dropped} self-aliases, turned off {disabled} Accessibility conditions -> {DST}')
