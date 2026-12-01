# Fetches the sources named in pins.cmake and applies patches/<name>/*.patch, as
#
#   cmake -DOPENSWIFTUI_DEST=<directory> -P fetch-sources.cmake
#
# Each source ends up in <directory>/<name>-<commit>-<patch hash>, so a changed pin or patch is a new directory and
# nothing is ever overwritten (old ones stay until someone removes them). A directory that holds the stamp file .fetched is
# complete: it is checked to be the pinned commit, and nothing is fetched for it and no git is needed, so a directory
# filled on one host works on one without network access. A fetch is made in <name>.partial.<random> and renamed when
# complete: an interrupted one leaves only that (nothing blocks the next run, and nothing removes it), and two fetches into
# one directory do not touch each other. The directories are written to <directory>/sources.cmake, one
# set(OPENSWIFTUI_SRC_<NAME> ...) per source (a path relative to that file), which the build includes. git has a time
# limit per command and needs network access to GitHub for what is not there yet (DARLING_OPENSWIFTUI_SOURCE_CACHE in the
# build, see README.md).
# -DOPENSWIFTUI_OFFLINE=1 fetches nothing: it succeeds only when every source is already there (the AUTO build uses it).
cmake_minimum_required(VERSION 3.18)

if (NOT OPENSWIFTUI_DEST)
	message(FATAL_ERROR "usage: cmake -DOPENSWIFTUI_DEST=<directory> -P fetch-sources.cmake")
endif()
get_filename_component(here "${CMAKE_CURRENT_LIST_FILE}" DIRECTORY)
include("${here}/pins.cmake")
file(MAKE_DIRECTORY "${OPENSWIFTUI_DEST}")

# A stalled connection must not hang a configure: every git command has a time limit (a fetch of a project takes seconds).
function(_git dir)
	execute_process(COMMAND "${OPENSWIFTUI_GIT}" -C "${dir}" ${ARGN} TIMEOUT 600
		RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err OUTPUT_STRIP_TRAILING_WHITESPACE)
	if (NOT rc EQUAL 0)
		message(FATAL_ERROR "git ${ARGN} failed in ${dir} (${rc}): ${err}")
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

	if (EXISTS "${dir}/.fetched")
		# A complete directory is used as it is and needs no git, but it has to be the pinned commit: the stamp and the
		# checkout's HEAD both say which. (Its files are not hashed: do not point the cache at a directory others can write.)
		file(READ "${dir}/.fetched" stamp)
		string(STRIP "${stamp}" stamp)
		file(READ "${dir}/.git/HEAD" head)
		string(STRIP "${head}" head)
		if (NOT stamp STREQUAL commit OR NOT head STREQUAL commit)
			message(FATAL_ERROR "${dir} is not the pinned ${name} commit ${commit} (stamp ${stamp}, HEAD ${head}): remove it")
		endif()
	else()
		if (EXISTS "${dir}")
			message(FATAL_ERROR "${dir} exists and is not a complete fetch: remove it")
		endif()
		if (OPENSWIFTUI_OFFLINE)
			message(FATAL_ERROR "${name} is not in ${OPENSWIFTUI_DEST} and OPENSWIFTUI_OFFLINE is set: nothing is fetched")
		endif()
		find_program(OPENSWIFTUI_GIT git)
		if (NOT OPENSWIFTUI_GIT)
			message(FATAL_ERROR "git is needed to fetch ${name} (a complete directory would need none)")
		endif()
		# The tree is made next to its final name, under a name of its own, and renamed when it is complete: an interrupted
		# fetch leaves nothing that looks like a source, and two fetches into one directory do not touch each other.
		string(RANDOM LENGTH 8 ALPHABET 0123456789abcdef suffix)
		set(work "${dir}.partial.${suffix}")
		message(STATUS "Fetching ${name} at ${short} from ${url}")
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
		execute_process(COMMAND "${CMAKE_COMMAND}" -E rename "${work}" "${dir}" RESULT_VARIABLE rename_rc ERROR_QUIET)
		# If another fetch of the same directory finished first, the rename fails and its tree is as good as this one.
		if (NOT rename_rc EQUAL 0 AND NOT EXISTS "${dir}/.fetched")
			message(FATAL_ERROR "${name}: ${work} could not be moved to ${dir}")
		endif()
		file(REMOVE_RECURSE "${work}")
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
