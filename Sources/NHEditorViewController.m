#import "NHEditorViewController.h"
#import "NHStore.h"
#import "NHExporter.h"
#import "NHStyle.h"

@implementation NHEditorViewController {
    NHDoc *_doc;
    BOOL _dirty;
    UIStackView *_chips;
    UILabel *_countBadge;
    UITextField *_titleField;
    UITextView *_textView;
    UILabel *_wordLabel;
    UIButton *_exportButton;
}

#pragma mark - Giao diện

- (UIButton *)roundButton:(NSString *)symbol title:(NSString *)title filled:(BOOL)filled action:(SEL)sel {
    UIButtonConfiguration *c = [UIButtonConfiguration filledButtonConfiguration];
    c.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    c.image = [UIImage systemImageNamed:symbol
                      withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:16 weight:UIImageSymbolWeightSemibold]];
    c.title = title;
    c.imagePadding = 4;
    c.baseBackgroundColor = filled ? NHAccent() : NHSoft();
    c.baseForegroundColor = filled ? UIColor.whiteColor : NHAccent();
    c.contentInsets = NSDirectionalEdgeInsetsMake(11, 11, 11, 11);
    c.titleTextAttributesTransformer = ^NSDictionary *(NSDictionary *a) {
        NSMutableDictionary *m = [a mutableCopy];
        m[NSFontAttributeName] = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
        return m;
    };
    UIButton *b = [UIButton buttonWithConfiguration:c primaryAction:nil];
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    [b.heightAnchor constraintEqualToConstant:44].active = YES;
    [b.widthAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    return b;
}

- (UIButton *)toolButton:(NSString *)symbol text:(NSString *)text label:(NSString *)label action:(SEL)sel {
    UIButtonConfiguration *c = [UIButtonConfiguration plainButtonConfiguration];
    c.baseForegroundColor = UIColor.labelColor;
    if (symbol) {
        c.image = [UIImage systemImageNamed:symbol
                          withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightSemibold]];
    } else {
        c.attributedTitle = [[NSAttributedString alloc] initWithString:text
                                                            attributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:17 weight:UIFontWeightBold] }];
    }
    c.contentInsets = NSDirectionalEdgeInsetsMake(10, 10, 10, 10);
    UIButton *b = [UIButton buttonWithConfiguration:c primaryAction:nil];
    b.accessibilityLabel = label;
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    [b.widthAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    [b.heightAnchor constraintEqualToConstant:44].active = YES;
    return b;
}

