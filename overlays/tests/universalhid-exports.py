#!/usr/bin/env python3
# Copyright (C) 2026 Lubos Dolezel
"""Checks that a built UniversalHID.framework binary exports every Swift symbol that the CoreDevice frameworks of
Xcode bind from it (70 names, taken from the imports of those frameworks and of ScreenContinuityUI).

usage: universalhid-exports.py <path to the UniversalHID binary> [<llvm-nm>]

Only symbol names are read (llvm-nm), no code.
"""
import subprocess
import sys

REQUIRED = [
    "_$s12UniversalHID12HIDEventMaskVMn",
    "_$s12UniversalHID12HIDEventTypeV14gameControllerACvgZ",
    "_$s12UniversalHID12HIDEventTypeV6scrollACvgZ",
    "_$s12UniversalHID12HIDEventTypeV7pointerACvgZ",
    "_$s12UniversalHID12HIDEventTypeV9digitizerACvgZ",
    "_$s12UniversalHID12HIDEventTypeV8keyboardACvgZ",
    "_$s12UniversalHID12HIDEventTypeV9maskValueSuvg",
    "_$s12UniversalHID12PointerEventVAA13_HIDEventImplAAMc",
    "_$s12UniversalHID12PointerEventVAA13_HIDEventImplAAWP",
    "_$s12UniversalHID12PointerEventVAA16HIDEventProtocolAAMc",
    "_$s12UniversalHID12PointerEventVAA16HIDEventProtocolAAWP",
    "_$s12UniversalHID12PointerEventVMa",
    "_$s12UniversalHID12PointerEventVMn",
    "_$s12UniversalHID12PointerEventVN",
    "_$s12UniversalHID13HIDDeviceTypeOMa",
    "_$s12UniversalHID13HIDDeviceTypeOMn",
    "_$s12UniversalHID13HIDDeviceTypeON",
    "_$s12UniversalHID13HIDDeviceTypeOSEAAMc",
    "_$s12UniversalHID13HIDDeviceTypeOSeAAMc",
    "_$s12UniversalHID13HIDEventFlagsV8absoluteACvgZ",
    "_$s12UniversalHID13KeyboardEventVAA13_HIDEventImplAAMc",
    "_$s12UniversalHID13KeyboardEventVAA13_HIDEventImplAAWP",
    "_$s12UniversalHID13KeyboardEventVAA16HIDEventProtocolAAMc",
    "_$s12UniversalHID13KeyboardEventVAA16HIDEventProtocolAAWP",
    "_$s12UniversalHID13KeyboardEventVMa",
    "_$s12UniversalHID13KeyboardEventVMn",
    "_$s12UniversalHID13KeyboardEventVN",
    "_$s12UniversalHID13PointerFilterC6logger7serviceAC2os6LoggerV_AA23HIDEventServiceProtocol_ptcfc",
    "_$s12UniversalHID13PointerFilterCAA05EventD8ProtocolAAWP",
    "_$s12UniversalHID13PointerFilterCMa",
    "_$s12UniversalHID13PointerFilterCMn",
    "_$s12UniversalHID14KeyboardFilterC6logger7serviceAC2os6LoggerV_AA23HIDEventServiceProtocol_ptcfc",
    "_$s12UniversalHID14KeyboardFilterCAA05EventD8ProtocolAAWP",
    "_$s12UniversalHID14KeyboardFilterCMa",
    "_$s12UniversalHID14KeyboardFilterCMn",
    "_$s12UniversalHID16HIDEventProtocolMp",
    "_$s12UniversalHID16HIDEventProtocolPAAE14__bridgedValueSo13IOHIDEventRefavg",
    "_$s12UniversalHID19EventFilterProtocolMp",
    "_$s12UniversalHID19EventFilterProtocolP06filterC0yAA08HIDEventE0_pSg5event_Sb6notifySayAA9HIDReportVG7reportstAaE_pFTj",
    "_$s12UniversalHID19EventFilterProtocolP14updateCopyMask8oldValue03newJ0SayAA9HIDReportVGAA08HIDEventH0V_AKtFTj",
    "_$s12UniversalHID19EventReportSenderIDVMa",
    "_$s12UniversalHID19EventReportSenderIDVMn",
    "_$s12UniversalHID19GameControllerEventVAA13_HIDEventImplAAMc",
    "_$s12UniversalHID19GameControllerEventVAA13_HIDEventImplAAWP",
    "_$s12UniversalHID19GameControllerEventVAA16HIDEventProtocolAAMc",
    "_$s12UniversalHID19GameControllerEventVAA16HIDEventProtocolAAWP",
    "_$s12UniversalHID19GameControllerEventVMa",
    "_$s12UniversalHID19GameControllerEventVMn",
    "_$s12UniversalHID19GameControllerEventVN",
    "_$s12UniversalHID20GameControllerFilterC7serviceAcA23HIDEventServiceProtocol_p_tcfC",
    "_$s12UniversalHID20GameControllerFilterCAA05EventE8ProtocolAAWP",
    "_$s12UniversalHID20GameControllerFilterCMa",
    "_$s12UniversalHID20GameControllerFilterCMn",
    "_$s12UniversalHID21HIDGameControllerTypeV8extendedACvgZ",
    "_$s12UniversalHID23HIDEventServiceProtocolMp",
    "_$s12UniversalHID23HIDEventServiceProtocolP11setProperty_6forKeySbypSg_SStFTq",
    "_$s12UniversalHID23HIDEventServiceProtocolP14logDescriptionSSvgTq",
    "_$s12UniversalHID23HIDEventServiceProtocolP5event8matchingSo0C0CSgSDys11AnyHashableVypGSg_tFTq",
    "_$s12UniversalHID23HIDEventServiceProtocolP8conforms11toUsagePage5usageSbSi_SitFTq",
    "_$s12UniversalHID23HIDEventServiceProtocolP8property6forKeyypSgSS_tFTq",
    "_$s12UniversalHID23HIDEventServiceProtocolP9serviceIDs6UInt64VvgTq",
    "_$s12UniversalHID8ReportIDV6scrollACvgZ",
    "_$s12UniversalHID8ReportIDV7pointerACvgZ",
    "_$s12UniversalHID8ReportIDV8consumerACvgZ",
    "_$s12UniversalHID8ReportIDV8keyboardACvgZ",
    "_$s12UniversalHID8ReportIDV15absolutePointerACvgZ",
    "_$s12UniversalHID8ReportIDV18appleVendorTopCaseACvgZ",
    "_$s12UniversalHID8ReportIDV19appleVendorKeyboardACvgZ",
    "_$s12UniversalHID9HIDReportV4data10Foundation4DataVvg",
    "_$sSo13IOHIDEventRefa12UniversalHIDE14__bridgedValueSo8HIDEventCvg",
]


def main():
    if len(sys.argv) < 2:
        print("usage: universalhid-exports.py <binary> [<llvm-nm>]", file=sys.stderr)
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
