# Run with cmake -P: replaces STUB (an arm64 marker library) in place by a fat file of it and PREBUILT (the rewritten
# x86_64 prebuilt), so that x86_64 keeps exactly the prebuilt.
# Arguments: -DLIPO=<lipo> -DSTUB=<file> -DPREBUILT=<file>
execute_process(COMMAND "${LIPO}" -create "${STUB}" "${PREBUILT}" -output "${STUB}.fat.tmp" RESULT_VARIABLE result)
if (NOT result EQUAL 0)
	message(FATAL_ERROR "lipo -create ${STUB} ${PREBUILT} failed")
endif()
file(RENAME "${STUB}.fat.tmp" "${STUB}")
