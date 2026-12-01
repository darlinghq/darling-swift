#!/usr/bin/env python3
"""Checks that every patch of a project is applied to a fetched tree, and that it changes something.

usage: openswiftui_patch_check.py <patches directory> <fetched tree>

For each file a patch touches: a new file must exist and must not be in the pinned commit; for a changed file, every line
the patch adds must be in the tree's file (unless a later patch of the project changes that file), and the file must differ from the pinned commit's version (`git show HEAD:<file>`; the fetched tree is a checkout of the pin
with the patches applied on top). A patch that is missing from the
tree, or already contained in the pin, fails. Exits 1 on any failure."""
import glob, os, re, subprocess, sys

patches, tree = sys.argv[1:3]
failures = 0

def pinned(path):
    r = subprocess.run(['git', '-C', tree, 'show', f'HEAD:{path}'], capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else None

def touched(patch):
    text = open(patch, encoding='utf-8').read()
    return set(re.findall(r'^diff --git a/\S+ b/(\S+)', text, flags=re.M))

patch_files = sorted(glob.glob(os.path.join(patches, '*.patch')))
for number, patch in enumerate(patch_files):
    name = os.path.basename(patch)
    text = open(patch, encoding='utf-8').read()
    # A later patch may change what this one added; its lines are then not all in the tree any more.
    later = set().union(*(touched(other) for other in patch_files[number + 1:])) if number + 1 < len(patch_files) else set()
    blocks = re.split(r'^diff --git ', text, flags=re.M)[1:]
    if not blocks:
        print(f'FAIL: {name} has no diff'); failures += 1; continue
    for block in blocks:
        path = re.match(r'a/\S+ b/(\S+)', block).group(1)
        added = [l[1:] for l in block.split('\n') if l.startswith('+') and not l.startswith('+++') and l[1:].strip()]
        full = os.path.join(tree, path)
        if not os.path.isfile(full):
            print(f'FAIL: {name}: {path} is not in the tree'); failures += 1; continue
        current = open(full, encoding='utf-8', errors='replace').read()
        before = pinned(path)
        if before is None:
            ok = True            # a new file: absent from the pin, present now
        else:
            ok = current != before and (path in later or all(l in current for l in added))
        if not ok:
            print(f'FAIL: {name}: {path} is not changed by the patch'); failures += 1
    print(f'ok: {name}')
sys.exit(1 if failures else 0)