- (UIView *)separatorVertical:(BOOL)vertical {
    UIView *v = [UIView new];
    v.backgroundColor = NHLine();
    if (vertical) [v.widthAnchor constraintEqualToConstant:1].active = YES;
    else [v.heightAnchor constraintEqualToConstant:1].active = YES;
    return v;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = NHBackground();

    // ---- Phần đầu (nền trắng) ----
    UIImageView *logoIcon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"doc.text"
        withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:18 weight:UIImageSymbolWeightSemibold]]];
    logoIcon.tintColor = UIColor.whiteColor;
    logoIcon.contentMode = UIViewContentModeCenter;
    logoIcon.backgroundColor = NHAccent();
    logoIcon.layer.cornerRadius = 11;
    logoIcon.clipsToBounds = YES;
    [logoIcon.widthAnchor constraintEqualToConstant:38].active = YES;
    [logoIcon.heightAnchor constraintEqualToConstant:38].active = YES;

    UILabel *appName = [UILabel new];
    appName.text = @"NoteHTPN";
    appName.font = [UIFont systemFontOfSize:24 weight:UIFontWeightBold];
    appName.textColor = UIColor.labelColor;
    appName.adjustsFontSizeToFitWidth = YES;
    appName.minimumScaleFactor = 0.7;
    [appName setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];

    UIButton *delButton = [self roundButton:@"trash" title:nil filled:NO action:@selector(deleteTapped)];
    delButton.accessibilityLabel = @"Xoá văn bản này";
    UIButton *newButton = [self roundButton:@"plus" title:@"Mới" filled:YES action:@selector(newTapped)];

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[ logoIcon, appName, [UIView new], delButton, newButton ]];
    row.spacing = 8;
    row.alignment = UIStackViewAlignmentCenter;
    [row setCustomSpacing:10 afterView:logoIcon];

    UILabel *lbl = [UILabel new];
    lbl.text = @"Văn bản của bạn";
    lbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    lbl.textColor = NHMuted();
    _countBadge = [UILabel new];
    _countBadge.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _countBadge.textColor = NHAccent();
    _countBadge.backgroundColor = NHSoft();
    _countBadge.layer.cornerRadius = 9;
    _countBadge.clipsToBounds = YES;
    _countBadge.textAlignment = NSTextAlignmentCenter;
    [_countBadge.heightAnchor constraintEqualToConstant:20].active = YES;
    [_countBadge.widthAnchor constraintGreaterThanOrEqualToConstant:26].active = YES;
    UIStackView *lblRow = [[UIStackView alloc] initWithArrangedSubviews:@[ lbl, _countBadge, [UIView new] ]];
    lblRow.spacing = 8;
    lblRow.alignment = UIStackViewAlignmentCenter;

    UIScrollView *chipScroll = [UIScrollView new];
    chipScroll.showsHorizontalScrollIndicator = NO;
    chipScroll.alwaysBounceHorizontal = YES;
    _chips = [UIStackView new];
    _chips.spacing = 10;
    _chips.translatesAutoresizingMaskIntoConstraints = NO;
    [chipScroll addSubview:_chips];
    [NSLayoutConstraint activateConstraints:@[
        [_chips.leadingAnchor constraintEqualToAnchor:chipScroll.contentLayoutGuide.leadingAnchor],
        [_chips.trailingAnchor constraintEqualToAnchor:chipScroll.contentLayoutGuide.trailingAnchor],
        [_chips.topAnchor constraintEqualToAnchor:chipScroll.contentLayoutGuide.topAnchor],
        [_chips.bottomAnchor constraintEqualToAnchor:chipScroll.contentLayoutGuide.bottomAnchor],
        [_chips.heightAnchor constraintEqualToAnchor:chipScroll.frameLayoutGuide.heightAnchor],
        [chipScroll.heightAnchor constraintEqualToConstant:60],
    ]];

    UIStackView *headStack = [[UIStackView alloc] initWithArrangedSubviews:@[ row, lblRow, chipScroll ]];
    headStack.axis = UILayoutConstraintAxisVertical;
    headStack.spacing = 12;
    [headStack setCustomSpacing:18 afterView:row];
    headStack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:headStack];

    // ---- Tờ giấy soạn thảo ----
    UIView *card = [UIView new];
    card.backgroundColor = NHCard();
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.borderWidth = 1;
    card.layer.borderColor = NHLine().CGColor;
    card.clipsToBounds = YES;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:card];

    UIStackView *tools = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self toolButton:@"arrow.uturn.backward" text:nil label:@"Hoàn tác" action:@selector(undoTapped)],
        [self toolButton:@"arrow.uturn.forward" text:nil label:@"Làm lại" action:@selector(redoTapped)],
        [self separatorVertical:YES],
        [self toolButton:@"bold" text:nil label:@"Đậm" action:@selector(boldTapped)],
        [self toolButton:@"italic" text:nil label:@"Nghiêng" action:@selector(italicTapped)],
        [self toolButton:@"underline" text:nil label:@"Gạch chân" action:@selector(underlineTapped)],
        [self separatorVertical:YES],
        [self toolButton:nil text:@"H1" label:@"Tiêu đề lớn" action:@selector(h1Tapped)],
        [self toolButton:nil text:@"H2" label:@"Tiêu đề nhỏ" action:@selector(h2Tapped)],
        [self toolButton:@"list.bullet" text:nil label:@"Danh sách" action:@selector(bulletTapped)],
        [self toolButton:@"textformat" text:nil label:@"Xoá định dạng" action:@selector(clearFormatTapped)],
    ]];
    tools.spacing = 2;
    tools.alignment = UIStackViewAlignmentCenter;
    tools.translatesAutoresizingMaskIntoConstraints = NO;
    for (UIView *v in tools.arrangedSubviews)
        if (![v isKindOfClass:UIButton.class]) [v.heightAnchor constraintEqualToConstant:24].active = YES;

    UIScrollView *toolScroll = [UIScrollView new];
    toolScroll.showsHorizontalScrollIndicator = NO;
    [toolScroll addSubview:tools];
    [NSLayoutConstraint activateConstraints:@[
        [tools.leadingAnchor constraintEqualToAnchor:toolScroll.contentLayoutGuide.leadingAnchor constant:8],
        [tools.trailingAnchor constraintEqualToAnchor:toolScroll.contentLayoutGuide.trailingAnchor constant:-8],
        [tools.topAnchor constraintEqualToAnchor:toolScroll.contentLayoutGuide.topAnchor constant:4],
        [tools.bottomAnchor constraintEqualToAnchor:toolScroll.contentLayoutGuide.bottomAnchor constant:-4],
        [tools.heightAnchor constraintEqualToAnchor:toolScroll.frameLayoutGuide.heightAnchor constant:-8],
        [toolScroll.heightAnchor constraintEqualToConstant:52],
    ]];

    _titleField = [UITextField new];
    _titleField.placeholder = @"Tên văn bản";
    _titleField.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];
    _titleField.returnKeyType = UIReturnKeyNext;
    [_titleField addTarget:self action:@selector(titleChanged) forControlEvents:UIControlEventEditingChanged];
    [_titleField addTarget:self action:@selector(titleReturn) forControlEvents:UIControlEventEditingDidEndOnExit];

    _textView = [UITextView new];
    _textView.delegate = self;
    _textView.backgroundColor = UIColor.clearColor;
    _textView.font = NHBodyFont();
    _textView.textContainerInset = UIEdgeInsetsMake(4, 0, 16, 0);
    _textView.textContainer.lineFragmentPadding = 0;
    _textView.alwaysBounceVertical = YES;
    _textView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    _textView.allowsEditingTextAttributes = YES;
    _textView.typingAttributes = NHBodyAttrs();

    UIStackView *page = [[UIStackView alloc] initWithArrangedSubviews:@[ _titleField, _textView ]];
    page.axis = UILayoutConstraintAxisVertical;
    page.spacing = 8;
    page.layoutMargins = UIEdgeInsetsMake(18, 20, 0, 20);
    page.layoutMarginsRelativeArrangement = YES;

    _wordLabel = [UILabel new];
    _wordLabel.font = [UIFont monospacedDigitSystemFontOfSize:13 weight:UIFontWeightRegular];
    _wordLabel.textColor = NHMuted();

    UIButtonConfiguration *ec = [UIButtonConfiguration filledButtonConfiguration];
    ec.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    ec.baseBackgroundColor = NHAccent();
    ec.image = [UIImage systemImageNamed:@"square.and.arrow.up"
                       withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightSemibold]];
    ec.imagePadding = 6;
    ec.title = @"Xuất & chia sẻ";
    ec.contentInsets = NSDirectionalEdgeInsetsMake(10, 16, 10, 16);
    ec.titleTextAttributesTransformer = ^NSDictionary *(NSDictionary *a) {
        NSMutableDictionary *m = [a mutableCopy];
        m[NSFontAttributeName] = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
        return m;
    };
    _exportButton = [UIButton buttonWithConfiguration:ec primaryAction:nil];
    [_exportButton addTarget:self action:@selector(exportTapped) forControlEvents:UIControlEventTouchUpInside];

    UIStackView *foot = [[UIStackView alloc] initWithArrangedSubviews:@[ _wordLabel, [UIView new], _exportButton ]];
    foot.alignment = UIStackViewAlignmentCenter;
    foot.layoutMargins = UIEdgeInsetsMake(8, 20, 8, 12);
    foot.layoutMarginsRelativeArrangement = YES;

    UIStackView *cardStack = [[UIStackView alloc] initWithArrangedSubviews:@[ toolScroll, [self separatorVertical:NO], page, [self separatorVertical:NO], foot ]];
    cardStack.axis = UILayoutConstraintAxisVertical;
    cardStack.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:cardStack];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [headStack.topAnchor constraintEqualToAnchor:safe.topAnchor constant:10],
        [headStack.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:16],
        [headStack.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-16],

        [card.topAnchor constraintEqualToAnchor:headStack.bottomAnchor constant:14],
        [card.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:12],
        [card.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-12],
        [card.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor constant:-10],

        [cardStack.topAnchor constraintEqualToAnchor:card.topAnchor],
        [cardStack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [cardStack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [cardStack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],
    ]];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(saveNow)
                                                 name:UIApplicationWillResignActiveNotification object:nil];

    NSArray<NHDoc *> *docs = NHStore.shared.docs;
    [self openDoc:docs.count ? docs.firstObject : [NHStore.shared createDoc]];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    for (UIView *v in self.view.subviews) if (v.layer.borderWidth > 0) v.layer.borderColor = NHLine().CGColor;
    [self reloadChips];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self saveNow];
}

