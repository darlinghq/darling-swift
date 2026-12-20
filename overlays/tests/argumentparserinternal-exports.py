#!/usr/bin/env python3
# Copyright (C) 2026 Lubos Dolezel
"""Checks that a built ArgumentParserInternal.framework binary exports every Swift symbol that the CoreDevice tools
of Xcode bind from it (124 names, taken from the imports of those tools), and that it does not export the symbols of
the ArgumentParserToolInfo module that is linked into it.

usage: argumentparserinternal-exports.py <path to the ArgumentParserInternal binary> [<llvm-nm>]

Only symbol names are read (llvm-nm), no code.
"""
import subprocess
import sys

REQUIRED = [
    "_$s22ArgumentParserInternal013ExpressibleByA0Mp",
    "_$s22ArgumentParserInternal013ExpressibleByA0P15allValueStringsSaySSGvgZTq",
    "_$s22ArgumentParserInternal013ExpressibleByA0P21defaultCompletionKindAA0gH0VvgZTq",
    "_$s22ArgumentParserInternal013ExpressibleByA0P23defaultValueDescriptionSSvgTq",
    "_$s22ArgumentParserInternal013ExpressibleByA0P8argumentxSgSS_tcfCTq",
    "_$s22ArgumentParserInternal013ExpressibleByA0PAAE15allValueStringsSaySSGvgZ",
    "_$s22ArgumentParserInternal013ExpressibleByA0PAAE21defaultCompletionKindAA0gH0VvgZ",
    "_$s22ArgumentParserInternal013ExpressibleByA0PAAE23defaultValueDescriptionSSvg",
    "_$s22ArgumentParserInternal013ExpressibleByA0PAASYRzAaB8RawValueSYRpzrlE07defaultG11DescriptionSSvg",
    "_$s22ArgumentParserInternal013ExpressibleByA0PAAs12CaseIterableRzrlE21defaultCompletionKindAA0iJ0VvgZ",
    "_$s22ArgumentParserInternal0A0V12wrappedValue7parsing4help10completionACySayqd__GGAH_AA0A20ArrayParsingStrategyVAA0A4HelpVSgAA14CompletionKindVSgtcAHRszAA013ExpressibleByA0Rd__lufC",
    "_$s22ArgumentParserInternal0A0V12wrappedValuexvg",
    "_$s22ArgumentParserInternal0A0VA2A013ExpressibleByA0RzlE4help10completionACyxGAA0A4HelpVSg_AA14CompletionKindVSgtcfC",
    "_$s22ArgumentParserInternal0A0VMa",
    "_$s22ArgumentParserInternal0A0VMn",
    "_$s22ArgumentParserInternal0A0VyxGSeAAMc",
    "_$s22ArgumentParserInternal0A10VisibilityV7defaultACvgZ",
    "_$s22ArgumentParserInternal0A10VisibilityV7privateACvgZ",
    "_$s22ArgumentParserInternal0A10VisibilityVMa",
    "_$s22ArgumentParserInternal0A20ArrayParsingStrategyV21captureForPassthroughACvgZ",
    "_$s22ArgumentParserInternal0A20ArrayParsingStrategyVMa",
    "_$s22ArgumentParserInternal0A4HelpV13stringLiteralACSS_tcfC",
    "_$s22ArgumentParserInternal0A4HelpVMa",
    "_$s22ArgumentParserInternal0A4HelpVMn",
    "_$s22ArgumentParserInternal0A4HelpV_10discussion9valueName10visibilityACSS_S2SSgAA0A10VisibilityVtcfC",
    "_$s22ArgumentParserInternal11OptionGroupV12wrappedValuexvM",
    "_$s22ArgumentParserInternal11OptionGroupV12wrappedValuexvg",
    "_$s22ArgumentParserInternal11OptionGroupV5title10visibilityACyxGSS_AA0A10VisibilityVtcfC",
    "_$s22ArgumentParserInternal11OptionGroupVMa",
    "_$s22ArgumentParserInternal11OptionGroupVMn",
    "_$s22ArgumentParserInternal11OptionGroupVyxGSeAAMc",
    "_$s22ArgumentParserInternal13FlagInversionV10prefixedNoACvgZ",
    "_$s22ArgumentParserInternal13FlagInversionVMa",
    "_$s22ArgumentParserInternal14CompletionKindVMa",
    "_$s22ArgumentParserInternal14CompletionKindVMn",
    "_$s22ArgumentParserInternal15FlagExclusivityV10chooseLastACvgZ",
    "_$s22ArgumentParserInternal15FlagExclusivityVMa",
    "_$s22ArgumentParserInternal15ParsableCommandMp",
    "_$s22ArgumentParserInternal15ParsableCommandP12_commandNameSSvgZTj",
    "_$s22ArgumentParserInternal15ParsableCommandP12_commandNameSSvgZTq",
    "_$s22ArgumentParserInternal15ParsableCommandP13configurationAA0E13ConfigurationVvgZTj",
    "_$s22ArgumentParserInternal15ParsableCommandP13configurationAA0E13ConfigurationVvgZTq",
    "_$s22ArgumentParserInternal15ParsableCommandP3runyyKFTj",
    "_$s22ArgumentParserInternal15ParsableCommandP3runyyKFTq",
    "_$s22ArgumentParserInternal15ParsableCommandPAA0D9ArgumentsTb",
    "_$s22ArgumentParserInternal15ParsableCommandPAAE11helpMessage3for13includeHidden7columnsSSAaB_pXp_SbSiSgtFZ",
    "_$s22ArgumentParserInternal15ParsableCommandPAAE11parseAsRootyAaB_pSaySSGSgKFZ",
    "_$s22ArgumentParserInternal15ParsableCommandPAAE12_commandNameSSvgZ",
    "_$s22ArgumentParserInternal15ParsableCommandPAAE3runyyKF",
    "_$s22ArgumentParserInternal15ValidationErrorVMa",
    "_$s22ArgumentParserInternal15ValidationErrorVs0E0AAMc",
    "_$s22ArgumentParserInternal15ValidationErrorVyACSScfC",
    "_$s22ArgumentParserInternal17NameSpecificationV10customLong_14withSingleDashACSS_SbtFZ",
    "_$s22ArgumentParserInternal17NameSpecificationV12arrayLiteralA2C7ElementVd_tcfC",
    "_$s22ArgumentParserInternal17NameSpecificationV12shortAndLongACvgZ",
    "_$s22ArgumentParserInternal17NameSpecificationV4longACvgZ",
    "_$s22ArgumentParserInternal17NameSpecificationV7ElementV10customLong_14withSingleDashAESS_SbtFZ",
    "_$s22ArgumentParserInternal17NameSpecificationV7ElementV11customShort_14allowingJoinedAESJ_SbtFZ",
    "_$s22ArgumentParserInternal17NameSpecificationV7ElementV4longAEvgZ",
    "_$s22ArgumentParserInternal17NameSpecificationV7ElementV5shortAEvgZ",
    "_$s22ArgumentParserInternal17NameSpecificationV7ElementVMa",
    "_$s22ArgumentParserInternal17NameSpecificationV7ElementVMn",
    "_$s22ArgumentParserInternal17NameSpecificationVMa",
    "_$s22ArgumentParserInternal17NameSpecificationVMn",
    "_$s22ArgumentParserInternal17ParsableArgumentsMp",
    "_$s22ArgumentParserInternal17ParsableArgumentsP11_errorLabelSSvgZTq",
    "_$s22ArgumentParserInternal17ParsableArgumentsP8validateyyKFTq",
    "_$s22ArgumentParserInternal17ParsableArgumentsPAAE11_errorLabelSSvgZ",
    "_$s22ArgumentParserInternal17ParsableArgumentsPAAE4exit9withErrors5NeverOs0H0_pSg_tFZ",
    "_$s22ArgumentParserInternal17ParsableArgumentsPAAE8validateyyKF",
    "_$s22ArgumentParserInternal17ParsableArgumentsPSeTb",
    "_$s22ArgumentParserInternal17ParsableArgumentsPxycfCTq",
    "_$s22ArgumentParserInternal20ArrayParsingStrategyV11singleValueACvgZ",
    "_$s22ArgumentParserInternal20ArrayParsingStrategyV14upToNextOptionACvgZ",
    "_$s22ArgumentParserInternal20ArrayParsingStrategyVMa",
    "_$s22ArgumentParserInternal20CommandConfigurationV10discussionSSvs",
    "_$s22ArgumentParserInternal20CommandConfigurationV11commandName8abstract5usage10discussion7version13shouldDisplay11subcommands17defaultSubcommand9helpNamesACSSSg_SSAMS2SSbSayAA08ParsableD0_pXpGAaN_pXpSgAA0G13SpecificationVSgtcfC",
    "_$s22ArgumentParserInternal20CommandConfigurationV11commandNameSSSgvg",
    "_$s22ArgumentParserInternal20CommandConfigurationV11commandNameSSSgvs",
    "_$s22ArgumentParserInternal20CommandConfigurationV11subcommandsSayAA08ParsableD0_pXpGvg",
    "_$s22ArgumentParserInternal20CommandConfigurationV11subcommandsSayAA08ParsableD0_pXpGvs",
    "_$s22ArgumentParserInternal20CommandConfigurationV17defaultSubcommandAA08ParsableD0_pXpSgvs",
    "_$s22ArgumentParserInternal20CommandConfigurationV7versionSSvs",
    "_$s22ArgumentParserInternal20CommandConfigurationV8abstractSSvs",
    "_$s22ArgumentParserInternal20CommandConfigurationVMa",
    "_$s22ArgumentParserInternal26SingleValueParsingStrategyV4nextACvgZ",
    "_$s22ArgumentParserInternal26SingleValueParsingStrategyVMa",
    "_$s22ArgumentParserInternal4FlagV12wrappedValuexvM",
    "_$s22ArgumentParserInternal4FlagV12wrappedValuexvg",
    "_$s22ArgumentParserInternal4FlagV12wrappedValuexvs",
    "_$s22ArgumentParserInternal4FlagVAASbRszlE12wrappedValue4name4helpACySbGSb_AA17NameSpecificationVAA0A4HelpVSgtcfC",
    "_$s22ArgumentParserInternal4FlagVAASbRszlE12wrappedValue4name9inversion11exclusivity4helpACySbGSb_AA17NameSpecificationVAA0D9InversionVAA0D11ExclusivityVAA0A4HelpVSgtcfC",
    "_$s22ArgumentParserInternal4FlagVMa",
    "_$s22ArgumentParserInternal4FlagVMn",
    "_$s22ArgumentParserInternal4FlagVyxGSeAAMc",
    "_$s22ArgumentParserInternal6OptionV12wrappedValue4name7parsing4help10completionACySayqd__GGAI_AA17NameSpecificationVAA20ArrayParsingStrategyVAA0A4HelpVSgAA14CompletionKindVSgtcAIRszAA013ExpressibleByA0Rd__lufC",
    "_$s22ArgumentParserInternal6OptionV12wrappedValue4name7parsing4help10completionACyqd__SgGs26_OptionalNilComparisonTypeV_AA17NameSpecificationVAA06SingleF15ParsingStrategyVAA0A4HelpVSgAA14CompletionKindVSgtcAIRszAA013ExpressibleByA0Rd__lufC",
    "_$s22ArgumentParserInternal6OptionV12wrappedValuexvM",
    "_$s22ArgumentParserInternal6OptionV12wrappedValuexvg",
    "_$s22ArgumentParserInternal6OptionV12wrappedValuexvs",
    "_$s22ArgumentParserInternal6OptionV4name7parsing4help10completion9transformACyxGAA17NameSpecificationV_AA26SingleValueParsingStrategyVAA0A4HelpVSgAA14CompletionKindVSgxSSKctcfC",
    "_$s22ArgumentParserInternal6OptionV4name7parsing4help10completionACySayqd__GGAA17NameSpecificationV_AA20ArrayParsingStrategyVAA0A4HelpVSgAA14CompletionKindVSgtcAHRszAA013ExpressibleByA0Rd__lufC",
    "_$s22ArgumentParserInternal6OptionV4name7parsing4help10completionACyqd__SgGAA17NameSpecificationV_AA26SingleValueParsingStrategyVAA0A4HelpVSgAA14CompletionKindVSgtcAHRszAA013ExpressibleByA0Rd__lufC",
    "_$s22ArgumentParserInternal6OptionVA2A013ExpressibleByA0RzlE12wrappedValue4name7parsing4help10completionACyxGx_AA17NameSpecificationVAA06SingleH15ParsingStrategyVAA0A4HelpVSgAA14CompletionKindVSgtcfC",
    "_$s22ArgumentParserInternal6OptionVA2A013ExpressibleByA0RzlE4name7parsing4help10completionACyxGAA17NameSpecificationV_AA26SingleValueParsingStrategyVAA0A4HelpVSgAA14CompletionKindVSgtcfC",
    "_$s22ArgumentParserInternal6OptionVMa",
    "_$s22ArgumentParserInternal6OptionVMn",
    "_$s22ArgumentParserInternal6OptionVyxGSeAAMc",
    "_$s22ArgumentParserInternal8ExitCodeV17validationFailureACvgZ",
    "_$s22ArgumentParserInternal8ExitCodeV7failureACvgZ",
    "_$s22ArgumentParserInternal8ExitCodeV7successACvgZ",
    "_$s22ArgumentParserInternal8ExitCodeV8rawValueACs5Int32V_tcfC",
    "_$s22ArgumentParserInternal8ExitCodeV8rawValues5Int32Vvg",
    "_$s22ArgumentParserInternal8ExitCodeVMa",
    "_$s22ArgumentParserInternal8ExitCodeVMn",
    "_$s22ArgumentParserInternal8ExitCodeVSQAAMc",
    "_$s22ArgumentParserInternal8ExitCodeVs5ErrorAAMc",
    "_$sSS22ArgumentParserInternal013ExpressibleByA0AAWP",
    "_$sSY22ArgumentParserInternalAA013ExpressibleByA0RzAaB8RawValueSYRpzrlE8argumentxSgSS_tcfC",
    "_$sSb22ArgumentParserInternal013ExpressibleByA0AAWP",
    "_$sSf22ArgumentParserInternal013ExpressibleByA0AAWP",
    "_$sSi22ArgumentParserInternal013ExpressibleByA0AAWP",
    "_$sSu22ArgumentParserInternal013ExpressibleByA0AAWP",
    "_$ss5Int32V22ArgumentParserInternal013ExpressibleByB0ACWP",
]


def main():
    if len(sys.argv) < 2:
        print("usage: argumentparserinternal-exports.py <binary> [<llvm-nm>]", file=sys.stderr)
        return 2
    nm = sys.argv[2] if len(sys.argv) > 2 else "llvm-nm"
    out = subprocess.run([nm, "--defined-only", "-g", sys.argv[1]], capture_output=True, text=True, check=True).stdout
    have = {line.split()[-1] for line in out.splitlines() if line.strip()}
    missing = [n for n in REQUIRED if n not in have]
    for n in missing:
        print("FAIL: %s is not exported" % n)
    leaked = sorted(n for n in have if "22ArgumentParserToolInfo" in n)
    for n in leaked[:5]:
        print("FAIL: %s (ArgumentParserToolInfo) is exported" % n)
    if missing or leaked:
        print("FAIL: %d of %d names missing, %d ToolInfo names exported" % (len(missing), len(REQUIRED), len(leaked)))
        return 1
    print("PASS: all %d names are exported" % len(REQUIRED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
