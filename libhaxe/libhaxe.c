#include "libhaxe.h"

#include <stdlib.h>
#include <string.h>

#define CAML_NAME_SPACE
#include <caml/alloc.h>
#include <caml/callback.h>
#include <caml/memory.h>
#include <caml/mlvalues.h>

static char *copy(const char *text)
{
	size_t size = strlen(text) + 1;
	char *result = malloc(size);
	if (result != NULL)
		memcpy(result, text, size);
	return result;
}

void haxe_init(void)
{
#ifdef _WIN32
	static wchar_t *argv[] = {L"haxe", NULL};
#else
	static char *argv[] = {"haxe", NULL};
#endif
	caml_startup(argv);
}

int haxe_compile(const char *hxml, char **messages)
{
	CAMLparam0();
	CAMLlocal2(text, result);

	text = caml_copy_string(hxml);
	result = caml_callback_exn(*caml_named_value("haxe_compile"), text);
	if (Is_exception_result(result))
	{
		*messages = copy("The compiler crashed");
		CAMLreturnT(int, 0);
	}

	*messages = copy(String_val(Field(result, 1)));
	CAMLreturnT(int, Bool_val(Field(result, 0)));
}

void haxe_free(char *messages)
{
	free(messages);
}

#ifdef _WIN32
/* OCaml loads plugins with flexdll, which only works in programs that its own linker made. */
void *flexdll_dlopen(const char *file, int mode) { return NULL; }
void *flexdll_wdlopen(const wchar_t *file, int mode) { return NULL; }
void *flexdll_dlsym(void *handle, const char *name) { return NULL; }
void flexdll_dlclose(void *handle) {}
char *flexdll_dlerror(void) { return "Plugins aren't supported in libhaxe"; }
void flexdll_dump_exports(void *handle) {}
#endif