#pragma mark - Danh sách văn bản

- (NSString *)timeString:(NSDate *)d {
    static NSDateFormatter *today, *other;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        today = [NSDateFormatter new]; today.dateFormat = @"HH:mm";
        other = [NSDateFormatter new]; other.dateFormat = @"dd/MM";
    });
    return [NSCalendar.currentCalendar isDateInToday:d] ? [today stringFromDate:d] : [other stringFromDate:d];
}

- (void)reloadChips {
    if (!_chips) return;
    for (UIView *v in _chips.arrangedSubviews) [v removeFromSuperview];
    NSArray<NHDoc *> *docs = NHStore.shared.docs;
    __weak typeof(self) weakSelf = self;
    for (NHDoc *d in docs) {
        BOOL cur = [d.docID isEqualToString:_doc.docID];
        UIButtonConfiguration *c = [UIButtonConfiguration filledButtonConfiguration];
        c.cornerStyle = UIButtonConfigurationCornerStyleLarge;
        c.baseBackgroundColor = cur ? NHAccent() : NHChip();
        c.baseForegroundColor = cur ? UIColor.whiteColor : UIColor.labelColor;
        c.background.strokeColor = cur ? NHAccent() : NHLine();
        c.background.strokeWidth = 1;
        c.title = d.title.length ? d.title : @"Không tên";
        c.subtitle = [self timeString:d.updated];
        c.image = [UIImage systemImageNamed:@"doc.text"
                          withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:16 weight:UIImageSymbolWeightMedium]];
        c.imagePadding = 10;
        c.titleLineBreakMode = NSLineBreakByTruncatingTail;
        c.titleAlignment = UIButtonConfigurationTitleAlignmentLeading;
        c.contentInsets = NSDirectionalEdgeInsetsMake(8, 12, 8, 12);
        c.titleTextAttributesTransformer = ^NSDictionary *(NSDictionary *a) {
            NSMutableDictionary *m = [a mutableCopy];
            m[NSFontAttributeName] = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
            return m;
        };
        c.subtitleTextAttributesTransformer = ^NSDictionary *(NSDictionary *a) {
            NSMutableDictionary *m = [a mutableCopy];
            m[NSFontAttributeName] = [UIFont systemFontOfSize:12];
            m[NSForegroundColorAttributeName] = cur ? [UIColor colorWithWhite:1 alpha:0.85] : NHMuted();
            return m;
        };
        UIButton *b = [UIButton buttonWithConfiguration:c primaryAction:[UIAction actionWithHandler:^(UIAction *a) {
            [weakSelf switchToDoc:d];
        }]];
        b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
        b.accessibilityTraits |= cur ? UIAccessibilityTraitSelected : 0;
        [b.widthAnchor constraintEqualToConstant:178].active = YES;
        [_chips addArrangedSubview:b];
    }
    _countBadge.text = [NSString stringWithFormat:@"%lu", (unsigned long)docs.count];
}

