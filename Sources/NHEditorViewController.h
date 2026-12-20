// NHEditorViewController.h — màn hình soạn thảo của NoteHTPN
#import <UIKit/UIKit.h>

@interface NHEditorViewController : UIViewController <UITextViewDelegate, UIAdaptivePresentationControllerDelegate>
/// Gọi khi màn hình soạn thảo đóng (bấm X hoặc vuốt xuống)
@property (nonatomic, copy) void (^onClose)(void);
@end
