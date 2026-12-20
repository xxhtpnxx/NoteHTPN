// NHExporter.h — xuất văn bản ra docx, pdf, txt, md, html, rtf
#import <UIKit/UIKit.h>

@interface NHExporter : NSObject
/// Mỗi phần tử: @{@"ext": @"docx", @"name": @"Word (.docx)"}
+ (NSArray<NSDictionary<NSString *, NSString *> *> *)formats;
/// Tạo file tạm và trả về URL để chia sẻ; nil nếu lỗi.
+ (NSURL *)exportText:(NSAttributedString *)text title:(NSString *)title format:(NSString *)ext;
/// Chữ thuần (có cả tên văn bản) để copy
+ (NSString *)plainText:(NSAttributedString *)text title:(NSString *)title;
/// Thư mục lưu file đã xuất
+ (NSString *)exportDirectory;
+ (NSUInteger)wordCount:(NSString *)s;
@end