- (void)openDoc:(NHDoc *)doc {
    _doc = doc;
    _dirty = NO;
    _titleField.text = doc.title;
    _textView.attributedText = NHPrepareForDisplay([NHStore.shared bodyForDoc:doc]);
    _textView.typingAttributes = NHBodyAttrs();
    [self reloadChips];
    [self updateCount];
}

- (void)switchToDoc:(NHDoc *)doc {
    if ([doc.docID isEqualToString:_doc.docID]) return;
    [self saveNow];
    [self openDoc:doc];
}

#pragma mark - Lưu

- (void)markDirty {
    _dirty = YES;
    [self updateCount];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(saveNow) object:nil];
    [self performSelector:@selector(saveNow) withObject:nil afterDelay:0.8];
}

- (void)saveNow {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(saveNow) object:nil];
    if (!_doc || !_dirty) return;
    _dirty = NO;
    [NHStore.shared saveDoc:_doc title:_titleField.text body:NHPrepareForStorage(_textView.attributedText)];
    [self reloadChips];
}

- (void)updateCount {
    NSString *s = _textView.text ?: @"";
    NSUInteger chars = [[s componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet] componentsJoinedByString:@""].length;
    _wordLabel.text = [NSString stringWithFormat:@"%lu từ · %lu ký tự", (unsigned long)[NHExporter wordCount:s], (unsigned long)chars];
}

