#import "NHStore.h"
#import "NHStyle.h"

#define NH_DIR @"/var/mobile/Documents/NoteHTPN"

@implementation NHDoc
@end

@implementation NHStore {
    NSMutableArray<NHDoc *> *_docs;
}

+ (instancetype)shared {
    static NHStore *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [NHStore new]; });
    return s;
}

- (instancetype)init {
    if ((self = [super init])) {
        [[NSFileManager defaultManager] createDirectoryAtPath:NH_DIR withIntermediateDirectories:YES attributes:nil error:nil];
        _docs = [NSMutableArray array];
        NSArray *raw = [NSArray arrayWithContentsOfFile:[self indexPath]];
        for (NSDictionary *d in raw) {
            if (![d isKindOfClass:NSDictionary.class]) continue;
            NHDoc *doc = [NHDoc new];
            doc.docID = d[@"id"];
            doc.title = d[@"title"] ?: @"";
            doc.updated = d[@"updated"] ?: [NSDate date];
            if (doc.docID.length) [_docs addObject:doc];
        }
        if (_docs.count == 0) [self createSample];
    }
    return self;
}

- (NSString *)indexPath { return [NH_DIR stringByAppendingPathComponent:@"index.plist"]; }

- (NSString *)bodyPath:(NHDoc *)d {
    return [NH_DIR stringByAppendingPathComponent:[d.docID stringByAppendingPathExtension:@"rtf"]];
}

- (NSArray<NHDoc *> *)docs { return [_docs copy]; }

- (void)writeIndex {
    [_docs sortUsingComparator:^NSComparisonResult(NHDoc *a, NHDoc *b) { return [b.updated compare:a.updated]; }];
    NSMutableArray *arr = [NSMutableArray array];
    for (NHDoc *d in _docs) [arr addObject:@{ @"id": d.docID, @"title": d.title ?: @"", @"updated": d.updated }];
    [arr writeToFile:[self indexPath] atomically:YES];
}

- (NHDoc *)createDoc {
    NHDoc *d = [NHDoc new];
    d.docID = [[NSUUID UUID] UUIDString];
    d.title = @"";
    d.updated = [NSDate date];
    [_docs insertObject:d atIndex:0];
    [self writeIndex];
    return d;
}

- (void)deleteDoc:(NHDoc *)doc {
    [[NSFileManager defaultManager] removeItemAtPath:[self bodyPath:doc] error:nil];
    [_docs removeObject:doc];
    [self writeIndex];
}

- (NSAttributedString *)bodyForDoc:(NHDoc *)doc {
    NSData *data = [NSData dataWithContentsOfFile:[self bodyPath:doc]];
    if (!data) return [[NSAttributedString alloc] initWithString:@""];
    NSAttributedString *s = [[NSAttributedString alloc] initWithData:data
                                                             options:@{ NSDocumentTypeDocumentAttribute: NSRTFTextDocumentType }
                                                  documentAttributes:nil
                                                               error:nil];
    return s ?: [[NSAttributedString alloc] initWithString:@""];
}

- (void)saveDoc:(NHDoc *)doc title:(NSString *)title body:(NSAttributedString *)body {
    doc.title = title ?: @"";
    doc.updated = [NSDate date];
    NSData *data = [body dataFromRange:NSMakeRange(0, body.length)
                    documentAttributes:@{ NSDocumentTypeDocumentAttribute: NSRTFTextDocumentType }
                                 error:nil];
    if (data) [data writeToFile:[self bodyPath:doc] atomically:YES];
    [self writeIndex];
}

#pragma mark - Văn bản mẫu

- (void)createSample {
    NSMutableAttributedString *s = [NSMutableAttributedString new];
    void (^add)(NSString *, NSDictionary *) = ^(NSString *t, NSDictionary *a) {
        [s appendAttributedString:[[NSAttributedString alloc] initWithString:t attributes:a]];
    };
    NSDictionary *body = NHBodyAttrs();
    NSMutableDictionary *bold = [body mutableCopy];
    bold[NSFontAttributeName] = NHFontWithTrait(NHBodyFont(), UIFontDescriptorTraitBold, YES);
    NSMutableDictionary *under = [body mutableCopy];
    under[NSUnderlineStyleAttributeName] = @(NSUnderlineStyleSingle);
    NSDictionary *h2 = @{ NSFontAttributeName: NHH2Font(), NSForegroundColorAttributeName: NHAccent() };

    add(@"Ngày 20/12, cả nhóm thống nhất ", body);
    add(@"ra mắt bản thử nghiệm", bold);
    add(@" vào đầu tháng 1.\n", body);
    add(@"Việc cần làm\n", h2);
    add(@"• Hoàn thiện giao diện soạn thảo\n• Kiểm tra xuất PDF và Word\n• Gửi bản nháp cho cả nhóm\n", body);
    add(@"Người phụ trách: ", body);
    add(@"Minh", under);
    add(@".", body);

    NHDoc *d = [self createDoc];
    [self saveDoc:d title:@"Biên bản họp nhóm" body:NHPrepareForStorage(s)];
}

@end
