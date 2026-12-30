#!/bin/bash
# Makes libhaxe/out/libhaxe.a, with the compiler and every library it needs in it. Needs "make haxe" first.
set -e
cd "$(dirname "$0")/.."

dune build --workspace dune-workspace.dev libhaxe/haxe_embed.exe.o

rm -rf libhaxe/out
mkdir -p libhaxe/out/parts
cd libhaxe/out/parts

where=$(ocamlfind ocamlc -where | tr -d '\r')
${CC:-gcc} -O2 -I"$where" -c ../../libhaxe.c -o libhaxe.o
cp ../../../_build/default/libhaxe/haxe_embed.exe.o haxe.o
chmod u+w haxe.o

# The C parts of the OCaml libraries, then the C libraries
{
	find ../../../_build/default/libs -name 'lib*.a'
	printf '%s\n' "$where"/lib{unix,threadsnat,camlstr,asmrun}.a
	for library in luv sha; do
		ocamlfind query -r -format %d $library 2>/dev/null
	done | tr -d '\r' | sort -u | while read -r folder; do
		[ "$folder" -ef "$where" ] || find "$folder" -maxdepth 1 -name 'lib*.a'
	done
	for library in pcre2-8 z mbedtls mbedx509 mbedcrypto; do
		${CC:-gcc} -print-file-name=lib$library.a
	done
} | tr -d '\r' > list

count=0
script="create libhaxe.a
addmod libhaxe.o
addmod haxe.o"
while read -r file; do
	count=$((count + 1))
	cp "$file" $count.a
	script="$script
addlib $count.a"
done < list
printf '%s\nsave\nend\n' "$script" | ar -M
strip --strip-debug libhaxe.a
ranlib libhaxe.a

cp libhaxe.a ../../libhaxe.h ..
cd ..
cat parts/list
rm -rf parts
ls -l
