# Fetches the sources named in pins.cmake and applies patches/<name>/*.patch, as
#
#   cmake -DOPENSWIFTUI_DEST=<directory> -P fetch-sources.cmake
#
# Each source ends up in <directory>/<name>-<commit>-<patch hash>, so a changed pin or patch is a new directory and
# nothing is ever overwritten. A directory that holds the stamp file .fetched is complete: it is not touched and nothing
# is fetched for it, so a directory filled on one host works on one without network access. A fetch that is interrupted
# leaves only <name>.partial, which the next run replaces. The directories are written to <directory>/sources.cmake, one
# set(OPENSWIFTUI_SRC_<NAME> ...) per source (a path relative to that file), which the build includes. Needs git and network access to GitHub for what
# is not there yet (DARLING_OPENSWIFTUI_SOURCE_CACHE in the build, see README.md).
# 3.18 for find_program(REQUIRED). Run by the build only when the option is on; Darling itself needs 3.13.
cmake_minimum_required(VERSION 3.18)

if (NOT OPENSWIFTUI_DEST)
	message(FATAL_ERROR "usage: cmake -DOPENSWIFTUI_DEST=<directory> -P fetch-sources.cmake")
endif()
find_program(OPENSWIFTUI_GIT git REQUIRED)
get_filename_component(here "${CMAKE_CURRENT_LIST_FILE}" DIRECTORY)
include("${here}/pins.cmake")
file(MAKE_DIRECTORY "${OPENSWIFTUI_DEST}")

function(_git dir)
	execute_process(COMMAND "${OPENSWIFTUI_GIT}" -C "${dir}" ${ARGN}
		RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err OUTPUT_STRIP_TRAILING_WHITESPACE)
	if (NOT rc EQUAL 0)
		message(FATAL_ERROR "git ${ARGN} failed in ${dir}: ${err}")
	endif()
	set(GIT_OUTPUT "${out}" PARENT_SCOPE)
endfunction()

set(manifest "")
foreach(entry IN LISTS OPENSWIFTUI_SOURCES)
	string(REPLACE "|" ";" fields "${entry}")
	list(GET fields 0 name)
	list(GET fields 1 url)
	list(GET fields 2 commit)
	list(LENGTH fields field_count)
	set(paths "")
	if (field_count GREATER 3)
		list(GET fields 3 paths)
	endif()

	# The hash of the patches and of the sparse paths names the directory: a changed patch or path list must not reuse an old tree.
	file(GLOB patches "${here}/patches/${name}/*.patch")
	list(SORT patches)
	set(patch_text "")
	foreach(patch IN LISTS patches)
		file(READ "${patch}" text)
		string(APPEND patch_text "${text}")
	endforeach()
	string(APPEND patch_text "${paths}")
	string(SHA256 patch_hash "${patch_text}")
	string(SUBSTRING "${patch_hash}" 0 8 patch_hash)
	string(SUBSTRING "${commit}" 0 12 short)
	set(dir "${OPENSWIFTUI_DEST}/${name}-${short}-${patch_hash}")

	if (NOT EXISTS "${dir}/.fetched")
		# The tree is made next to its final name and renamed when it is complete, so an interrupted fetch (no network)
		# leaves nothing that looks like a source. A leftover of an earlier one is this script's own and is replaced.
		set(work "${dir}.partial")
		file(REMOVE_RECURSE "${work}" "${dir}")
		message(STATUS "Fetching ${name} at ${short}")
		file(MAKE_DIRECTORY "${work}")
		_git("${work}" init -q)
		_git("${work}" remote add origin "${url}")
		set(filter "")
		if (paths)
			set(filter --filter=blob:none)
			# Anchored, so that "include" does not also select every include directory below the root.
			string(REPLACE " " "/\n/" sparse "/${paths}/")
			_git("${work}" config core.sparseCheckout true)
			file(WRITE "${work}/.git/info/sparse-checkout" "${sparse}\n")
		endif()
		_git("${work}" fetch -q --depth 1 ${filter} origin "${commit}")
		_git("${work}" -c advice.detachedHead=false checkout -q FETCH_HEAD)
		_git("${work}" rev-parse HEAD)
		if (NOT GIT_OUTPUT STREQUAL commit)
			message(FATAL_ERROR "${name}: the checkout is ${GIT_OUTPUT}, not the pinned ${commit}")
		endif()
		foreach(patch IN LISTS patches)
			get_filename_component(patch_name "${patch}" NAME)
			message(STATUS "  applying ${patch_name}")
			_git("${work}" apply --whitespace=nowarn "${patch}")
		endforeach()
		file(WRITE "${work}/.fetched" "${commit}\n")
		file(RENAME "${work}" "${dir}")
	endif()
	string(TOUPPER "${name}" upper)
	string(REPLACE "-" "_" upper "${upper}")
	# Relative to sources.cmake, so that the directory can be moved to another host.
	get_filename_component(dir_name "${dir}" NAME)
	string(APPEND manifest "set(OPENSWIFTUI_SRC_${upper} \"\${CMAKE_CURRENT_LIST_DIR}/${dir_name}\")\n")
endforeach()
# Written only when it changes: the build includes it, and a newer file would make every build re-run CMake.
file(CONFIGURE OUTPUT "${OPENSWIFTUI_DEST}/sources.cmake" CONTENT "${manifest}" @ONLY)
message(STATUS "Sources are listed in ${OPENSWIFTUI_DEST}/sources.cmake")
