#!/usr/bin/env python3
"""Stage OpenAttributeGraph under the names of Apple's AttributeGraph.framework.

Applications bind AG* C and C++ names and the Swift module AttributeGraph, while the sources keep their OAG names so that
upstream merges stay easy. OpenAttributeGraphShims is not staged: it is compiled as it is, with
OPENATTRIBUTEGRAPH_ATTRIBUTEGRAPH, which is its adapter for a module named AttributeGraph. The Clang module
OpenAttributeGraphCxx keeps its name, which is in no symbol (Swift mangles imported C types as __C).
"""
import os, re, shutil, sys

if len(sys.argv) != 3:
    sys.exit(f'usage: {sys.argv[0]} <OpenAttributeGraph/Sources> <staging dir>')
SRC, DST = sys.argv[1], sys.argv[2]
SKIP = {'OpenAttributeGraphShims', 'OpenAttributeGraphDanceUIGraphShims'}
RULES = [
    (re.compile(r'OpenAttributeGraph(?!Cxx|Shims|DanceUIGraph)'), 'AttributeGraph'),
    (re.compile(r'(?<![A-Za-z])OAG'), 'AG'),
]
# PROAGRAM is the spelling of the version string.
LEFTOVER = re.compile(r'\w*(?<!PR)OAG\w*')
# Comments and strings are no declarations, so what they mention cannot collide.
NOT_CODE = re.compile(r'//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\\n])*"', re.S)


def rename(text):
    for pattern, replacement in RULES:
        text = pattern.sub(replacement, text)
    return text


if not os.path.isdir(SRC):
    sys.exit(f'{SRC}: no such directory')
entries = []
for root, dirs, names in os.walk(SRC):
    if root == SRC:
        dirs[:] = [d for d in dirs if d not in SKIP]
    dirs.sort()
    links = [d for d in dirs if os.path.islink(os.path.join(root, d))]
    entries += [os.path.join(root, n) for n in sorted(names + links)]

texts, identifiers, staged = {}, set(), {}
for source in entries:
    relative = os.path.relpath(source, SRC)
    target = rename(relative)
    if target in staged:
        sys.exit(f'{relative} and {staged[target]} would both be staged as {target}')
    staged[target] = relative
    if not os.path.islink(source):
        with open(source, encoding='utf-8', newline='') as f:
            texts[relative] = f.read()
        identifiers.update(re.findall(r'[A-Za-z_]\w*', NOT_CODE.sub(' ', texts[relative])))
for name in sorted(identifiers):
    if rename(name) != name and rename(name) in identifiers:
        sys.exit(f'cannot rename {name}: the sources already have {rename(name)}')

if os.path.exists(DST):
    shutil.rmtree(DST)
for target, relative in staged.items():
    destination = os.path.join(DST, target)
    os.makedirs(os.path.dirname(destination), exist_ok=True)
    if relative not in texts:
        os.symlink(rename(os.readlink(os.path.join(SRC, relative))), destination)
        continue
    text = rename(texts[relative])
    left = LEFTOVER.search(target + '\n' + text)
    if left:
        sys.exit(f'{relative}: no rule renames {left.group()}')
    with open(destination, 'w', encoding='utf-8', newline='') as f:
        f.write(text)
print(f'staged {len(staged)} files as AttributeGraph -> {DST}')
