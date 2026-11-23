#ifndef KMOD_CONFIG_H
#define KMOD_CONFIG_H

#define KMOD_LUA_INSTRUCTION_COUNT_MIN 1000U
#define KMOD_LUA_MODULE_DEFAULT_INSTRUCTION_COUNT 10000U
#define KMOD_LUA_INSTRUCTION_COUNT_MAX 1000000U

struct ConfigKMod_struct {
	BOOL	bAutoWatch;
	BOOL	Spy;
	BOOL	SpyReg;
	BOOL	SpySpr;
	BOOL	SpyRW;
	BOOL	SpyDMA;
	BOOL	CDBios;
	BOOL	noCDBSTAT;
	BOOL	noCDCSTAT;
	BOOL	bBluePause;
	BOOL	pausedAtStart;
	BOOL	singleInstance;
	BOOL	Special;
	BOOL	RawShots;
	BOOL	useGDB;
	unsigned int gdb_m68kport;
	unsigned int gdb_s68kport;
	unsigned int gdb_msh2port;
	unsigned int gdb_ssh2port;
	unsigned int luaInstructionCount;
	char	logfile[MAX_PATH];
};



#ifdef __cplusplus
extern "C" {
#endif

extern struct ConfigKMod_struct KConf;
extern int AutoShot_KMod;
extern int AutoPause_KMod;
extern BOOL	EnabledChannels[6];

void Config_KMod( );
void LoadConfig_KMod();

#ifdef __cplusplus
};
#endif

#endif //KMOD_CONFIG_H