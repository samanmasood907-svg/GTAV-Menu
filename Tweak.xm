#import <UIKit/UIKit.h>
#import <dlfcn.h>

typedef void (*nativeInit_t)(uint64_t hash);
typedef void (*nativePush64_t)(uint64_t val);
typedef uint64_t* (*nativeCall_t)(void);
typedef void (*scriptWait_t)(uint32_t time);
typedef void (*scriptRegister_t)(void *module, void (*LP_SCRIPT_MAIN)(void));

typedef struct {
    float x;
    float _pad0;
    float y;
    float _pad1;
    float z;
    float _pad2;
} Vector3;

typedef union {
    float f;
    uint32_t u;
} FloatInt;

static nativeInit_t _nativeInit = NULL;
static nativePush64_t _nativePush64 = NULL;
static nativeCall_t _nativeCall = NULL;
static scriptWait_t _scriptWait = NULL;
static scriptRegister_t _scriptRegister = NULL;

static volatile BOOL shouldDropMoney = NO;
static volatile BOOL isScriptConnected = NO;
static UIButton *globalDropBtn = nil;

static uint64_t floatToArg(float val) {
    FloatInt fi;
    fi.f = val;
    return (uint64_t)fi.u;
}

static void executeDropMoneyInGameThread(void) {
    if (!_nativeInit || !_nativePush64 || !_nativeCall) return;

    // 1. PLAYER_PED_ID()
    _nativeInit(0xD80958FC74E988A6);
    uint64_t *pedRes = _nativeCall();
    if (!pedRes || *pedRes == 0) return;
    uint64_t ped = *pedRes;

    // 2. GET_ENTITY_COORDS(ped, true)
    _nativeInit(0x3FEF770D40960D5A);
    _nativePush64(ped);
    _nativePush64(1);
    Vector3 *coords = (Vector3 *)_nativeCall();
    if (!coords) return;

    float px = coords->x;
    float py = coords->y;
    float pz = coords->z;

    // 3. REQUEST_MODEL(prop_money_bag_01)
    uint32_t modelHash = 0x113FD533;
    _nativeInit(0x963D27A58DF860AC);
    _nativePush64(modelHash);
    _nativeCall();

    int tries = 0;
    while (tries < 50) {
        _nativeInit(0x98A4EB5D89A0C952);
        _nativePush64(modelHash);
        uint64_t *loaded = _nativeCall();
        if (loaded && (*loaded & 0xFF) != 0) {
            break;
        }
        if (_scriptWait) _scriptWait(10);
        tries++;
    }

    // 4. CREATE_AMBIENT_PICKUP ($10,000)
    uint32_t pickupHash = 0x1E9A99F8;
    _nativeInit(0x673966A0C0FD7171);
    _nativePush64(pickupHash);
    _nativePush64(floatToArg(px));
    _nativePush64(floatToArg(py + 1.5f));
    _nativePush64(floatToArg(pz));
    _nativePush64(0);
    _nativePush64(10000);
    _nativePush64(modelHash);
    _nativePush64(0);
    _nativePush64(1);
    _nativeCall();
}

static void ScriptMain(void) {
    isScriptConnected = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (globalDropBtn) {
            globalDropBtn.backgroundColor = [UIColor colorWithRed:0.0 green:0.55 blue:0.0 alpha:0.9];
            [globalDropBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        }
    });

    while (true) {
        if (shouldDropMoney) {
            shouldDropMoney = NO;
            executeDropMoneyInGameThread();
        }
        if (_scriptWait) {
            _scriptWait(0);
        }
    }
}

static void tryRegisterScript(void) {
    if (_scriptRegister) return;
    void *handle = dlopen("@executable_path/Frameworks/ScriptHookV.dylib", RTLD_NOLOAD);
    if (!handle) handle = dlopen("@executable_path/Frameworks/ScriptHookV.dylib", RTLD_LAZY);
    if (!handle) handle = dlopen(NULL, RTLD_LAZY);

    if (handle) {
        _nativeInit = (nativeInit_t)dlsym(handle, "nativeInit");
        _nativePush64 = (nativePush64_t)dlsym(handle, "nativePush64");
        _nativeCall = (nativeCall_t)dlsym(handle, "nativeCall");
        _scriptWait = (scriptWait_t)dlsym(handle, "scriptWait");
        _scriptRegister = (scriptRegister_t)dlsym(handle, "scriptRegister");

        if (_scriptRegister) {
            Dl_info info;
            if (dladdr((void *)tryRegisterScript, &info)) {
                _scriptRegister(info.dli_fbase, ScriptMain);
            }
        }
    }
}

static UIWindow* getActiveWindow(void) {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *windowScene = (UIWindowScene *)scene;
            for (UIWindow *window in windowScene.windows) {
                if (window.isKeyWindow) return window;
            }
            return windowScene.windows.firstObject;
        }
    }
    return nil;
}

@interface MenuHandler : NSObject
+ (void)dropMoneyTapped;
@end

@implementation MenuHandler
+ (void)dropMoneyTapped {
    if (!isScriptConnected) {
        tryRegisterScript();
    }
    shouldDropMoney = YES;
}
@end

__attribute__((constructor))
static void initialize(void) {
    tryRegisterScript();

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        tryRegisterScript();
        UIWindow *mainWindow = getActiveWindow();
        if (!mainWindow) return;

        globalDropBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        globalDropBtn.frame = CGRectMake(20, 100, 130, 42);
        globalDropBtn.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.75];
        [globalDropBtn setTitle:@"Drop $10,000" forState:UIControlStateNormal];
        [globalDropBtn setTitleColor:[UIColor greenColor] forState:UIControlStateNormal];
        globalDropBtn.layer.cornerRadius = 8.0;
        [globalDropBtn addTarget:[MenuHandler class] action:@selector(dropMoneyTapped) forControlEvents:UIControlEventTouchUpInside];
        [mainWindow addSubview:globalDropBtn];
    });
}
