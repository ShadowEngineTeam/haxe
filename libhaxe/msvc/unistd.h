/* The types that ctypes needs and MSVC doesn't have, like in MinGW. */
#pragma once

#include <stdint.h>
#include <sys/types.h>

#ifndef _SSIZE_T_DEFINED
#define _SSIZE_T_DEFINED
#define _SSIZE_T_
typedef intptr_t ssize_t;
#endif

typedef unsigned short _mode_t;
typedef intptr_t _pid_t;
typedef uintptr_t _sigset_t;
typedef unsigned int useconds_t;
