# darling_swift_lfs_pointers(<out-var> <file>...): the files that are Git LFS pointers (text starting with
# "version https://git-lfs.github.com/spec/v1", as the Git LFS specification defines them) instead of the
# objects they stand for. A checkout whose LFS objects were never fetched has such pointers in place of the
# prebuilt dylibs (darlinghq/darling#3622). Symlinks are skipped: they are installed as links, and the files
# they point to are checked themselves.
function(darling_swift_lfs_pointers out)
	# "version https://git-lfs.github.com/spec/v1" (42 bytes) as hex; string(HEX) needs CMake 3.18
	set(marker "76657273696f6e2068747470733a2f2f6769742d6c66732e6769746875622e636f6d2f737065632f7631")
	set(marker_bytes 42)
	set(pointers)
	foreach(file IN LISTS ARGN)
		if (IS_SYMLINK "${file}")
			continue()
		endif()
		file(READ "${file}" head LIMIT ${marker_bytes} HEX)
		if (head STREQUAL marker)
			list(APPEND pointers "${file}")
		endif()
	endforeach()
	set(${out} "${pointers}" PARENT_SCOPE)
endfunction()
