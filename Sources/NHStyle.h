// NHStyle.h — màu, font và tiện ích dùng chung cho NoteHTPN
#import <UIKit/UIKit.h>

static inline UIColor *NHRGB(uint32_t hex) {
    return [UIColor colorWithRed:((hex >> 16) & 0xFF) / 255.0
                           green:((hex >> 8) & 0xFF) / 255.0
                            blue:(hex & 0xFF) / 255.0
                           alpha:1];
}

// Xanh cobalt chủ đạo (#2A45FF)
static inline UIColor *NHAccent(void) { return NHRGB(0x2A45FF); }

static inline UIColor *NHDynamic(uint32_t light, uint32_t dark) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return tc.userInterfaceStyle == UIUserInterfaceStyleDark ? NHRGB(dark) : NHRGB(light);
    }];
}

static inline UIColor *NHBackground(void) { return NHDynamic(0xFFFFFF, 0x0C1020); }
static inline UIColor *NHSoft(void)       { return NHDynamic(0xEEF0F7, 0x1D2557); }
static inline UIColor *NHChip(void)       { return NHDynamic(0xF6F7FB, 0x151A30); }
static inline UIColor *NHCard(void)       { return NHDynamic(0xFFFFFF, 0x151A30); }
static inline UIColor *NHLine(void)       { return NHDynamic(0xDDE1EE, 0x262D4D); }
static inline UIColor *NHMuted(void)      { return NHDynamic(0x5D6385, 0x9AA1C4); }

static inline UIFont *NHBodyFont(void) { return [UIFont systemFontOfSize:17]; }
static inline UIFont *NHH1Font(void)   { return [UIFont systemFontOfSize:26 weight:UIFontWeightBold]; }
static inline UIFont *NHH2Font(void)   { return [UIFont systemFontOfSize:21 weight:UIFontWeightSemibold]; }

static inline BOOL NHIsAccent(UIColor *c) {
    CGFloat r, g, b, a;
    if (!c || ![c getRed:&r green:&g blue:&b alpha:&a]) return NO;
    return fabs(r - 0.165) < 0.06 && fabs(g - 0.271) < 0.06 && fabs(b - 1.0) < 0.06;
}

static inline UIFont *NHFontWithTrait(UIFont *f, UIFontDescriptorSymbolicTraits trait, BOOL on) {
    UIFontDescriptorSymbolicTraits cur = f.fontDescriptor.symbolicTraits;
    cur = on ? (cur | trait) : (cur & ~trait);
    UIFontDescriptor *d = [f.fontDescriptor fontDescriptorWithSymbolicTraits:cur];
    return d ? [UIFont fontWithDescriptor:d size:f.pointSize] : f;
}

static inline NSDictionary *NHBodyAttrs(void) {
    return @{ NSFontAttributeName: NHBodyFont(), NSForegroundColorAttributeName: UIColor.labelColor };
}

// Chuẩn hoá văn bản đọc từ RTF để hiển thị: font hệ thống, màu chữ theo sáng/tối.
static inline NSAttributedString *NHPrepareForDisplay(NSAttributedString *src) {
    NSMutableAttributedString *m = [src mutableCopy];
    NSRange all = NSMakeRange(0, m.length);
    [m enumerateAttribute:NSFontAttributeName inRange:all options:0 usingBlock:^(UIFont *f, NSRange r, BOOL *stop) {
        CGFloat size = f ? f.pointSize : 17;
        UIFontDescriptorSymbolicTraits t = f ? f.fontDescriptor.symbolicTraits : 0;
        UIFont *nf = [UIFont systemFontOfSize:size weight:(t & UIFontDescriptorTraitBold) ? UIFontWeightBold : UIFontWeightRegular];
        if (t & UIFontDescriptorTraitItalic) nf = NHFontWithTrait(nf, UIFontDescriptorTraitItalic, YES);
        [m addAttribute:NSFontAttributeName value:nf range:r];
    }];
    [m enumerateAttribute:NSForegroundColorAttributeName inRange:all options:0 usingBlock:^(UIColor *c, NSRange r, BOOL *stop) {
        [m addAttribute:NSForegroundColorAttributeName value:NHIsAccent(c) ? NHAccent() : UIColor.labelColor range:r];
    }];
    return m;
}

// Trước khi lưu: bỏ màu chữ thường (để mở lại ở chế độ sáng/tối đều đúng), giữ màu xanh tiêu đề.
static inline NSAttributedString *NHPrepareForStorage(NSAttributedString *src) {
    NSMutableAttributedString *m = [src mutableCopy];
    [m enumerateAttribute:NSForegroundColorAttributeName inRange:NSMakeRange(0, m.length) options:0 usingBlock:^(UIColor *c, NSRange r, BOOL *stop) {
        if (!NHIsAccent(c)) [m removeAttribute:NSForegroundColorAttributeName range:r];
    }];
    return m;
}
