# Builds libhaxe from what sources.sh made.
# HAXE_NATIVE uses the machine code that OCaml made, for the same system and processor that sources.sh ran on.
# Without it it's bytecode, which is slower but also works on what OCaml doesn't support.
cmake_minimum_required(VERSION 3.20)
if(POLICY CMP0135)
	cmake_policy(SET CMP0135 NEW)
endif()
project(libhaxe C)
include(FetchContent)

option(HAXE_NATIVE "Use the machine code that OCaml made" OFF)
set(HAXE_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/sources" CACHE PATH "What sources.sh made")
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
# Like the programs of hxcpp
set(CMAKE_MSVC_RUNTIME_LIBRARY MultiThreaded)
set(CMAKE_POLICY_DEFAULT_CMP0091 NEW)
set(MSVC_STATIC_RUNTIME ON CACHE BOOL "" FORCE)
set(CMAKE_POLICY_VERSION_MINIMUM 3.5)

if(EMSCRIPTEN)
	# Like the programs of hxcpp
	add_compile_options(-pthread -fwasm-exceptions)
endif()

set(BUILD_SHARED_LIBS OFF)
set(BUILD_TESTING OFF)
set(LIBUV_BUILD_SHARED OFF CACHE BOOL "" FORCE)
set(LIBUV_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(ZLIB_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(PCRE2_BUILD_PCRE2GREP OFF CACHE BOOL "" FORCE)
set(PCRE2_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(MBEDTLS_FATAL_WARNINGS OFF CACHE BOOL "" FORCE)
set(ENABLE_PROGRAMS OFF CACHE BOOL "" FORCE)
set(ENABLE_TESTING OFF CACHE BOOL "" FORCE)
set(MBEDTLS_USER_CONFIG_FILE "${CMAKE_CURRENT_SOURCE_DIR}/mbedtls_config.h" CACHE FILEPATH "" FORCE)
FetchContent_Declare(zlib URL https://github.com/madler/zlib/releases/download/v1.3.1/zlib-1.3.1.tar.gz)
FetchContent_Declare(pcre2 URL https://github.com/PCRE2Project/pcre2/releases/download/pcre2-10.44/pcre2-10.44.tar.gz)
FetchContent_Declare(mbedtls URL https://github.com/Mbed-TLS/mbedtls/archive/refs/tags/v2.28.9.tar.gz)
FetchContent_MakeAvailable(zlib pcre2 mbedtls)
add_subdirectory("${HAXE_SOURCES}/luv/libuv" libuv EXCLUDE_FROM_ALL)

if(EMSCRIPTEN)
	# libuv doesn't know browsers. Only macros that ask for eval.luv need it, these are enough to link.
	set(uv "${HAXE_SOURCES}/luv/libuv/src/unix")
	target_sources(uv_a PRIVATE emscripten.c "${uv}/posix-hrtime.c" "${uv}/posix-poll.c" "${uv}/no-fsevents.c" "${uv}/no-proctitle.c")
	target_compile_definitions(uv_a PUBLIC __GNU__)
endif()

set(runtime "${HAXE_SOURCES}/ocaml/runtime")
set(otherlibs "${HAXE_SOURCES}/ocaml/otherlibs")
set(names startup_aux freelist major_gc minor_gc memory alloc globroots signals printexc backtrace compare ints
	eventlog floats str array io extern intern hash sys meta parsing gc_ctrl md5 obj lexing callback debugger weak
	compact finalise custom dynlink afl bigarray memprof domain skiplist codefrag misc)
if(HAXE_NATIVE)
	list(APPEND names startup_nat fail_nat roots_nat signals_nat backtrace_nat dynlink_nat clambda_checks)
	include("${HAXE_SOURCES}/config.cmake")
	if(MSVC)
		set(OCAML_system win64)
		set(assembly "${runtime}/amd64nt.asm")
		enable_language(ASM_MASM)
		set_source_files_properties("${assembly}" PROPERTIES COMPILE_OPTIONS "/I${runtime}")
	else()
		set(assembly "${runtime}/${OCAML_architecture}.S")
		enable_language(ASM)
	endif()
	set(program "${HAXE_SOURCES}/haxe.o" "${assembly}")
	set_source_files_properties("${HAXE_SOURCES}/haxe.o" PROPERTIES EXTERNAL_OBJECT TRUE GENERATED TRUE)
else()
	list(APPEND names interp stacks fix_code startup_byt roots_byt fail_byt signals_byt backtrace_byt)
	set(program "${HAXE_SOURCES}/haxe.c")
endif()
if(WIN32)
	list(APPEND names win32)
	file(GLOB unix "${otherlibs}/win32unix/*.c")
else()
	list(APPEND names unix)
	file(GLOB unix "${otherlibs}/unix/*.c")
endif()
list(TRANSFORM names PREPEND "${runtime}/")
list(TRANSFORM names APPEND ".c")

file(GLOB ctypes "${HAXE_SOURCES}/ctypes/*.c")
file(GLOB sha "${HAXE_SOURCES}/sha/*.c")
set(libs "${CMAKE_CURRENT_SOURCE_DIR}/../libs")

add_library(haxe STATIC
	libhaxe.c
	${program}
	${names}
	${unix}
	"${otherlibs}/systhreads/st_stubs.c"
	"${otherlibs}/str/strstubs.c"
	"${HAXE_SOURCES}/integers/unsigned_stubs.c"
	${ctypes}
	${sha}
	"${HAXE_SOURCES}/luv/c_generated_functions.c"
	"${HAXE_SOURCES}/luv/helpers.c"
	"${libs}/extc/extc_stubs.c"
	"${libs}/extc/process_stubs.c"
	"${libs}/objsize/c_objsize.c"
	"${libs}/pcre2/pcre2_stubs.c"
	"${libs}/mbedtls/mbedtls_stubs.c"
	$<TARGET_OBJECTS:uv_a>
	$<TARGET_OBJECTS:zlibstatic>
	$<TARGET_OBJECTS:pcre2-8-static>
	$<TARGET_OBJECTS:mbedtls>
	$<TARGET_OBJECTS:mbedx509>
	$<TARGET_OBJECTS:mbedcrypto>
)
target_include_directories(haxe PRIVATE "${runtime}" "${HAXE_SOURCES}/ctypes" "${HAXE_SOURCES}/integers"
	"${HAXE_SOURCES}/luv" "${HAXE_SOURCES}/luv/libuv/include" "${zlib_SOURCE_DIR}" "${zlib_BINARY_DIR}" "${pcre2_BINARY_DIR}"
	"${mbedtls_SOURCE_DIR}/include")
if(WIN32)
	set_source_files_properties(${names} ${unix} "${otherlibs}/systhreads/st_stubs.c" libhaxe.c PROPERTIES
		COMPILE_DEFINITIONS "UNICODE;_UNICODE;WINDOWS_UNICODE=1")
endif()
target_compile_definitions(haxe PRIVATE CAML_NAME_SPACE CAML_INTERNALS CAMLDLLIMPORT= PCRE2_STATIC)
if(HAXE_NATIVE)
	target_compile_definitions(haxe PRIVATE NATIVE_CODE TARGET_${OCAML_architecture} MODEL_${OCAML_model} SYS_${OCAML_system})
endif()
if(IOS)
	target_compile_definitions(haxe PRIVATE HAXE_IOS)
endif()
if(MSVC)
	target_include_directories(haxe BEFORE PRIVATE msvc)
	target_compile_options(haxe PRIVATE $<$<COMPILE_LANGUAGE:C>:/w>)
	# What the other compilers have in unistd.h. extern.c has its own function with the name of one in there.
	set(needs_io ${names} ${unix} ${sha})
	list(REMOVE_ITEM needs_io "${runtime}/extern.c")
	set_property(SOURCE ${needs_io} APPEND PROPERTY COMPILE_OPTIONS /FIio.h)
	set_property(SOURCE "${runtime}/floats.c" APPEND PROPERTY COMPILE_OPTIONS /FIlocale.h)
	set_property(SOURCE ${ctypes} "${HAXE_SOURCES}/luv/c_generated_functions.c" "${HAXE_SOURCES}/luv/helpers.c"
		APPEND PROPERTY COMPILE_OPTIONS /FIcomplex.h)
else()
	# OCaml reads the header of a value with an index that overflows, newer versions of Clang break that without the last one
	target_compile_options(haxe PRIVATE -w -fno-strict-aliasing -fno-strict-overflow)
	# New versions of GCC and Clang are stricter than OCaml 4.14 and its libraries
	target_compile_options(haxe PRIVATE $<$<COMPILE_LANGUAGE:C>:-std=gnu17 -Wno-incompatible-pointer-types -Wno-int-conversion
		-Wno-implicit-function-declaration>)
endif()

add_executable(test test/test.c)
set_target_properties(test PROPERTIES MACOSX_BUNDLE OFF)
target_link_libraries(test haxe)
if(WIN32)
	target_link_libraries(test ws2_32 crypt32 bcrypt iphlpapi userenv psapi dbghelp ole32 shell32 version)
elseif(EMSCRIPTEN)
	target_link_options(test PRIVATE -pthread -fwasm-exceptions --profiling-funcs -sALLOW_MEMORY_GROWTH -sSTACK_SIZE=5MB -sNODERAWFS -sEXIT_RUNTIME)
elseif(APPLE)
	target_link_libraries(test "-framework CoreFoundation" "-framework CoreServices" "-framework Security")
elseif(ANDROID)
	target_link_libraries(test m dl)
else()
	target_link_libraries(test m dl pthread)
endif()
