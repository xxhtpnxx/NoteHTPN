#import "NHAppDelegate.h"
#import "Sources/NHEditorViewController.h"

@implementation NHAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleLight; // luôn nền trắng sáng
    self.window.rootViewController = [NHEditorViewController new];
    [self.window makeKeyAndVisible];
    return YES;
}

@end