- (void)textViewDidChange:(UITextView *)tv { [self markDirty]; }
- (void)titleChanged { [self markDirty]; }
- (void)titleReturn { [_textView becomeFirstResponder]; }

#pragma mark - Định dạng

- (void)undoTapped { [_textView.undoManager undo]; [self markDirty]; }
- (void)redoTapped { [_textView.undoManager redo]; [self markDirty]; }
- (void)boldTapped { [self toggleTrait:UIFontDescriptorTraitBold]; }
- (void)italicTapped { [self toggleTrait:UIFontDescriptorTraitItalic]; }
- (void)h1Tapped { [self applyHeading:1]; }
- (void)h2Tapped { [self applyHeading:2]; }

- (void)toggleTrait:(UIFontDescriptorSymbolicTraits)trait {
    NSRange r = _textView.selectedRange;
    if (r.length == 0) {
        NSMutableDictionary *ta = [_textView.typingAttributes mutableCopy];
        UIFont *f = ta[NSFontAttributeName] ?: NHBodyFont();
        ta[NSFontAttributeName] = NHFontWithTrait(f, trait, !(f.fontDescriptor.symbolicTraits & trait));
        _textView.typingAttributes = ta;
        return;
    }
    NSTextStorage *ts = _textView.textStorage;
    UIFont *first = [ts attribute:NSFontAttributeName atIndex:r.location effectiveRange:NULL] ?: NHBodyFont();
    BOOL on = !(first.fontDescriptor.symbolicTraits & trait);
    [ts beginEditing];
    [ts enumerateAttribute:NSFontAttributeName inRange:r options:0 usingBlock:^(UIFont *f, NSRange rr, BOOL *stop) {
        [ts addAttribute:NSFontAttributeName value:NHFontWithTrait(f ?: NHBodyFont(), trait, on) range:rr];
    }];
    [ts endEditing];
    _textView.selectedRange = r;
    [self markDirty];
}

- (void)underlineTapped {
    NSRange r = _textView.selectedRange;
    if (r.length == 0) {
        NSMutableDictionary *ta = [_textView.typingAttributes mutableCopy];
        ta[NSUnderlineStyleAttributeName] = [ta[NSUnderlineStyleAttributeName] integerValue] ? @0 : @(NSUnderlineStyleSingle);
        _textView.typingAttributes = ta;
        return;
    }
    NSTextStorage *ts = _textView.textStorage;
    BOOL on = [[ts attribute:NSUnderlineStyleAttributeName atIndex:r.location effectiveRange:NULL] integerValue] == 0;
    if (on) [ts addAttribute:NSUnderlineStyleAttributeName value:@(NSUnderlineStyleSingle) range:r];
    else [ts removeAttribute:NSUnderlineStyleAttributeName range:r];
    _textView.selectedRange = r;
    [self markDirty];
}

- (void)applyHeading:(NSInteger)level {
    NSRange sel = _textView.selectedRange;
    NSString *s = _textView.text;
    NSRange pr = [s paragraphRangeForRange:sel];
    UIFont *target = level == 1 ? NHH1Font() : NHH2Font();
    UIColor *color = level == 2 ? NHAccent() : UIColor.labelColor;

    UIFont *cur = pr.length ? [_textView.textStorage attribute:NSFontAttributeName atIndex:pr.location effectiveRange:NULL]
                            : _textView.typingAttributes[NSFontAttributeName];
    BOOL already = fabs(cur.pointSize - target.pointSize) < 0.5;
    UIFont *font = already ? NHBodyFont() : target;
    if (already) color = UIColor.labelColor;

    if (pr.length) {
        NSTextStorage *ts = _textView.textStorage;
        [ts beginEditing];
        [ts addAttribute:NSFontAttributeName value:font range:pr];
        [ts addAttribute:NSForegroundColorAttributeName value:color range:pr];
        [ts endEditing];
        _textView.selectedRange = sel;
    }
    NSMutableDictionary *ta = [_textView.typingAttributes mutableCopy];
    ta[NSFontAttributeName] = font;
    ta[NSForegroundColorAttributeName] = color;
    _textView.typingAttributes = ta;
    [self markDirty];
}

