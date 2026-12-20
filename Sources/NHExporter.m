#import "NHExporter.h"
#import "NHStyle.h"
#import <zlib.h>

typedef NS_ENUM(NSInteger, NHKind) { NHKindP, NHKindH1, NHKindH2, NHKindBullet, NHKindNumber };

@interface NHRun : NSObject
@property (nonatomic, copy) NSString *text;
@property (nonatomic) BOOL bold, italic, underline;
@end
@implementation NHRun
@end

@interface NHPara : NSObject
@property (nonatomic) NHKind kind;
@property (nonatomic, copy) NSString *prefix; // "• " hoặc "1. "
@property (nonatomic, strong) NSArray<NHRun *> *runs;
@end
@implementation NHPara
@end

#pragma mark - Đọc văn bản thành đoạn

static NSArray<NHPara *> *NHParagraphs(NSAttributedString *t) {
    NSMutableArray *out = [NSMutableArray array];
    NSString *s = t.string;
    NSCharacterSet *nl = [NSCharacterSet newlineCharacterSet];
    static NSRegularExpression *num;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ num = [NSRegularExpression regularExpressionWithPattern:@"^\\d+[.)]\\s" options:0 error:nil]; });

    NSUInteger i = 0;
    while (i < s.length) {
        NSRange pr = [s paragraphRangeForRange:NSMakeRange(i, 0)];
        NSUInteger start = pr.location, end = NSMaxRange(pr), cEnd = end;
        while (cEnd > start && [nl characterIsMember:[s characterAtIndex:cEnd - 1]]) cEnd--;
        NSRange content = NSMakeRange(start, cEnd - start);
        NSString *line = [s substringWithRange:content];

        NHPara *p = [NHPara new];
        p.kind = NHKindP;
        p.prefix = @"";
        if ([line hasPrefix:@"• "]) {
            p.kind = NHKindBullet; p.prefix = @"• ";
        } else {
            NSTextCheckingResult *m = [num firstMatchInString:line options:0 range:NSMakeRange(0, line.length)];
            if (m) { p.kind = NHKindNumber; p.prefix = [line substringWithRange:m.range]; }
        }
        if (p.kind == NHKindP && content.length > 0) {
            UIFont *f = [t attribute:NSFontAttributeName atIndex:content.location effectiveRange:NULL];
            if (f.pointSize >= 24) p.kind = NHKindH1;
            else if (f.pointSize >= 20) p.kind = NHKindH2;
        }

        NSRange body = NSMakeRange(content.location + p.prefix.length, content.length - p.prefix.length);
        NSMutableArray *runs = [NSMutableArray array];
        if (body.length > 0) {
            [t enumerateAttributesInRange:body options:0 usingBlock:^(NSDictionary *a, NSRange r, BOOL *stop) {
                UIFont *f = a[NSFontAttributeName];
                UIFontDescriptorSymbolicTraits tr = f.fontDescriptor.symbolicTraits;
                NHRun *run = [NHRun new];
                run.text = [s substringWithRange:r];
                run.bold = (tr & UIFontDescriptorTraitBold) != 0;
                run.italic = (tr & UIFontDescriptorTraitItalic) != 0;
                run.underline = [a[NSUnderlineStyleAttributeName] integerValue] != 0;
                [runs addObject:run];
            }];
        }
        p.runs = runs;
        [out addObject:p];
        if (end <= i) break;
        i = end;
    }
    return out;
}

static BOOL NHIsList(NHPara *p) { return p.kind == NHKindBullet || p.kind == NHKindNumber; }

static NSString *NHJoin(NSArray<NHPara *> *ps, NSString *(^fn)(NHPara *)) {
    NSMutableString *o = [NSMutableString string];
    for (NSUInteger i = 0; i < ps.count; i++) {
        if (i) [o appendString:(NHIsList(ps[i]) && NHIsList(ps[i - 1])) ? @"\n" : @"\n\n"];
        [o appendString:fn(ps[i])];
    }
    [o appendString:@"\n"];
    return o;
}

