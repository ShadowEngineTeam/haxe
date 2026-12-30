#!/bin/bash
# Makes libhaxe/sources, what CMake builds libhaxe from. Needs "make haxe" first, and luv installed with --keep-build-dir.
# They only work for the same kind of system and the same amount of bits, but not only for the same processor.
set -e
cd "$(dirname "$0")/.."

dune build --workspace dune-workspace.dev libhaxe/haxe_embed.exe.o libhaxe/haxe_embed.bc.c

out=libhaxe/sources
temp=$out/temp
rm -rf $out
mkdir -p $temp $out/{ctypes,integers,sha,luv,ocaml/otherlibs}

opam source ocaml-base-compiler.$(ocamlfind ocamlc -version | tr -d '\r') --dir=$temp/ocaml-base-compiler
for package in ctypes integers sha luv; do
	opam source $package.$(opam list --installed --short --columns=version $package | tr -d '\r ') --dir=$temp/$package
done

cp _build/default/libhaxe/haxe_embed.exe.o $out/haxe.o
chmod u+w $out/haxe.o
strip -S $out/haxe.o
cp _build/default/libhaxe/haxe_embed.bc.c $out/haxe.c
ocamlfind ocamlc -config | tr -d '\r' | sed -n -E 's/^(architecture|model|system): (.*)/set(OCAML_\1 \2)/p' > $out/config.cmake
cp $temp/ctypes/src/ctypes/*.{c,h} $out/ctypes
cp $temp/integers/src/*.{c,h} $out/integers
find $temp/sha -name '*.[ch]' -not -path '*test*' -exec cp {} $out/sha \;
cp $temp/luv/src/c/{helpers.c,helpers.h,shims.h,windows_version.h} $out/luv
cp -r $temp/luv/src/c/vendor/libuv $out/luv
cp "$(opam var prefix | tr -d '\r')"/.opam-switch/build/luv.*/_build/default/src/c/c_generated_functions.c $out/luv

# The runtime of OCaml, with the settings of the compiler that's installed
runtime=$out/ocaml/runtime
cp -r $temp/ocaml-base-compiler/runtime $out/ocaml
cp "$(ocamlfind ocamlc -where | tr -d '\r')"/caml/*.h $runtime/caml
sed -n -e '/^  /s/ \([A-Z]\)/ \&\&lbl_\1/gp' -e '/^}/q' $runtime/caml/instruct.h > $runtime/caml/jumptbl.h
printf '#define OCAML_STDLIB_DIR T("ocaml")\n#define HOST "libhaxe"\n' > $runtime/build_config.h
# This GCC function doesn't exist on ARM64 Windows
perl -pi -e 's/^#elif defined\(__MINGW64__\)/#elif !defined(__aarch64__) && defined(__MINGW64__)/' $runtime/caml/fail.h
# What the systems without an OCaml compiler don't have
perl -pi -e '
	s/^(#define HAS_(UNISTD|DIRENT|REWINDDIR|GETTIMEOFDAY|MKSTEMP|TRUNCATE) 1)/#ifndef _MSC_VER\n$1\n#endif/;
	s/^(#define HAS_GETAUXVAL 1)/#if !defined(__EMSCRIPTEN__) && !defined(__APPLE__)\n$1\n#endif/;
	s/^(#define HAS_POSIX_SPAWN 1)/#ifndef __ANDROID__\n$1\n#endif/;
	s/^(#define HAS_(__)?SECURE_GETENV 1)/#if !defined(__ANDROID__) && !defined(__APPLE__)\n$1\n#endif/;
	s/^(#define HAS_(DUP3|EXECVPE|GETHOSTBYNAME_R|GETHOSTBYADDR_R|PIPE2|ACCEPT4|STRTOD_L|HUGE_PAGES) .*)/#ifndef __APPLE__\n$1\n#endif/;
	s/^(#define HAS_NANOSECOND_STAT 1)/#ifdef __APPLE__\n#define HAS_NANOSECOND_STAT 2\n#else\n$1\n#endif/;
	s/^(#define HAS_LOCALE_H 1)/$1\n#ifdef __APPLE__\n#define HAS_XLOCALE_H 1\n#endif/;
	s/^(#define HAS_SYSTEM 1)/#ifndef HAXE_IOS\n$1\n#endif/;
	s/^(#define SUPPORTS_(ALIGNED_ATTRIBUTE|TREE_VECTORIZE) 1)/#ifndef _MSC_VER\n$1\n#endif/;
' $runtime/caml/{s,m}.h
awk -f $runtime/gen_domain_state64_inc.awk $runtime/caml/domain_state.tbl > $runtime/domain_state64.inc
curl -fsSL https://raw.githubusercontent.com/ocaml/flexdll/0.43/flexdll.h -o $runtime/flexdll.h

for library in unix win32unix systhreads str; do
	cp -r $temp/ocaml-base-compiler/otherlibs/$library $out/ocaml/otherlibs
done
for file in $(tr -d '\r' < $out/ocaml/otherlibs/win32unix/Makefile | sed -n '/^UNIX_FILES/,/[^\\]$/p' | grep -o '[a-z0-9_]*\.c'); do
	cp $out/ocaml/otherlibs/unix/$file $out/ocaml/otherlibs/win32unix
done
cp $out/ocaml/otherlibs/unix/{cst2constr,socketaddr}.h $out/ocaml/otherlibs/win32unix

# What the test should make
(cd libhaxe/test && HAXE_STD_PATH="${HAXE_STD_PATH:-$PWD/../../std}" ../../haxe --class-path good Main -D project=good --cppia ../sources/good.cppia)
rm -rf $temp
