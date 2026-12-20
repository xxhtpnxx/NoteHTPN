// NHStore.h — lưu trữ văn bản trong /var/mobile/Documents/NoteHTPN
#import <Foundation/Foundation.h>

@interface NHDoc : NSObject
@property (nonatomic, copy) NSString *docID;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDate *updated;
@end

@interface NHStore : NSObject
+ (instancetype)shared;
/// Mới sửa nhất đứng đầu
@property (nonatomic, readonly) NSArray<NHDoc *> *docs;
- (NHDoc *)createDoc;
- (void)deleteDoc:(NHDoc *)doc;
- (NSAttributedString *)bodyForDoc:(NHDoc *)doc;
- (void)saveDoc:(NHDoc *)doc title:(NSString *)title body:(NSAttributedString *)body;
@end