static NSString *NHPlain(NHPara *p) {
    NSMutableString *o = [NSMutableString stringWithString:p.prefix];
    for (NHRun *r in p.runs) [o appendString:r.text];
    return o;
}

static NSString *NHEscape(NSString *s, BOOL quotes) {
    NSMutableString *m = [s mutableCopy];
    [m replaceOccurrencesOfString:@"&" withString:@"&amp;" options:0 range:NSMakeRange(0, m.length)];
    [m replaceOccurrencesOfString:@"<" withString:@"&lt;" options:0 range:NSMakeRange(0, m.length)];
    [m replaceOccurrencesOfString:@">" withString:@"&gt;" options:0 range:NSMakeRange(0, m.length)];
    if (quotes) [m replaceOccurrencesOfString:@"\"" withString:@"&quot;" options:0 range:NSMakeRange(0, m.length)];
    return m;
}

#pragma mark - Định dạng

static NSString *NHMarkdown(NSArray<NHPara *> *ps) {
    return NHJoin(ps, ^NSString *(NHPara *p) {
        NSMutableString *o = [NSMutableString string];
        switch (p.kind) {
            case NHKindH1: [o appendString:@"# "]; break;
            case NHKindH2: [o appendString:@"## "]; break;
            case NHKindBullet: [o appendString:@"- "]; break;
            case NHKindNumber: [o appendString:p.prefix]; break;
            default: break;
        }
        BOOL heading = p.kind == NHKindH1 || p.kind == NHKindH2;
        for (NHRun *r in p.runs) {
            NSMutableString *t = [r.text mutableCopy];
            for (NSString *c in @[ @"\\", @"*", @"_", @"`" ])
                [t replaceOccurrencesOfString:c withString:[@"\\" stringByAppendingString:c] options:0 range:NSMakeRange(0, t.length)];
            NSString *trim = [t stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
            if (!trim.length || heading || (!r.bold && !r.italic)) { [o appendString:t]; continue; }
            NSRange core = [t rangeOfString:trim];
            NSString *lead = [t substringToIndex:core.location];
            NSString *tail = [t substringFromIndex:NSMaxRange(core)];
            NSString *mark = r.bold && r.italic ? @"***" : r.bold ? @"**" : @"*";
            [o appendFormat:@"%@%@%@%@%@", lead, mark, trim, mark, tail];
        }
        return o;
    });
}

static NSString *NHHTML(NSArray<NHPara *> *ps, NSString *title) {
    NSMutableString *h = [NSMutableString string];
    [h appendFormat:@"<!DOCTYPE html>\n<html lang=\"vi\">\n<head>\n<meta charset=\"utf-8\">\n<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n<title>%@</title>\n<style>body{font:17px/1.65 -apple-system,\"Segoe UI\",Roboto,Arial,sans-serif;max-width:720px;margin:40px auto;padding:0 16px;color:#141832}h1,h2{line-height:1.25}h2{color:#2a45ff}</style>\n</head>\n<body>\n", NHEscape(title, YES)];
    NSString *open = nil;
    for (NHPara *p in ps) {
        NSString *lt = p.kind == NHKindBullet ? @"ul" : p.kind == NHKindNumber ? @"ol" : nil;
        if (open && ![open isEqualToString:lt ?: @""]) { [h appendFormat:@"</%@>\n", open]; open = nil; }
        if (lt && !open) { [h appendFormat:@"<%@>\n", lt]; open = lt; }
        NSMutableString *inner = [NSMutableString string];
        for (NHRun *r in p.runs) {
            NSString *t = NHEscape(r.text, NO);
            if (r.underline) t = [NSString stringWithFormat:@"<u>%@</u>", t];
            if (r.italic) t = [NSString stringWithFormat:@"<em>%@</em>", t];
            if (r.bold) t = [NSString stringWithFormat:@"<strong>%@</strong>", t];
            [inner appendString:t];
        }
        if (!inner.length) [inner appendString:@"<br>"];
        NSString *tag = lt ? @"li" : p.kind == NHKindH1 ? @"h1" : p.kind == NHKindH2 ? @"h2" : @"p";
        [h appendFormat:@"<%@>%@</%@>\n", tag, inner, tag];
    }
    if (open) [h appendFormat:@"</%@>\n", open];
    [h appendString:@"</body>\n</html>\n"];
    return h;
}

#pragma mark - DOCX (zip không nén, tự viết để khỏi cần thư viện)

static void NHPut16(NSMutableData *d, uint16_t v) { uint8_t b[2] = { v & 0xFF, v >> 8 }; [d appendBytes:b length:2]; }
static void NHPut32(NSMutableData *d, uint32_t v) {
    uint8_t b[4] = { v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF };
    [d appendBytes:b length:4];
}

static NSData *NHZip(NSArray<NSArray *> *entries) {
    NSMutableData *out = [NSMutableData data], *cd = [NSMutableData data];
    for (NSArray *e in entries) {
        NSData *name = [e[0] dataUsingEncoding:NSUTF8StringEncoding];
        NSData *data = e[1];
        uint32_t crc = (uint32_t)crc32(0, data.bytes, (uInt)data.length);
        uint32_t off = (uint32_t)out.length;

        NHPut32(out, 0x04034b50); NHPut16(out, 20); NHPut16(out, 0x0800); NHPut16(out, 0);
        NHPut16(out, 0); NHPut16(out, 0x21);
        NHPut32(out, crc); NHPut32(out, (uint32_t)data.length); NHPut32(out, (uint32_t)data.length);
        NHPut16(out, (uint16_t)name.length); NHPut16(out, 0);
        [out appendData:name]; [out appendData:data];

        NHPut32(cd, 0x02014b50); NHPut16(cd, 20); NHPut16(cd, 20); NHPut16(cd, 0x0800); NHPut16(cd, 0);
        NHPut16(cd, 0); NHPut16(cd, 0x21);
        NHPut32(cd, crc); NHPut32(cd, (uint32_t)data.length); NHPut32(cd, (uint32_t)data.length);
        NHPut16(cd, (uint16_t)name.length); NHPut16(cd, 0); NHPut16(cd, 0); NHPut16(cd, 0); NHPut16(cd, 0);
        NHPut32(cd, 0); NHPut32(cd, off);
        [cd appendData:name];
    }
    uint32_t cdOff = (uint32_t)out.length;
    [out appendData:cd];
    NHPut32(out, 0x06054b50); NHPut16(out, 0); NHPut16(out, 0);
    NHPut16(out, (uint16_t)entries.count); NHPut16(out, (uint16_t)entries.count);
    NHPut32(out, (uint32_t)cd.length); NHPut32(out, cdOff); NHPut16(out, 0);
    return out;
}

static NSData *NHDocx(NSArray<NHPara *> *ps) {
    NSMutableString *body = [NSMutableString string];
    for (NHPara *p in ps) {
        BOOL hb = p.kind == NHKindH1 || p.kind == NHKindH2;
        int sz = p.kind == NHKindH1 ? 36 : p.kind == NHKindH2 ? 28 : 24;
        NSString *color = p.kind == NHKindH2 ? @"<w:color w:val=\"2A45FF\"/>" : @"";
        [body appendFormat:@"<w:p><w:pPr><w:spacing w:before=\"%d\" w:after=\"120\"/>%@</w:pPr>",
            hb ? 240 : 0, NHIsList(p) ? @"<w:ind w:left=\"567\" w:hanging=\"283\"/>" : @""];
        NSMutableArray *runs = [NSMutableArray array];
        if (p.prefix.length) { NHRun *r = [NHRun new]; r.text = p.prefix; [runs addObject:r]; }
        [runs addObjectsFromArray:p.runs];
        for (NHRun *r in runs) {
            [body appendFormat:@"<w:r><w:rPr><w:rFonts w:ascii=\"Arial\" w:hAnsi=\"Arial\" w:cs=\"Arial\"/>%@%@%@%@<w:sz w:val=\"%d\"/></w:rPr><w:t xml:space=\"preserve\">%@</w:t></w:r>",
                (r.bold || hb) ? @"<w:b/>" : @"", r.italic ? @"<w:i/>" : @"",
                r.underline ? @"<w:u w:val=\"single\"/>" : @"", color, sz, NHEscape(r.text, YES)];
        }
        [body appendString:@"</w:p>"];
    }
    if (!ps.count) [body appendString:@"<w:p/>"];

    NSString *types = @"<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\"><Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/><Override PartName=\"/word/document.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml\"/></Types>";
    NSString *rels = @"<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\"><Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"word/document.xml\"/></Relationships>";
    NSString *doc = [NSString stringWithFormat:@"<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><w:document xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\"><w:body>%@<w:sectPr><w:pgSz w:w=\"11906\" w:h=\"16838\"/><w:pgMar w:top=\"1134\" w:right=\"1134\" w:bottom=\"1134\" w:left=\"1134\" w:header=\"708\" w:footer=\"708\" w:gutter=\"0\"/></w:sectPr></w:body></w:document>", body];
    return NHZip(@[
        @[ @"[Content_Types].xml", [types dataUsingEncoding:NSUTF8StringEncoding] ],
        @[ @"_rels/.rels", [rels dataUsingEncoding:NSUTF8StringEncoding] ],
        @[ @"word/document.xml", [doc dataUsingEncoding:NSUTF8StringEncoding] ],
    ]);
}

#pragma mark - PDF (chữ thật, bôi chọn được)

static NSData *NHPDF(NSAttributedString *t) {
    UIPrintPageRenderer *r = [UIPrintPageRenderer new];
    UISimpleTextPrintFormatter *f = [[UISimpleTextPrintFormatter alloc] initWithAttributedText:t];
    [r addPrintFormatter:f startingAtPageAtIndex:0];
    CGRect page = CGRectMake(0, 0, 595.2, 841.8); // A4
    CGRect printable = CGRectInset(page, 48, 48);
    [r setValue:[NSValue valueWithCGRect:page] forKey:@"paperRect"];
    [r setValue:[NSValue valueWithCGRect:printable] forKey:@"printableRect"];
    NSMutableData *d = [NSMutableData data];
    UIGraphicsBeginPDFContextToData(d, page, nil);
    for (NSInteger i = 0; i < r.numberOfPages; i++) {
        UIGraphicsBeginPDFPage();
        [r drawPageAtIndex:i inRect:UIGraphicsGetPDFContextBounds()];
    }
    UIGraphicsEndPDFContext();
    return d;
}

#pragma mark - API

@implementation NHExporter

+ (NSArray<NSDictionary<NSString *, NSString *> *> *)formats {
    return @[
        @{ @"ext": @"docx", @"name": @"Word (.docx)" },
        @{ @"ext": @"pdf", @"name": @"PDF (.pdf)" },
        @{ @"ext": @"txt", @"name": @"Văn bản (.txt)" },
        @{ @"ext": @"md", @"name": @"Markdown (.md)" },
        @{ @"ext": @"html", @"name": @"Web (.html)" },
        @{ @"ext": @"rtf", @"name": @"RTF (.rtf)" },
    ];
}

// Ghép tên văn bản làm tiêu đề, đổi chữ về màu đen để in/xuất đúng cả khi máy đang ở chế độ tối.
+ (NSAttributedString *)printable:(NSAttributedString *)text title:(NSString *)title {
    NSMutableAttributedString *m = [NSMutableAttributedString new];
    if (title.length) {
        [m appendAttributedString:[[NSAttributedString alloc] initWithString:[title stringByAppendingString:@"\n"]
                                                                  attributes:@{ NSFontAttributeName: NHH1Font() }]];
    }
    [m appendAttributedString:text];
    NSRange all = NSMakeRange(0, m.length);
    [m enumerateAttribute:NSForegroundColorAttributeName inRange:all options:0 usingBlock:^(UIColor *c, NSRange r, BOOL *stop) {
        [m addAttribute:NSForegroundColorAttributeName value:NHIsAccent(c) ? NHAccent() : UIColor.blackColor range:r];
    }];
    [m enumerateAttribute:NSFontAttributeName inRange:all options:0 usingBlock:^(UIFont *f, NSRange r, BOOL *stop) {
        if (!f) [m addAttribute:NSFontAttributeName value:NHBodyFont() range:r];
    }];
    return m;
}

+ (NSString *)plainText:(NSAttributedString *)text title:(NSString *)title {
    return NHJoin(NHParagraphs([self printable:text title:title]), ^NSString *(NHPara *p) { return NHPlain(p); });
}

+ (NSString *)fileName:(NSString *)title ext:(NSString *)ext {
    NSMutableString *n = [NSMutableString string];
    [title enumerateSubstringsInRange:NSMakeRange(0, title.length) options:NSStringEnumerationByComposedCharacterSequences
                           usingBlock:^(NSString *c, NSRange r, NSRange er, BOOL *stop) {
        unichar u = [c characterAtIndex:0];
        if ([NSCharacterSet.alphanumericCharacterSet characterIsMember:u] || [@" -_" containsString:c]) [n appendString:c];
    }];
    NSString *base = [n stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    if (!base.length) base = @"NoteHTPN";
    return [base stringByAppendingPathExtension:ext];
}

+ (NSURL *)exportText:(NSAttributedString *)text title:(NSString *)title format:(NSString *)ext {
    @try {
        return [self unsafeExport:text title:title format:ext];
    } @catch (NSException *e) {
        NSLog(@"[NoteHTPN] Lỗi xuất %@: %@", ext, e);
        return nil;
    }
}

+ (NSURL *)unsafeExport:(NSAttributedString *)text title:(NSString *)title format:(NSString *)ext {
    NSAttributedString *full = [self printable:text title:title];
    NSArray<NHPara *> *ps = NHParagraphs(full);
    NSData *data = nil;

    if ([ext isEqualToString:@"txt"]) {
        data = [NHJoin(ps, ^NSString *(NHPara *p) { return NHPlain(p); }) dataUsingEncoding:NSUTF8StringEncoding];
    } else if ([ext isEqualToString:@"md"]) {
        data = [NHMarkdown(ps) dataUsingEncoding:NSUTF8StringEncoding];
    } else if ([ext isEqualToString:@"html"]) {
        data = [NHHTML(ps, title.length ? title : @"NoteHTPN") dataUsingEncoding:NSUTF8StringEncoding];
    } else if ([ext isEqualToString:@"docx"]) {
        data = NHDocx(ps);
    } else if ([ext isEqualToString:@"pdf"]) {
        data = NHPDF(full);
    } else if ([ext isEqualToString:@"rtf"]) {
        data = [full dataFromRange:NSMakeRange(0, full.length)
                documentAttributes:@{ NSDocumentTypeDocumentAttribute: NSRTFTextDocumentType }
                             error:nil];
    }
    if (!data.length) return nil;

    // Lưu cố định vào Documents/NoteHTPN/Exports (xem được bằng Filza); hỏng thì dùng thư mục tạm.
    NSString *name = [self fileName:title ext:ext];
    for (NSString *dir in @[ [self exportDirectory], [NSTemporaryDirectory() stringByAppendingPathComponent:@"NoteHTPN-export"] ]) {
        [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *path = [dir stringByAppendingPathComponent:name];
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
        if ([data writeToFile:path atomically:YES]) return [NSURL fileURLWithPath:path];
    }
    return nil;
}

+ (NSString *)exportDirectory { return @"/var/mobile/Documents/NoteHTPN/Exports"; }

+ (NSUInteger)wordCount:(NSString *)s {
    __block NSUInteger n = 0;
    [s enumerateSubstringsInRange:NSMakeRange(0, s.length)
                          options:NSStringEnumerationByWords | NSStringEnumerationSubstringNotRequired
                       usingBlock:^(NSString *w, NSRange r, NSRange er, BOOL *stop) { n++; }];
    return n;
}

@end
