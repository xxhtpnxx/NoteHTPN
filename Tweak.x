// NoteHTPN — trình soạn thảo văn bản nổi trên SpringBoard
// Rootless (Dopamine / palera1n), iOS 15–16.

#import <UIKit/UIKit.h>
#import "Sources/NHEditorViewController.h"
#import "Sources/NHStyle.h"

@interface SpringBoard : UIApplication
@end

#pragma mark - Cửa sổ cho chạm xuyên

// Chỉ nhận chạm trên nút nổi và màn hình soạn thảo; vùng trống chạm xuyên xuống SpringBoard.
@interface NHPassthroughWindow : UIWindow
@end

@implementation NHPassthroughWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (hit == self || hit == self.rootViewController.view) return nil;
    return hit;
}
@end

#pragma mark - Nút nổi

@interface NHFloatingController : UIViewController
@property (nonatomic, strong) UIButton *bubble;
@end

@implementation NHFloatingController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.clearColor;

    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = CGRectMake(self.view.bounds.size.width - 72, 240, 56, 56);
    b.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    b.backgroundColor = NHAccent();
    b.tintColor = UIColor.whiteColor;
    b.layer.cornerRadius = 28;
    b.layer.shadowColor = UIColor.blackColor.CGColor;
    b.layer.shadowOpacity = 0.28;
    b.layer.shadowRadius = 8;
    b.layer.shadowOffset = CGSizeMake(0, 4);
    b.accessibilityLabel = @"Mở NoteHTPN";
    [b setImage:[UIImage systemImageNamed:@"square.and.pencil"
                        withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:22 weight:UIImageSymbolWeightSemibold]]
       forState:UIControlStateNormal];
    [b addTarget:self action:@selector(openEditor) forControlEvents:UIControlEventTouchUpInside];
    [b addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)]];
    self.bubble = b;
    [self.view addSubview:b];
}

- (void)drag:(UIPanGestureRecognizer *)g {
    CGPoint t = [g translationInView:self.view];
    CGPoint c = CGPointMake(self.bubble.center.x + t.x, self.bubble.center.y + t.y);
    [g setTranslation:CGPointZero inView:self.view];
    self.bubble.center = c;
    if (g.state == UIGestureRecognizerStateEnded || g.state == UIGestureRecognizerStateCancelled) {
        CGSize s = self.view.bounds.size;
        UIEdgeInsets in = self.view.safeAreaInsets;
        CGFloat x = (c.x < s.width / 2) ? 38 : s.width - 38;
        CGFloat y = MIN(MAX(c.y, in.top + 38), s.height - in.bottom - 38);
        [UIView animateWithDuration:0.25 animations:^{ self.bubble.center = CGPointMake(x, y); }];
    }
}

- (void)openEditor {
    if (self.presentedViewController) return;
    [self.view.window makeKeyWindow]; // để bàn phím gõ được
    NHEditorViewController *e = [NHEditorViewController new];
    e.modalPresentationStyle = UIModalPresentationPageSheet;
    e.presentationController.delegate = e;
    __weak typeof(self) weakSelf = self;
    e.onClose = ^{ [weakSelf restoreKeyWindow]; };
    self.bubble.hidden = YES;
    [self presentViewController:e animated:YES completion:nil];
}

// Trả quyền key window cho SpringBoard để không ảnh hưởng Spotlight, bàn phím hệ thống…
- (void)restoreKeyWindow {
    self.bubble.hidden = NO;
    UIWindow *mine = self.view.window;
    for (UIWindow *w in mine.windowScene.windows) {
        if (w != mine && !w.hidden && w.windowLevel == UIWindowLevelNormal) { [w makeKeyWindow]; break; }
    }
}

@end

#pragma mark - Gắn vào SpringBoard

static NHPassthroughWindow *nhWindow;

static void NHSetup(void) {
    if (nhWindow) return;
    UIWindowScene *scene = nil;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:UIWindowScene.class]) { scene = (UIWindowScene *)s; break; }
    }
    if (!scene) return;
    nhWindow = [[NHPassthroughWindow alloc] initWithWindowScene:scene];
    nhWindow.frame = scene.coordinateSpace.bounds;
    nhWindow.windowLevel = UIWindowLevelAlert + 1;
    nhWindow.backgroundColor = UIColor.clearColor;
    nhWindow.rootViewController = [NHFloatingController new];
    nhWindow.hidden = NO;
}

%hook SpringBoard
- (void)applicationDidFinishLaunching:(id)application {
    %orig;
    // Dựng giao diện bất đồng bộ — không bao giờ chặn luồng chính lúc SpringBoard khởi động
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        NHSetup();
    });
}
%end
