# RelevanceKit

`RelevanceKit.framework` for Darling: `RelevantContext` and the Objective-C classes behind it. Written from the module
interface and `.tbd` of the macOS SDK, Apple's public documentation and the export names of the macOS library. No Apple
binary or private source was read. The interface is not copied into this repository.

## What is here

- `RelevantContext.swift`: the struct and its nested types. The SDK's interface lists the public API (dates and date
  kinds, a `CLRegion`, inferred locations, sleep, fitness and headphones conditions). The `.tbd` exports more names than
  the interface declares: priorities, groups, home and solar conditions, ambient audio, nearby audio devices, regulatory
  domains, location categories, a fallback context and the two properties `rkContext` and `lnContext`. They are declared
  as SPI (`@_spi(RelevanceKitPrivate)`) with the shapes their mangled names give. The struct is declared
  `@_originallyDefinedIn(module: "AppIntents", macOS 26.0)` as in the interface, so its symbols are mangled with the
  module name `AppIntents`, as the `.tbd` has them.
- `RelevantContextClasses.m`, `RelevantContextFamily.inc`, `shims/`: the eighteen classes the `.tbd` lists
  (`RKRelevantContext`, `LNRelevantContext` and eight subclasses of each: date, location, location category, daily
  routine, fallback, mutually exclusive group, nearby audio device, regulatory domain). No public header declares
  them, so the members are Darling's own: each class holds an immutable `fields` dictionary, copies as itself, and
  compares and hashes by class and fields. `RelevantContext` stores a kind and the fields, and `rkContext` and
  `lnContext` build the matching subclass.
- `relevancekit.cmake`: builds the framework, installed as
  `/System/Library/Frameworks/RelevanceKit.framework/Versions/A/RelevanceKit`, when `COMPONENT_cli` or `COMPONENT_dev_gui_common` is on (it
  links CoreLocation).

## Exports

The 127 symbols and 18 classes of the SDK's `.tbd` (arm64), that is 163 names with the metaclass symbols (the `.tbd`'s 196
`$ld$previous$` entries are linker directives and are not counted): all defined,
none extra, as `llvm-nm -gU` of the built dylib shows. The compiler also emits `$ld$hide$os<N>$...` directives for
the moved type; they are linker directives for clients and not in the `.tbd`, so the link unexports them
(`-unexported_symbols_list`). The `.tbd`'s `$ld$previous$` directives are not reproduced.

## Open questions

`PROBES.md` lists what only a Mac can answer. The test (`tests/relevancekit.swift`) states Darling's behaviour and not
Apple's wherever a probe is open.
