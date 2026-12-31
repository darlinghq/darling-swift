# Copyright (C) 2026 Lubos Dolezel
#
# CMAKE_PROJECT_INCLUDE of the nested build (runtime.cmake). The libraries of the Swift project are linked by Darling:
# here "linking" one only collects its objects in a static archive with the name of the library.
#
# "q" adds every object: two of them have the same file name (Errors.cpp.o), and "r" would keep one.
set(CMAKE_CXX_CREATE_SHARED_LIBRARY
	"<CMAKE_COMMAND> -E rm -f <TARGET>"
	"<CMAKE_AR> qcS <TARGET> <OBJECTS>"
	"<CMAKE_RANLIB> <TARGET>")
