#import <UIKit/UIKit.h>

static UIWindow* getActiveWindow() {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *windowScene = (UIWindowScene *)scene;
            for (UIWindow *window in windowScene.windows) {
                if (window.isKeyWindow) {
                    return window;
                }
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
    UIWindow *window = getActiveWindow();
    if (!window) return;
    
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"GTA V RP"
                                                                   message:@"Drop Money Activated!"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [window.rootViewController presentViewController:alert animated:YES completion:nil];
}
@end

__attribute__((constructor))
static void initialize() {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIWindow *mainWindow = getActiveWindow();
        if (!mainWindow) return;
        
        UIButton *dropBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        dropBtn.frame = CGRectMake(20, 100, 120, 40);
        dropBtn.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.7];
        [dropBtn setTitle:@"Drop Money" forState:UIControlStateNormal];
        [dropBtn setTitleColor:[UIColor greenColor] forState:UIControlStateNormal];
        dropBtn.layer.cornerRadius = 8.0;
        [dropBtn addTarget:[MenuHandler class] action:@selector(dropMoneyTapped) forControlEvents:UIControlEventTouchUpInside];
        [mainWindow addSubview:dropBtn];
    });
}
