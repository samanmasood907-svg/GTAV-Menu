#import <UIKit/UIKit.h>
#import <dlfcn.h>

typedef void (*nativeInit_t)(uint64_t hash);
typedef void (*nativePush64_t)(uint64_t val);
typedef uint64_t* (*nativeCall_t)(void);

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

static uint64_t floatToArg(float val) {
    FloatInt fi;
    fi.f = val;
    return (uint64_t)fi.u;
}

static void spawnMoneyDrop(void) {
    if (!_nativeInit) {
        void *handle = dlopen("@executable_path/Frameworks/ScriptHookV.dylib", RTLD_LAZY);
        if (!handle) {
            handle = dlopen(NULL, RTLD_LAZY);
        }
        if (handle) {
            _nativeInit = (nativeInit_t)dlsym(handle, "nativeInit");
            _nativePush64 = (nativePush64_t)dlsym(handle, "nativePush64");
            _nativeCall = (nativeCall_t)dlsym(handle, "nativeCall");
        }
    }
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

    // 3. REQUEST_MODEL(prop_money_bag_01)
    uint32_t modelHash = 0x113FD533;
    _nativeInit(0x963D27A58DF860AC);
    _nativePush64(modelHash);
    _nativeCall();

    // 4. CREATE_AMBIENT_PICKUP
    uint32_t pickupHash = 0x1E9A99F8;
    float x = coords->x;
    float y = coords->y + 1.0f;
    float z = coords->z + 0.5f;

    _nativeInit(0x673966A0C0FD7171);
    _nativePush64(pickupHash);
    _nativePush64(floatToArg(x));
    _nativePush64(floatToArg(y));
    _nativePush64(floatToArg(z));
    _nativePush64(0);
    _nativePush64(10000);
    _nativePush64(modelHash);
    _nativePush64(0);
    _nativePush64(1);
    _nativeCall();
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
    spawnMoneyDrop();
}
@end

__attribute__((constructor))
static void initialize(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIWindow *mainWindow = getActiveWindow();
        if (!mainWindow) return;

        UIButton *dropBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        dropBtn.frame = CGRectMake(20, 100, 120, 40);
        dropBtn.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.7];
        [dropBtn setTitle:@"Drop $10,000" forState:UIControlStateNormal];
        [dropBtn setTitleColor:[UIColor greenColor] forState:UIControlStateNormal];
        dropBtn.layer.cornerRadius = 8.0;
        [dropBtn addTarget:[MenuHandler class] action:@selector(dropMoneyTapped) forControlEvents:UIControlEventTouchUpInside];
        [mainWindow addSubview:dropBtn];
    });
}
