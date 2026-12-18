#!/usr/bin/env python3
"""Fails when an image imports a name that no library of the build defines, except the allowed ones.

usage: check-undefined.py [--arch=<arch>] <llvm-nm> <allow list> <image> <directory>...

The image is linked flat with -undefined suppress, so the linker accepts any missing name. The names it imports are
`nm -u`; the names that are defined are those exported by every Mach-O dylib below the directories (the build tree and the
Swift runtime). Prints what is missing and exits 1, or exits 0. With --arch only that slice of the (fat) image and of the
libraries is read, so a name has to be defined for the slice that imports it; a library without the slice defines nothing."""
import os, struct, subprocess, sys

args = sys.argv[1:]
arch = None
if args and args[0].startswith('--arch='):
    arch = args.pop(0)[len('--arch='):]
nm, allow_file, image = args[0:3]
roots = args[3:]
MAGICS = {0xfeedfacf, 0xcffaedfe, 0xcafebabe, 0xbebafeca}

def names(*args, strict=True):
    if arch:
        args = (*args, f'--arch={arch}')
    run = subprocess.run([nm, *args], capture_output=True, text=True)
    if run.returncode != 0 and not strict:
        return set()           # a library nm cannot read defines nothing for this check
    if run.returncode != 0:
        # An nm that fails would read as "nothing imported": the check must not pass then.
        sys.exit(f'error: {nm} {" ".join(args)} failed ({run.returncode}): {run.stderr.strip()[:300]}')
    out = run.stdout
    # A fat file's slices are headed "<file> (for architecture <arch>):"; that line names nothing.
    return {line.split()[-1] for line in out.splitlines() if line.strip() and not line.endswith(':')}

objdump = os.path.join(os.path.dirname(nm), 'llvm-objdump')

def reexports(path):
    # nm -gU does not list a name that a dylib re-exports from another library (libsystem_c's _memcpy is libsystem_platform's
    # __platform_memmove); the export trie does.
    slice_args = [f'--arch-name={arch}'] if arch else []
    out = subprocess.run([objdump, '--macho', '--exports-trie', *slice_args, path], capture_output=True, text=True).stdout
    return {line.split()[1] for line in out.splitlines() if line.startswith('[re-export] ')}

allowed = set()
for line in open(allow_file):
    line = line.strip()
    if line and not line.startswith('#'):
        allowed.add(line)

imported = names('-u', image)
if not imported:
    sys.exit(f'error: {image} imports nothing, which is not true of a framework: is it the right file?')
defined = set()
seen = set()
for root in roots:
    for dirpath, dirnames, files in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in ('CMakeFiles', 'swift-objects', 'openswiftui-objects') and not d.endswith('.dSYM')]
        for f in files:
            path = os.path.join(dirpath, f)
            if f.endswith(('.o', '.a', '.d', '.swiftmodule', '.json', '.txt', '.cmake', '.h', '.c', '.m', '.swift')) or os.path.islink(path):
                continue
            real = os.path.realpath(path)
            # The build runs other steps while this one scans its tree: a step's temporary file (an ad-hoc signing copy,
            # say) can be gone by the time it is looked at, and then it is not a library of the build either.
            try:
                if real in seen or real == os.path.realpath(image) or os.path.getsize(real) < 4096:
                    continue
                with open(real, 'rb') as fh:
                    head = fh.read(4)
            except FileNotFoundError:
                continue
            if len(head) < 4 or struct.unpack('>I', head)[0] not in MAGICS:
                continue
            seen.add(real)
            defined |= names('-gU', '--defined-only', real, strict=False) | reexports(real)

missing = sorted(imported - defined)
unexpected = [n for n in missing if n not in allowed]
resolved = sorted(n for n in allowed if n in defined or n not in imported)
for n in resolved:
    print(f'error: {n} is on the allow list but is defined (or no longer imported): remove it from undefined-allowlist.txt')
if resolved:
    sys.exit(1)
if unexpected:
    print(f'error: {os.path.basename(image)} imports {len(unexpected)} name(s) that nothing defines:')
    for n in unexpected[:40]:
        print('  ', n)
    sys.exit(1)
print(f'ok{" (" + arch + ")" if arch else ""}: {len(imported)} imported names, {len(missing)} undefined, all of them on the allow list ({len(seen)} libraries read)')
