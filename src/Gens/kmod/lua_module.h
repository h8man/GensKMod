#ifndef KMOD_LUA_MODULE_H
#define KMOD_LUA_MODULE_H

#include <windows.h>

#define LUA_MODULE_DEFAULT_INSTRUCTION_COUNT 10000

typedef enum LuaModuleState
{
	LUA_MODULE_STATE_CLOSED,
	LUA_MODULE_STATE_READY,
	LUA_MODULE_STATE_RUNNING,
	LUA_MODULE_STATE_STOPPING,
	LUA_MODULE_STATE_ABORTING
} LuaModuleState;

#ifdef __cplusplus
extern "C" {
#endif

BOOL lua_module_init(void);
void lua_module_close(void);
void lua_module_pre_update(void);
LuaModuleState lua_module_get_state(void);
BOOL lua_module_should_stop(void);
BOOL lua_module_get_current_script(char *buffer, DWORD bufferSize);
BOOL lua_module_run(const char *buff, const char *tag);
BOOL lua_module_stop(void);
BOOL lua_module_abort(void);
void lua_module_update(int instructionCount);

#ifdef __cplusplus
}
#endif

#endif