- (void)bulletTapped {
    NSRange sel = _textView.selectedRange;
    NSString *s = _textView.text;
    NSRange pr = [s paragraphRangeForRange:sel];

    NSMutableArray<NSNumber *> *starts = [NSMutableArray array];
    NSUInteger i = pr.location;
    do {
        [starts addObject:@(i)];
        NSRange p = [s paragraphRangeForRange:NSMakeRange(i, 0)];
        i = NSMaxRange(p);
    } while (i < NSMaxRange(pr));

    BOOL adding = ![[s substringFromIndex:pr.location] hasPrefix:@"• "];
    NSTextStorage *ts = _textView.textStorage;
    [ts beginEditing];
    for (NSNumber *n in starts.reverseObjectEnumerator) {
        NSUInteger at = n.unsignedIntegerValue;
        BOOL has = [[ts.string substringFromIndex:at] hasPrefix:@"• "];
        if (adding && !has) {
            NSDictionary *a = at < ts.length ? [ts attributesAtIndex:at effectiveRange:NULL] : _textView.typingAttributes;
            [ts insertAttributedString:[[NSAttributedString alloc] initWithString:@"• " attributes:a] atIndex:at];
        } else if (!adding && has) {
            [ts deleteCharactersInRange:NSMakeRange(at, 2)];
        }
    }
    [ts endEditing];
    NSInteger loc = MAX(0, (NSInteger)sel.location + (adding ? 2 : -2));
    _textView.selectedRange = NSMakeRange(MIN((NSUInteger)loc, ts.length), 0);
    [self markDirty];
}

- (void)clearFormatTapped {
    NSRange r = _textView.selectedRange;
    if (r.length == 0) r = [_textView.text paragraphRangeForRange:r];
    if (r.length) {
        [_textView.textStorage setAttributes:NHBodyAttrs() range:r];
        _textView.selectedRange = NSMakeRange(NSMaxRange(r), 0);
    }
    _textView.typingAttributes = NHBodyAttrs();
    [self markDirty];
}

// Nhấn Enter trong dòng có "• " thì tự thêm "• " cho dòng mới; Enter ở dòng "• " trống thì thoát danh sách.
- (BOOL)textView:(UITextView *)tv shouldChangeTextInRange:(NSRange)range replacementText:(NSString *)text {
    if (![text isEqualToString:@"\n"]) return YES;
    NSString *s = tv.text;
    NSRange pr = [s paragraphRangeForRange:NSMakeRange(range.location, 0)];
    NSString *line = [[s substringWithRange:pr] stringByTrimmingCharactersInSet:NSCharacterSet.newlineCharacterSet];
    if (![line hasPrefix:@"• "]) return YES;
    if ([line isEqualToString:@"• "]) {
        [tv.textStorage deleteCharactersInRange:NSMakeRange(pr.location, 2)];
        tv.selectedRange = NSMakeRange(pr.location, 0);
        [self markDirty];
        return NO;
    }
    NSAttributedString *ins = [[NSAttributedString alloc] initWithString:@"\n• " attributes:NHBodyAttrs()];
    [tv.textStorage replaceCharactersInRange:range withAttributedString:ins];
    tv.selectedRange = NSMakeRange(range.location + 3, 0);
    tv.typingAttributes = NHBodyAttrs();
    [self markDirty];
    return NO;
}

#pragma mark - Nút đầu trang

- (void)newTapped {
    [self saveNow];
    [self openDoc:[NHStore.shared createDoc]];
    [_titleField becomeFirstResponder];
}

