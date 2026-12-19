#!/usr/bin/env python3
# Copyright (C) 2026 Lubos Dolezel
"""Checks that a built DeviceSpecSupport.framework binary exports every Swift symbol that the CoreDevice frameworks
of Xcode bind from it (31 names, taken from the imports of those frameworks).

usage: devicespecsupport-exports.py <path to the DeviceSpecSupport binary> [<llvm-nm>]

Only symbol names are read (llvm-nm), no code.
"""
import subprocess
import sys

REQUIRED = [
    "_$s17DeviceSpecSupport0aB5TypesO13SchemaVersionO6v2_0_0yA2EmFWC",
    "_$s17DeviceSpecSupport0aB5TypesO13SchemaVersionOMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO0aB0V4load4fromAG10Foundation3URLV_tKFZ",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO0aB0V7version8identity5setup10attributes11identifiers9providers8softwareAgA0aB5TypesO13SchemaVersionO_AE18IdentityPropertiesVSgAE05SetupQ0VSgAE09AttributeQ0VSgAE010IdentifierQ0VSgAE08ProviderQ0VSgAE08SoftwareQ0VSgtcfC",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO0aB0VMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO14VirtualProductVMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO14VirtualProductVMn",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO15OperatingSystemV5train6update7variant8platformAGSSSg_A3LtcfC",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO15OperatingSystemVMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO15OperatingSystemVMn",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO15SetupPropertiesV7osTrain0H7Version0H7Variant5roots5prkit14setupCompletedAGSSSg_A2NSayAE4RootVGSgAE5PRKitVSgSbSgtcfC",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO15SetupPropertiesVMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO15SetupPropertiesVMn",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO18IdentityPropertiesV10deviceName14hardwareModels09marketingI08platform11productType7reality4ecid4udidAGSSSg_SaySSGSgA3pG0P7PayloadOSgA2PtcfC",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO18IdentityPropertiesVMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO18IdentityPropertiesVMn",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO18ProviderPropertiesVMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO18ProviderPropertiesVMn",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO18SoftwarePropertiesV13darwinupRoots12featureFlags5nvram15operatingSystemAGSayAE12DarwinupRootVGSg_SayAE11FeatureFlagVGSgAE5NVRAMVSgAE09OperatingN0VSgtcfC",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO18SoftwarePropertiesVMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO18SoftwarePropertiesVMn",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO19AttributePropertiesV13hardwareModel13marketingName11productType7reality14virtualProductAGSSSg_A2mE7RealityOSgAE07VirtualP0VSgtcfC",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO19AttributePropertiesVMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO19AttributePropertiesVMn",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO20IdentifierPropertiesV10deviceName4ecid4udidAGSSSg_A2KtcfC",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO20IdentifierPropertiesVMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO20IdentifierPropertiesVMn",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO5NVRAMVMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO5NVRAMVMn",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO5PRKitVMa",
    "_$s17DeviceSpecSupport10ComponentsO7SchemasO5PRKitVMn",
]


def main():
    if len(sys.argv) < 2:
        print("usage: devicespecsupport-exports.py <binary> [<llvm-nm>]", file=sys.stderr)
        return 2
    nm = sys.argv[2] if len(sys.argv) > 2 else "llvm-nm"
    out = subprocess.run([nm, "--defined-only", "-g", sys.argv[1]], capture_output=True, text=True, check=True).stdout
    have = {line.split()[-1] for line in out.splitlines() if line.strip()}
    missing = [n for n in REQUIRED if n not in have]
    for n in missing:
        print("FAIL: %s is not exported" % n)
    if missing:
        print("FAIL: %d of %d names missing" % (len(missing), len(REQUIRED)))
        return 1
    print("PASS: all %d names are exported" % len(REQUIRED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
