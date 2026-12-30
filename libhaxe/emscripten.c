/* The functions that libuv and OCaml need but a browser doesn't have. */
#include <errno.h>
#include <grp.h>
#include <signal.h>
#include <uv.h>

int uv_cpu_info(uv_cpu_info_t **infos, int *count) { return UV_ENOSYS; }
int uv_exepath(char *buffer, size_t *size) { return UV_ENOSYS; }
int uv_interface_addresses(uv_interface_address_t **addresses, int *count) { return UV_ENOSYS; }
void uv_free_interface_addresses(uv_interface_address_t *addresses, int count) {}
int uv_resident_set_memory(size_t *rss) { return UV_ENOSYS; }
int uv_uptime(double *uptime) { return UV_ENOSYS; }
uint64_t uv_get_available_memory(void) { return 0; }
uint64_t uv_get_constrained_memory(void) { return 0; }
uint64_t uv_get_free_memory(void) { return 0; }
uint64_t uv_get_total_memory(void) { return 0; }

void uv_loadavg(double average[3])
{
	average[0] = average[1] = average[2] = 0;
}

int initgroups(const char *user, gid_t group)
{
	errno = ENOSYS;
	return -1;
}

int sigsuspend(const sigset_t *mask)
{
	errno = ENOSYS;
	return -1;
}