- (void)deleteTapped {
    NSString *name = _doc.title.length ? _doc.title : @"văn bản không tên";
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Xoá văn bản?"
                                                               message:[NSString stringWithFormat:@"“%@” sẽ bị xoá vĩnh viễn.", name]
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Xoá" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) {
        [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(saveNow) object:nil];
        self->_dirty = NO;
        [NHStore.shared deleteDoc:self->_doc];
        NSArray *docs = NHStore.shared.docs;
        [self openDoc:docs.count ? docs.firstObject : [NHStore.shared createDoc]];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)closeTapped {
    [self saveNow];
    [self.view endEditing:YES];
    void (^cb)(void) = self.onClose;
    [self dismissViewControllerAnimated:YES completion:^{ if (cb) cb(); }];
}

- (void)presentationControllerDidDismiss:(UIPresentationController *)pc {
    [self saveNow];
    if (self.onClose) self.onClose();
}

#pragma mark - Xuất & chia sẻ

- (void)exportTapped {
    [self saveNow];
    [self.view endEditing:YES];
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Xuất & chia sẻ"
                                                                   message:@"Chọn định dạng file"
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSDictionary *f in [NHExporter formats]) {
        [sheet addAction:[UIAlertAction actionWithTitle:f[@"name"] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
            dispatch_async(dispatch_get_main_queue(), ^{ [self shareFormat:f[@"ext"]]; });
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"Copy chữ thuần" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        UIPasteboard.generalPasteboard.string = [NHExporter plainText:self->_textView.attributedText title:self->_titleField.text];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = _exportButton;
    sheet.popoverPresentationController.sourceRect = _exportButton.bounds;
    [[self topController] presentViewController:sheet animated:YES completion:nil];
}

- (UIViewController *)topController {
    UIViewController *vc = self;
    while (vc.presentedViewController && !vc.presentedViewController.isBeingDismissed) vc = vc.presentedViewController;
    return vc;
}

- (void)showMessage:(NSString *)title text:(NSString *)text {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:text preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [[self topController] presentViewController:a animated:YES completion:nil];
}

- (void)shareFormat:(NSString *)ext {
    NSURL *url = [NHExporter exportText:_textView.attributedText title:_titleField.text format:ext];
    if (!url) {
        [self showMessage:@"Không xuất được file" text:@"Thử lại hoặc chọn định dạng khác."];
        return;
    }
    NSString *where = [url.path hasPrefix:[NHExporter exportDirectory]] ? @"Documents › NoteHTPN › Exports" : @"thư mục tạm";
    UIAlertController *done = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"Đã tạo %@", url.lastPathComponent]
                                                                  message:[NSString stringWithFormat:@"File đã lưu trong %@.", where]
                                                           preferredStyle:UIAlertControllerStyleActionSheet];
    [done addAction:[UIAlertAction actionWithTitle:@"Chia sẻ…" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self presentShare:url]; });
    }]];
    [done addAction:[UIAlertAction actionWithTitle:@"Lưu vào Tệp…" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self presentSaveToFiles:url]; });
    }]];
    [done addAction:[UIAlertAction actionWithTitle:@"Xong" style:UIAlertActionStyleCancel handler:nil]];
    done.popoverPresentationController.sourceView = _exportButton;
    done.popoverPresentationController.sourceRect = _exportButton.bounds;
    [[self topController] presentViewController:done animated:YES completion:nil];
}

- (void)presentShare:(NSURL *)url {
    UIActivityViewController *av = [[UIActivityViewController alloc] initWithActivityItems:@[ url ] applicationActivities:nil];
    av.popoverPresentationController.sourceView = _exportButton;
    av.popoverPresentationController.sourceRect = _exportButton.bounds;
    __weak typeof(self) weakSelf = self;
    av.completionWithItemsHandler = ^(UIActivityType type, BOOL completed, NSArray *items, NSError *err) {
        if (err) [weakSelf showMessage:@"Chia sẻ không thành công" text:@"Hãy thử “Lưu vào Tệp…”, hoặc lấy file trong Documents › NoteHTPN › Exports bằng Filza."];
    };
    [[self topController] presentViewController:av animated:YES completion:nil];
}

- (void)presentSaveToFiles:(NSURL *)url {
    UIDocumentPickerViewController *p = [[UIDocumentPickerViewController alloc] initForExportingURLs:@[ url ] asCopy:YES];
    p.shouldShowFileExtensions = YES;
    [[self topController] presentViewController:p animated:YES completion:nil];
}

@end
