// MainWindowController.m
#import "MainWindowController.h"
#import "Models/IPAModel.h"
#import "Services/IPAService.h"
#import "Views/DropAreaView.h"
#import "Views/PaperBackgroundView.h"
#import "Views/SDKResultListView.h"
#import "Views/StatusBarView.h"
#import "Views/StickyCardView.h"
#import <Masonry/Masonry.h>

static NSString *const IPASpeedLastOutputDirectoryKey = @"IPAspeedLastOutputDirectory";
static NSString *const IPASpeedLastRepackDirectoryKey = @"IPAspeedLastRepackDirectory";

@interface MainWindowController () <DropAreaViewDelegate>

@property (nonatomic, strong) PaperBackgroundView *contentView;
@property (nonatomic, strong) StatusBarView *statusBarView;
@property (nonatomic, strong) DropAreaView *dropAreaView;
@property (nonatomic, strong) StickyCardView *infoCardView;
@property (nonatomic, strong) StickyCardView *outputCardView;
@property (nonatomic, strong) StickyCardView *actionCardView;
@property (nonatomic, strong) SDKResultListView *resultListView;
@property (nonatomic, strong) StickyCardView *logCardView;
@property (nonatomic, strong) MASConstraint *dropAreaHeightConstraint;

@property (nonatomic, strong) NSImageView *iconImageView;
@property (nonatomic, strong) NSTextField *appNameLabel;
@property (nonatomic, strong) NSTextField *bundleLabel;
@property (nonatomic, strong) NSTextField *versionLabel;
@property (nonatomic, strong) NSTextField *iosVersionLabel;
@property (nonatomic, strong) NSTextField *sizeLabel;
@property (nonatomic, strong) NSTextField *pathTextField;
@property (nonatomic, strong) NSButton *browseButton;
@property (nonatomic, strong) NSButton *extractButton;
@property (nonatomic, strong) NSButton *stopButton;
@property (nonatomic, strong) NSButton *removeEmbeddedButton;
@property (nonatomic, strong) NSButton *repackButton;
@property (nonatomic, strong) NSButton *openInFinderButton;
@property (nonatomic, strong) NSButton *openInVSCodeButton;
@property (nonatomic, strong) NSButton *exportPlistButton;
@property (nonatomic, strong) NSButton *checkOMSDKPlistButton;
@property (nonatomic, strong) NSButton *check3387SDKPlistButton;
@property (nonatomic, strong) NSProgressIndicator *progressIndicator;
@property (nonatomic, strong) NSScrollView *logScrollView;
@property (nonatomic, strong) NSTextView *logTextView;

@property (nonatomic, strong) IPAModel *currentModel;
@property (nonatomic, strong) IPAService *ipaService;
@property (nonatomic, strong) NSURL *selectedOutputPath;
@property (nonatomic, assign) BOOL isOperationRunning;

@end

@implementation MainWindowController

- (instancetype)init {
    self = [super init];
    if (self) {
        NSWindowStyleMask styleMask = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable;
        NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 920, 680)
                                                       styleMask:styleMask
                                                         backing:NSBackingStoreBuffered
                                                           defer:NO];
        [window center];
        [window setTitle:@"IPAspeed"];
        [window setMinSize:NSMakeSize(820, 600)];

        self.contentView = [[PaperBackgroundView alloc] initWithFrame:NSZeroRect];
        self.contentView.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
        window.contentView = self.contentView;
        self.window = window;

        self.ipaService = [[IPAService alloc] init];
        [self setupUI];
    }
    return self;
}

- (void)windowDidLoad {
    [super windowDidLoad];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self log:@"IPAspeed 已启动"];
        [self log:@"拖入 IPA 文件或点击选择按钮开始"];
    });
}

#pragma mark - UI

- (void)setupUI {
    PaperBackgroundView *contentView = self.contentView;

    self.statusBarView = [[StatusBarView alloc] initWithFillColor:[self colorWithRed:0.95 green:0.86 blue:0.61]];
    self.statusBarView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.statusBarView setStatusText:@"准备就绪" detail:@"拖入或选择 IPA 文件开始"];
    [self.statusBarView setStatusColor:[NSColor systemGrayColor]];
    [contentView addSubview:self.statusBarView];

    self.dropAreaView = [[DropAreaView alloc] initWithFrame:NSZeroRect];
    self.dropAreaView.delegate = self;
    self.dropAreaView.translatesAutoresizingMaskIntoConstraints = NO;
    [self stylePaperButton:self.dropAreaView.selectFileButton fillColor:[self colorWithRed:0.88 green:0.70 blue:0.46]];
    [self stylePaperButton:self.dropAreaView.selectPayloadButton fillColor:[self colorWithRed:0.82 green:0.85 blue:0.70]];
    [contentView addSubview:self.dropAreaView];

    NSView *middleView = [[NSView alloc] initWithFrame:NSZeroRect];
    middleView.translatesAutoresizingMaskIntoConstraints = NO;
    [contentView addSubview:middleView];

    NSView *leftColumn = [[NSView alloc] initWithFrame:NSZeroRect];
    leftColumn.translatesAutoresizingMaskIntoConstraints = NO;
    [middleView addSubview:leftColumn];

    NSView *rightColumn = [[NSView alloc] initWithFrame:NSZeroRect];
    rightColumn.translatesAutoresizingMaskIntoConstraints = NO;
    [middleView addSubview:rightColumn];

    [self setupInfoCardInView:leftColumn];
    [self setupOutputCardInView:leftColumn];
    [self setupActionCardInView:rightColumn];

    NSView *bottomView = [[NSView alloc] initWithFrame:NSZeroRect];
    bottomView.translatesAutoresizingMaskIntoConstraints = NO;
    [contentView addSubview:bottomView];

    self.resultListView = [[SDKResultListView alloc] initWithFillColor:[self colorWithRed:0.88 green:0.91 blue:0.72]];
    self.resultListView.translatesAutoresizingMaskIntoConstraints = NO;
    [bottomView addSubview:self.resultListView];

    [self setupLogCardInView:bottomView];

    NSTextField *versionLabel = [NSTextField labelWithString:@"IPAspeed v2.0"];
    versionLabel.font = [NSFont systemFontOfSize:11];
    versionLabel.textColor = [self mutedInkColor];
    versionLabel.alignment = NSTextAlignmentCenter;
    versionLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [contentView addSubview:versionLabel];

    [self.statusBarView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(contentView).offset(16);
        make.left.equalTo(contentView).offset(18);
        make.right.equalTo(contentView).offset(-18);
        make.height.mas_equalTo(44);
    }];

    [self.dropAreaView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.statusBarView.mas_bottom).offset(10);
        make.left.right.equalTo(self.statusBarView);
        self.dropAreaHeightConstraint = make.height.mas_equalTo(120);
    }];

    [middleView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.dropAreaView.mas_bottom).offset(12);
        make.left.right.equalTo(self.statusBarView);
        make.height.greaterThanOrEqualTo(@252);
    }];

    [leftColumn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.bottom.equalTo(middleView);
        make.width.equalTo(middleView).multipliedBy(0.43).offset(-6);
    }];

    [rightColumn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.right.bottom.equalTo(middleView);
        make.left.equalTo(leftColumn.mas_right).offset(12);
    }];

    [bottomView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(middleView.mas_bottom).offset(10);
        make.left.right.equalTo(self.statusBarView);
        make.bottom.equalTo(versionLabel.mas_top).offset(-8);
        make.height.greaterThanOrEqualTo(@128);
    }];

    [self.resultListView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.bottom.equalTo(bottomView);
        make.width.equalTo(bottomView).multipliedBy(0.53).offset(-6);
    }];

    [self.logCardView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.right.bottom.equalTo(bottomView);
        make.left.equalTo(self.resultListView.mas_right).offset(12);
    }];

    [versionLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(contentView);
        make.bottom.equalTo(contentView).offset(-8);
        make.height.mas_equalTo(14);
    }];

    [self refreshInfoDisplay];
    [self refreshIdleControlState];
}

- (void)setupInfoCardInView:(NSView *)container {
    self.infoCardView = [[StickyCardView alloc] initWithFillColor:[self colorWithRed:0.95 green:0.86 blue:0.61]];
    self.infoCardView.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:self.infoCardView];

    NSTextField *titleLabel = [self cardTitleLabel:@"IPA 信息"];
    [self.infoCardView addSubview:titleLabel];

    self.iconImageView = [[NSImageView alloc] initWithFrame:NSZeroRect];
    self.iconImageView.image = [NSImage imageWithSystemSymbolName:@"app.fill" accessibilityDescription:@"App"];
    self.iconImageView.imageScaling = NSImageScaleProportionallyUpOrDown;
    self.iconImageView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.infoCardView addSubview:self.iconImageView];

    self.appNameLabel = [self createInfoLabel:@"应用名称：-"];
    self.bundleLabel = [self createInfoLabel:@"Bundle ID：-"];
    self.versionLabel = [self createInfoLabel:@"版本：-"];
    self.iosVersionLabel = [self createInfoLabel:@"最低 iOS：-"];
    self.sizeLabel = [self createInfoLabel:@"文件大小：-"];

    [self.infoCardView addSubview:self.appNameLabel];
    [self.infoCardView addSubview:self.bundleLabel];
    [self.infoCardView addSubview:self.versionLabel];
    [self.infoCardView addSubview:self.iosVersionLabel];
    [self.infoCardView addSubview:self.sizeLabel];

    [self.infoCardView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(container);
        make.height.mas_equalTo(160);
    }];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.infoCardView).offset(13);
        make.left.equalTo(self.infoCardView).offset(14);
        make.right.equalTo(self.infoCardView).offset(-14);
    }];

    [self.iconImageView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(titleLabel.mas_bottom).offset(12);
        make.left.equalTo(self.infoCardView).offset(14);
        make.size.mas_equalTo(CGSizeMake(60, 60));
    }];

    [self.appNameLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.iconImageView).offset(-1);
        make.left.equalTo(self.iconImageView.mas_right).offset(14);
        make.right.equalTo(self.infoCardView).offset(-14);
    }];

    [self.bundleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.appNameLabel.mas_bottom).offset(5);
        make.left.right.equalTo(self.appNameLabel);
    }];

    [self.versionLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.bundleLabel.mas_bottom).offset(5);
        make.left.right.equalTo(self.appNameLabel);
    }];

    [self.iosVersionLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.versionLabel.mas_bottom).offset(5);
        make.left.right.equalTo(self.appNameLabel);
    }];

    [self.sizeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.iosVersionLabel.mas_bottom).offset(5);
        make.left.right.equalTo(self.appNameLabel);
        make.bottom.lessThanOrEqualTo(self.infoCardView).offset(-12);
    }];
}

- (void)setupOutputCardInView:(NSView *)container {
    self.outputCardView = [[StickyCardView alloc] initWithFillColor:[self colorWithRed:0.94 green:0.80 blue:0.57]];
    self.outputCardView.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:self.outputCardView];

    NSTextField *titleLabel = [self cardTitleLabel:@"输出设置"];
    [self.outputCardView addSubview:titleLabel];

    NSTextField *pathLabel = [self createSecondaryLabel:@"输出根目录"];
    [self.outputCardView addSubview:pathLabel];

    self.pathTextField = [NSTextField labelWithString:@"未选择"];
    self.pathTextField.font = [NSFont monospacedSystemFontOfSize:11 weight:NSFontWeightRegular];
    self.pathTextField.textColor = [self inkColor];
    self.pathTextField.lineBreakMode = NSLineBreakByTruncatingMiddle;
    self.pathTextField.selectable = YES;
    self.pathTextField.translatesAutoresizingMaskIntoConstraints = NO;
    [self.outputCardView addSubview:self.pathTextField];

    self.browseButton = [self paperButtonWithTitle:@"选择" symbolName:@"folder.badge.plus" fillColor:[self colorWithRed:0.88 green:0.70 blue:0.46] action:@selector(browsePath:)];
    [self.outputCardView addSubview:self.browseButton];

    [self.outputCardView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.infoCardView.mas_bottom).offset(10);
        make.left.right.bottom.equalTo(container);
    }];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.outputCardView).offset(13);
        make.left.equalTo(self.outputCardView).offset(14);
        make.right.equalTo(self.outputCardView).offset(-14);
    }];

    [pathLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(titleLabel.mas_bottom).offset(12);
        make.left.equalTo(self.outputCardView).offset(14);
        make.width.mas_equalTo(74);
    }];

    [self.browseButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(pathLabel);
        make.right.equalTo(self.outputCardView).offset(-14);
        make.width.mas_equalTo(78);
        make.height.mas_equalTo(30);
    }];

    [self.pathTextField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(pathLabel);
        make.right.equalTo(self.browseButton.mas_left).offset(-10);
        make.top.equalTo(pathLabel.mas_bottom).offset(8);
        make.bottom.lessThanOrEqualTo(self.outputCardView).offset(-12);
    }];
}

- (void)setupActionCardInView:(NSView *)container {
    self.actionCardView = [[StickyCardView alloc] initWithFillColor:[self colorWithRed:0.95 green:0.89 blue:0.68]];
    self.actionCardView.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:self.actionCardView];

    NSTextField *titleLabel = [self cardTitleLabel:@"操作"];
    NSTextField *processLabel = [self createSectionLabel:@"处理"];
    NSTextField *openLabel = [self createSectionLabel:@"打开 / 导出"];
    NSTextField *checkLabel = [self createSectionLabel:@"检查"];
    [self.actionCardView addSubview:titleLabel];
    [self.actionCardView addSubview:processLabel];
    [self.actionCardView addSubview:openLabel];
    [self.actionCardView addSubview:checkLabel];

    self.extractButton = [self paperButtonWithTitle:@"解压 IPA" symbolName:@"square.and.arrow.down" fillColor:[self colorWithRed:0.88 green:0.70 blue:0.46] action:@selector(extractIPA:)];
    self.extractButton.keyEquivalent = @"\r";
    self.removeEmbeddedButton = [self paperButtonWithTitle:@"删除 embedded" symbolName:@"trash" fillColor:[self colorWithRed:0.84 green:0.62 blue:0.56] action:@selector(removeEmbedded:)];
    self.repackButton = [self paperButtonWithTitle:@"打包 app.ipa" symbolName:@"shippingbox" fillColor:[self colorWithRed:0.77 green:0.83 blue:0.64] action:@selector(repackIPA:)];

    self.openInFinderButton = [self paperButtonWithTitle:@"访达打开" symbolName:@"folder" fillColor:[self colorWithRed:0.82 green:0.85 blue:0.70] action:@selector(openInFinder:)];
    self.openInVSCodeButton = [self paperButtonWithTitle:@"VSCode" symbolName:@"chevron.left.forwardslash.chevron.right" fillColor:[self colorWithRed:0.82 green:0.85 blue:0.70] action:@selector(openInVSCode:)];
    self.exportPlistButton = [self paperButtonWithTitle:@"导出 plist" symbolName:@"doc.badge.arrow.up" fillColor:[self colorWithRed:0.82 green:0.85 blue:0.70] action:@selector(exportInfoPlist:)];

    self.checkOMSDKPlistButton = [self paperButtonWithTitle:@"OMSDK" symbolName:@"checklist" fillColor:[self colorWithRed:0.88 green:0.74 blue:0.52] action:@selector(checkOMSDKPlist:)];
    self.check3387SDKPlistButton = [self paperButtonWithTitle:@"3387 SDK" symbolName:@"list.bullet.clipboard" fillColor:[self colorWithRed:0.88 green:0.74 blue:0.52] action:@selector(check3387SDKPlist:)];

    NSArray<NSButton *> *buttons = @[
        self.extractButton,
        self.removeEmbeddedButton,
        self.repackButton,
        self.openInFinderButton,
        self.openInVSCodeButton,
        self.exportPlistButton,
        self.checkOMSDKPlistButton,
        self.check3387SDKPlistButton
    ];
    for (NSButton *button in buttons) {
        [self.actionCardView addSubview:button];
    }

    self.progressIndicator = [[NSProgressIndicator alloc] initWithFrame:NSZeroRect];
    self.progressIndicator.style = NSProgressIndicatorStyleSpinning;
    self.progressIndicator.controlSize = NSControlSizeSmall;
    self.progressIndicator.hidden = YES;
    self.progressIndicator.translatesAutoresizingMaskIntoConstraints = NO;
    [self.actionCardView addSubview:self.progressIndicator];

    self.stopButton = [self paperButtonWithTitle:@"停止" symbolName:@"xmark" fillColor:[self colorWithRed:0.84 green:0.62 blue:0.56] action:@selector(stopOperation:)];
    self.stopButton.hidden = YES;
    [self.actionCardView addSubview:self.stopButton];

    [self.actionCardView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(container);
    }];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.actionCardView).offset(13);
        make.left.equalTo(self.actionCardView).offset(14);
        make.right.equalTo(self.actionCardView).offset(-14);
    }];

    [processLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(titleLabel.mas_bottom).offset(10);
        make.left.equalTo(titleLabel);
    }];

    [self.extractButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(processLabel.mas_bottom).offset(7);
        make.left.equalTo(self.actionCardView).offset(14);
        make.height.mas_equalTo(32);
    }];

    [self.removeEmbeddedButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.width.height.equalTo(self.extractButton);
        make.left.equalTo(self.extractButton.mas_right).offset(8);
    }];

    [self.repackButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.width.height.equalTo(self.extractButton);
        make.left.equalTo(self.removeEmbeddedButton.mas_right).offset(8);
        make.right.equalTo(self.actionCardView).offset(-14);
    }];

    [openLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.extractButton.mas_bottom).offset(8);
        make.left.equalTo(titleLabel);
    }];

    [self.openInFinderButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(openLabel.mas_bottom).offset(7);
        make.left.height.equalTo(self.extractButton);
    }];

    [self.openInVSCodeButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.width.height.equalTo(self.openInFinderButton);
        make.left.equalTo(self.openInFinderButton.mas_right).offset(8);
    }];

    [self.exportPlistButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.width.height.equalTo(self.openInFinderButton);
        make.left.equalTo(self.openInVSCodeButton.mas_right).offset(8);
        make.right.equalTo(self.actionCardView).offset(-14);
    }];

    [checkLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.openInFinderButton.mas_bottom).offset(8);
        make.left.equalTo(titleLabel);
    }];

    [self.checkOMSDKPlistButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(checkLabel.mas_bottom).offset(7);
        make.left.equalTo(self.actionCardView).offset(14);
        make.height.mas_equalTo(32);
    }];

    [self.check3387SDKPlistButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.width.height.equalTo(self.checkOMSDKPlistButton);
        make.left.equalTo(self.checkOMSDKPlistButton.mas_right).offset(8);
        make.right.equalTo(self.actionCardView).offset(-14);
    }];

    [self.progressIndicator mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.stopButton.mas_left).offset(-10);
        make.centerY.equalTo(self.stopButton);
    }];

    [self.stopButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.actionCardView).offset(10);
        make.right.equalTo(self.actionCardView).offset(-14);
        make.width.mas_equalTo(72);
        make.height.mas_equalTo(28);
    }];
}

- (void)setupLogCardInView:(NSView *)container {
    self.logCardView = [[StickyCardView alloc] initWithFillColor:[self colorWithRed:0.95 green:0.89 blue:0.70]];
    self.logCardView.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:self.logCardView];

    NSTextField *titleLabel = [self cardTitleLabel:@"详细日志"];
    [self.logCardView addSubview:titleLabel];

    self.logScrollView = [[NSScrollView alloc] initWithFrame:NSZeroRect];
    self.logScrollView.hasVerticalScroller = YES;
    self.logScrollView.hasHorizontalScroller = NO;
    self.logScrollView.borderType = NSNoBorder;
    self.logScrollView.drawsBackground = NO;
    self.logScrollView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.logCardView addSubview:self.logScrollView];

    self.logTextView = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    self.logTextView.editable = NO;
    self.logTextView.selectable = YES;
    self.logTextView.font = [NSFont monospacedSystemFontOfSize:11 weight:NSFontWeightRegular];
    self.logTextView.backgroundColor = [self colorWithRed:0.97 green:0.93 blue:0.78];
    self.logTextView.textColor = [self inkColor];
    self.logTextView.textContainerInset = NSMakeSize(8, 8);
    self.logTextView.verticallyResizable = YES;
    self.logTextView.autoresizingMask = NSViewWidthSizable;
    self.logScrollView.documentView = self.logTextView;

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.logCardView).offset(13);
        make.left.equalTo(self.logCardView).offset(14);
        make.right.equalTo(self.logCardView).offset(-14);
    }];

    [self.logScrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(titleLabel.mas_bottom).offset(8);
        make.left.equalTo(self.logCardView).offset(12);
        make.right.equalTo(self.logCardView).offset(-12);
        make.bottom.equalTo(self.logCardView).offset(-12);
    }];
}

- (NSTextField *)cardTitleLabel:(NSString *)title {
    NSTextField *label = [NSTextField labelWithString:title];
    label.font = [NSFont boldSystemFontOfSize:15];
    label.textColor = [self inkColor];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    return label;
}

- (NSTextField *)createInfoLabel:(NSString *)text {
    NSTextField *label = [NSTextField labelWithString:text];
    label.font = [NSFont systemFontOfSize:12];
    label.textColor = [self inkColor];
    label.lineBreakMode = NSLineBreakByTruncatingMiddle;
    label.selectable = YES;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    return label;
}

- (NSTextField *)createSecondaryLabel:(NSString *)text {
    NSTextField *label = [NSTextField labelWithString:text];
    label.font = [NSFont systemFontOfSize:12 weight:NSFontWeightSemibold];
    label.textColor = [self mutedInkColor];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    return label;
}

- (NSTextField *)createSectionLabel:(NSString *)text {
    NSTextField *label = [NSTextField labelWithString:text];
    label.font = [NSFont systemFontOfSize:12 weight:NSFontWeightBold];
    label.textColor = [self mutedInkColor];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    return label;
}

- (NSButton *)paperButtonWithTitle:(NSString *)title
                        symbolName:(NSString *)symbolName
                         fillColor:(NSColor *)fillColor
                            action:(SEL)action {
    NSButton *button = [NSButton buttonWithTitle:title target:self action:action];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    NSImage *image = [NSImage imageWithSystemSymbolName:symbolName accessibilityDescription:nil];
    image.size = NSMakeSize(14, 14);
    button.image = image;
    button.imagePosition = NSImageLeading;
    button.imageHugsTitle = YES;
    button.alignment = NSTextAlignmentCenter;
    [self stylePaperButton:button fillColor:fillColor];
    return button;
}

- (void)stylePaperButton:(NSButton *)button fillColor:(NSColor *)fillColor {
    button.bezelStyle = NSBezelStyleRegularSquare;
    button.bordered = NO;
    button.wantsLayer = YES;
    button.layer.cornerRadius = 4.0;
    button.layer.borderWidth = 1.1;
    button.layer.borderColor = [self buttonStrokeColor].CGColor;
    button.layer.backgroundColor = fillColor.CGColor;
    button.font = [NSFont systemFontOfSize:12 weight:NSFontWeightRegular];
    button.contentTintColor = [self inkColor];
    button.imageHugsTitle = YES;
    button.alignment = NSTextAlignmentCenter;
    button.attributedTitle = [[NSAttributedString alloc] initWithString:button.title
                                                             attributes:@{
        NSForegroundColorAttributeName: [self inkColor],
        NSFontAttributeName: button.font
    }];
}

- (NSColor *)colorWithRed:(CGFloat)red green:(CGFloat)green blue:(CGFloat)blue {
    return [NSColor colorWithCalibratedRed:red green:green blue:blue alpha:1.0];
}

- (NSColor *)inkColor {
    return [NSColor colorWithCalibratedRed:0.13 green:0.11 blue:0.08 alpha:1.0];
}

- (NSColor *)mutedInkColor {
    return [NSColor colorWithCalibratedRed:0.24 green:0.20 blue:0.14 alpha:0.76];
}

- (NSColor *)strokeColor {
    return [NSColor colorWithCalibratedRed:0.14 green:0.12 blue:0.08 alpha:1.0];
}

- (NSColor *)buttonStrokeColor {
    return [NSColor colorWithCalibratedRed:0.17 green:0.14 blue:0.10 alpha:0.72];
}

#pragma mark - Actions

- (void)stopOperation:(id)sender {
    if (!self.isOperationRunning) {
        return;
    }

    [self log:@"正在停止操作..."];
    [self.statusBarView setStatusText:@"正在取消" detail:@"等待当前命令退出"];
    [self.statusBarView setStatusColor:[NSColor systemOrangeColor]];
    [self.ipaService cancelCurrentTask];
}

- (void)browsePath:(id)sender {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = NO;
    panel.canChooseDirectories = YES;
    panel.canCreateDirectories = YES;
    panel.allowsMultipleSelection = NO;
    panel.prompt = @"选择";
    panel.message = @"选择 IPA 文件的解压输出目录";
    panel.directoryURL = self.selectedOutputPath ?: [self recentDirectoryForKey:IPASpeedLastOutputDirectoryKey];

    if ([panel runModal] == NSModalResponseOK) {
        [self setSelectedOutputPath:panel.URL persist:YES];
        [self log:[NSString stringWithFormat:@"输出根目录: %@", panel.URL.path]];
        [self.statusBarView setStatusText:@"输出目录已更新" detail:panel.URL.path];
        [self.statusBarView setStatusColor:[NSColor systemBlueColor]];
    }
}

- (void)extractIPA:(id)sender {
    if (self.currentModel && ![self currentModelCanExtractIPA]) {
        [self showAlert:@"无需解压" message:@"当前已载入 Payload，可以直接检查、删除 embedded 或重新打包"];
        return;
    }

    if (!self.currentModel || !self.selectedOutputPath) {
        [self showAlert:@"错误" message:@"请先导入 IPA 文件并选择输出目录"];
        return;
    }

    [self clearLog];
    [self log:@"========================================"];
    [self log:@"开始解压 IPA"];
    [self log:[NSString stringWithFormat:@"文件: %@", self.currentModel.fileURL.path]];
    [self log:[NSString stringWithFormat:@"输出根目录: %@", self.selectedOutputPath.path]];
    [self log:@"========================================"];
    [self.statusBarView setStatusText:@"正在解压" detail:self.currentModel.fileURL.lastPathComponent];
    [self.statusBarView setStatusColor:[NSColor systemBlueColor]];
    [self.resultListView clearResultsWithMessage:@"解压完成后可以运行 SDK 检查"];

    [self beginOperationAllowingCancel:YES];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *error = nil;
        NSURL *appURL = [self.ipaService extractIPA:self.currentModel.fileURL
                                              toURL:self.selectedOutputPath
                                             error:&error];

        dispatch_async(dispatch_get_main_queue(), ^{
            [self endOperation];

            if (appURL) {
                self.currentModel.extractedPath = appURL;
                self.currentModel.isExtracted = YES;

                [self log:@"========================================"];
                [self log:@"解压成功"];
                [self log:[NSString stringWithFormat:@"App 路径: %@", appURL.path]];
                [self log:@"========================================"];

                [self parseAndDisplayIPAInfo:appURL];
                [self.statusBarView setStatusText:@"解压成功" detail:[NSString stringWithFormat:@"输出到 %@", appURL.path]];
                [self.statusBarView setStatusColor:[NSColor systemGreenColor]];
                [self refreshIdleControlState];
            } else if (error.code == IPAErrorCancelled) {
                [self log:@"========================================"];
                [self log:@"操作已取消"];
                [self log:@"========================================"];
                [self.statusBarView setStatusText:@"已取消" detail:@"解压输出已清理"];
                [self.statusBarView setStatusColor:[NSColor systemOrangeColor]];
            } else {
                [self log:@"========================================"];
                [self logErrorWithPrefix:@"解压失败" error:error];
                [self log:@"========================================"];
                [self.statusBarView setStatusText:@"解压失败" detail:error.localizedDescription ?: @"未知错误"];
                [self.statusBarView setStatusColor:[NSColor systemRedColor]];
                [self showAlert:@"解压失败" message:error.localizedDescription ?: @"未知错误"];
            }
        });
    });
}

- (void)removeEmbedded:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA 或选择 Payload"];
        return;
    }

    [self log:@"========================================"];
    [self log:@"开始递归删除 embedded.mobileprovision 文件"];
    [self log:@"========================================"];
    [self.statusBarView setStatusText:@"正在删除 embedded" detail:self.currentModel.extractedPath.path];
    [self.statusBarView setStatusColor:[NSColor systemOrangeColor]];

    [self beginOperationAllowingCancel:NO];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *error = nil;
        NSArray *deletedFiles = [self.ipaService removeAllEmbeddedProvisions:self.currentModel.extractedPath
                                                                        error:&error];

        dispatch_async(dispatch_get_main_queue(), ^{
            [self endOperation];

            if (deletedFiles.count > 0) {
                [self log:[NSString stringWithFormat:@"成功删除 %lu 个 embedded.mobileprovision 文件", (unsigned long)deletedFiles.count]];
                for (NSString *file in deletedFiles) {
                    [self log:[NSString stringWithFormat:@"  - %@", file]];
                }
                [self log:@"========================================"];
                [self.statusBarView setStatusText:@"删除完成" detail:[NSString stringWithFormat:@"已删除 %lu 个文件", (unsigned long)deletedFiles.count]];
                [self.statusBarView setStatusColor:[NSColor systemGreenColor]];
            } else if (error) {
                [self logErrorWithPrefix:@"删除失败" error:error];
                [self log:@"========================================"];
                [self.statusBarView setStatusText:@"删除失败" detail:error.localizedDescription];
                [self.statusBarView setStatusColor:[NSColor systemRedColor]];
                [self showAlert:@"删除失败" message:error.localizedDescription ?: @"未知错误"];
            } else {
                [self log:@"未找到任何 embedded.mobileprovision 文件"];
                [self log:@"========================================"];
                [self.statusBarView setStatusText:@"未找到 embedded" detail:@"无需删除"];
                [self.statusBarView setStatusColor:[NSColor systemBlueColor]];
            }
        });
    });
}

- (void)repackIPA:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA 或选择 Payload"];
        return;
    }

    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = NO;
    panel.canChooseDirectories = YES;
    panel.canCreateDirectories = YES;
    panel.allowsMultipleSelection = NO;
    panel.prompt = @"保存";
    panel.message = @"选择保存 app.ipa 的目录";
    panel.directoryURL = [self recentDirectoryForKey:IPASpeedLastRepackDirectoryKey] ?: self.selectedOutputPath;

    if ([panel runModal] != NSModalResponseOK) {
        return;
    }

    NSURL *destDir = panel.URL;
    [[NSUserDefaults standardUserDefaults] setObject:destDir.path forKey:IPASpeedLastRepackDirectoryKey];
    [self log:@"========================================"];
    [self log:@"开始重新打包为 app.ipa"];
    [self log:[NSString stringWithFormat:@"源目录: %@", self.currentModel.extractedPath.path]];
    [self log:[NSString stringWithFormat:@"目标目录: %@", destDir.path]];
    [self log:@"========================================"];
    [self.statusBarView setStatusText:@"正在打包" detail:destDir.path];
    [self.statusBarView setStatusColor:[NSColor systemBlueColor]];

    [self beginOperationAllowingCancel:YES];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *error = nil;
        BOOL success = [self.ipaService repackAsAppIPA:self.currentModel.extractedPath
                                           toDirectory:destDir
                                                 error:&error];

        dispatch_async(dispatch_get_main_queue(), ^{
            [self endOperation];

            if (success) {
                NSURL *outputFile = [destDir URLByAppendingPathComponent:@"app.ipa"];
                [self log:@"========================================"];
                [self log:@"打包成功"];
                [self log:[NSString stringWithFormat:@"输出文件: %@", outputFile.path]];
                [self log:@"========================================"];
                [self.statusBarView setStatusText:@"打包成功" detail:outputFile.path];
                [self.statusBarView setStatusColor:[NSColor systemGreenColor]];
            } else if (error.code == IPAErrorCancelled) {
                [self log:@"========================================"];
                [self log:@"操作已取消"];
                [self log:@"========================================"];
                [self.statusBarView setStatusText:@"已取消" detail:@"临时打包文件已清理"];
                [self.statusBarView setStatusColor:[NSColor systemOrangeColor]];
            } else {
                [self log:@"========================================"];
                [self logErrorWithPrefix:@"打包失败" error:error];
                [self log:@"========================================"];
                [self.statusBarView setStatusText:@"打包失败" detail:error.localizedDescription ?: @"未知错误"];
                [self.statusBarView setStatusColor:[NSColor systemRedColor]];
                [self showAlert:@"打包失败" message:error.localizedDescription ?: @"未知错误"];
            }
        });
    });
}

- (void)openInFinder:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA 或选择 Payload"];
        return;
    }

    [[NSWorkspace sharedWorkspace] openURL:self.currentModel.extractedPath];
    [self log:[NSString stringWithFormat:@"已在访达中打开: %@", self.currentModel.extractedPath.path]];
    [self.statusBarView setStatusText:@"已打开访达" detail:self.currentModel.extractedPath.path];
    [self.statusBarView setStatusColor:[NSColor systemBlueColor]];
}

- (void)openInVSCode:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA 或选择 Payload"];
        return;
    }

    [self.ipaService openWithVSCode:self.currentModel.extractedPath.path];
    [self log:[NSString stringWithFormat:@"已请求 VSCode 打开: %@", self.currentModel.extractedPath.path]];
    [self.statusBarView setStatusText:@"已请求 VSCode 打开" detail:self.currentModel.extractedPath.path];
    [self.statusBarView setStatusColor:[NSColor systemBlueColor]];
}

- (void)exportInfoPlist:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA 或选择 Payload"];
        return;
    }

    NSSavePanel *panel = [NSSavePanel savePanel];
    panel.nameFieldStringValue = @"Info.plist";
    panel.prompt = @"导出";
    panel.directoryURL = self.selectedOutputPath;

    if ([panel runModal] != NSModalResponseOK) {
        return;
    }

    NSError *error = nil;
    if ([self.ipaService exportInfoPlist:self.currentModel.extractedPath toURL:panel.URL error:&error]) {
        [self log:[NSString stringWithFormat:@"Info.plist 已导出: %@", panel.URL.path]];
        [self.statusBarView setStatusText:@"导出完成" detail:panel.URL.path];
        [self.statusBarView setStatusColor:[NSColor systemGreenColor]];
    } else {
        [self logErrorWithPrefix:@"导出失败" error:error];
        [self.statusBarView setStatusText:@"导出失败" detail:error.localizedDescription ?: @"未知错误"];
        [self.statusBarView setStatusColor:[NSColor systemRedColor]];
        [self showAlert:@"导出失败" message:error.localizedDescription ?: @"未知错误"];
    }
}

- (void)checkOMSDKPlist:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA 或选择 Payload"];
        return;
    }

    [self runSDKCheckWithTitle:@"OMSDK"
                     workBlock:^NSDictionary *(NSError **error) {
                         return [self.ipaService checkOMSDKInfoPlist:self.currentModel.extractedPath error:error];
                     }
                  successBlock:^(NSDictionary *result) {
                      [self logOMSDKCheckResult:result];
                      [self displayOMSDKResult:result];
                  }];
}

- (void)check3387SDKPlist:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA 或选择 Payload"];
        return;
    }

    [self runSDKCheckWithTitle:@"3387 SDK"
                     workBlock:^NSDictionary *(NSError **error) {
                         return [self.ipaService check3387SDKInfoPlist:self.currentModel.extractedPath error:error];
                     }
                  successBlock:^(NSDictionary *result) {
                      [self log3387SDKCheckResult:result];
                      [self display3387SDKResult:result];
                  }];
}

#pragma mark - DropAreaViewDelegate

- (void)dropAreaView:(DropAreaView *)view didReceiveFile:(NSURL *)fileURL {
    [self clearLog];
    [self log:@"已载入 IPA 文件"];
    [self log:[NSString stringWithFormat:@"文件: %@", fileURL.path]];

    self.currentModel = [[IPAModel alloc] initWithFileURL:fileURL];
    [self.currentModel parseInfo:nil];
    self.currentModel.extractedPath = nil;
    self.currentModel.isExtracted = NO;
    self.iconImageView.image = [NSImage imageWithSystemSymbolName:@"app.fill" accessibilityDescription:@"App"];

    [self previewCurrentIPA];
    [self setSelectedOutputPath:[self defaultOutputPathForIPA:fileURL] persist:NO];
    [self refreshInfoDisplay];

    self.dropAreaView.currentFileURL = fileURL;
    self.dropAreaView.collapsed = YES;
    [self.dropAreaHeightConstraint uninstall];
    [self.dropAreaView mas_updateConstraints:^(MASConstraintMaker *make) {
        self.dropAreaHeightConstraint = make.height.mas_equalTo(62);
    }];

    [self.resultListView clearResultsWithMessage:@"解压完成后可以运行 SDK 检查"];
    [self.statusBarView setStatusText:@"已载入 · 等待解压" detail:self.selectedOutputPath.path];
    [self.statusBarView setStatusColor:[NSColor systemBlueColor]];
    [self refreshIdleControlState];
}

- (void)dropAreaView:(DropAreaView *)view didReceivePayloadDirectory:(NSURL *)payloadURL {
    [self clearLog];
    [self log:@"已选择 Payload 目录"];
    [self log:[NSString stringWithFormat:@"目录: %@", payloadURL.path]];

    NSError *error = nil;
    NSURL *appURL = [self.ipaService appURLInPayloadDirectory:payloadURL error:&error];
    if (!appURL) {
        [self logErrorWithPrefix:@"载入 Payload 失败" error:error];
        [self.statusBarView setStatusText:@"Payload 载入失败" detail:error.localizedDescription ?: @"未知错误"];
        [self.statusBarView setStatusColor:[NSColor systemRedColor]];
        [self showAlert:@"Payload 载入失败" message:error.localizedDescription ?: @"Payload 中找不到 .app"];
        return;
    }

    NSURL *payloadDirectory = [appURL URLByDeletingLastPathComponent];
    NSURL *outputRoot = [payloadDirectory URLByDeletingLastPathComponent];

    self.currentModel = [[IPAModel alloc] initWithFileURL:payloadDirectory];
    self.currentModel.fileSize = [self folderSizeAtURL:payloadDirectory];
    self.currentModel.extractedPath = appURL;
    self.currentModel.isExtracted = YES;
    self.currentModel.appIcon = nil;
    self.iconImageView.image = [NSImage imageWithSystemSymbolName:@"app.fill" accessibilityDescription:@"App"];

    [self setSelectedOutputPath:outputRoot persist:NO];
    [self parseAndDisplayIPAInfo:appURL];

    self.dropAreaView.currentFileURL = payloadDirectory;
    self.dropAreaView.collapsed = YES;
    [self.dropAreaHeightConstraint uninstall];
    [self.dropAreaView mas_updateConstraints:^(MASConstraintMaker *make) {
        self.dropAreaHeightConstraint = make.height.mas_equalTo(62);
    }];

    [self.resultListView clearResultsWithMessage:@"Payload 已载入，可以直接运行 SDK 检查"];
    [self.statusBarView setStatusText:@"已载入 Payload · 可直接操作" detail:appURL.path];
    [self.statusBarView setStatusColor:[NSColor systemGreenColor]];
    [self log:[NSString stringWithFormat:@"App 路径: %@", appURL.path]];
    [self refreshIdleControlState];
}

#pragma mark - Model Display

- (void)previewCurrentIPA {
    NSError *error = nil;
    NSDictionary *info = [self.ipaService previewIPAInfo:self.currentModel.fileURL error:&error];
    if (!info) {
        [self log:[NSString stringWithFormat:@"预览信息读取失败，后续仍可解压: %@", error.localizedDescription ?: @"未知错误"]];
        return;
    }

    [self applyInfoDictionary:info toModel:self.currentModel];
    NSImage *iconImage = info[@"iconImage"];
    if ([iconImage isKindOfClass:[NSImage class]]) {
        self.currentModel.appIcon = iconImage;
        self.iconImageView.image = iconImage;
    }

    [self log:@"已读取 IPA 预览信息"];
}

- (void)parseAndDisplayIPAInfo:(NSURL *)appURL {
    NSError *error = nil;
    NSDictionary *info = [self.ipaService parseIPAInfo:appURL error:&error];
    if (info) {
        [self applyInfoDictionary:info toModel:self.currentModel];
    } else {
        [self logErrorWithPrefix:@"读取 App 信息失败" error:error];
    }

    NSImage *appIcon = [self.ipaService extractAppIcon:appURL error:&error];
    if (appIcon) {
        self.currentModel.appIcon = appIcon;
        self.iconImageView.image = appIcon;
    }

    [self refreshInfoDisplay];
}

- (void)applyInfoDictionary:(NSDictionary *)info toModel:(IPAModel *)model {
    NSString *bundleID = info[@"bundleID"];
    NSString *appName = info[@"appName"];
    NSString *shortVersion = info[@"shortVersion"];
    NSString *buildVersion = info[@"buildVersion"];
    NSString *minOSVersion = info[@"minOSVersion"];

    if ([bundleID isKindOfClass:[NSString class]]) {
        model.bundleID = bundleID;
    }
    if ([appName isKindOfClass:[NSString class]] && appName.length > 0) {
        model.appName = appName;
    }
    if ([shortVersion isKindOfClass:[NSString class]]) {
        model.shortVersion = shortVersion;
    }
    if ([buildVersion isKindOfClass:[NSString class]]) {
        model.buildVersion = buildVersion;
    }
    if ([minOSVersion isKindOfClass:[NSString class]]) {
        model.minOSVersion = minOSVersion;
    }
}

- (void)refreshInfoDisplay {
    if (!self.currentModel) {
        self.appNameLabel.stringValue = @"应用名称：-";
        self.bundleLabel.stringValue = @"Bundle ID：-";
        self.versionLabel.stringValue = @"版本：-";
        self.iosVersionLabel.stringValue = @"最低 iOS：-";
        self.sizeLabel.stringValue = @"文件大小：-";
        self.pathTextField.stringValue = @"未选择";
        self.iconImageView.image = [NSImage imageWithSystemSymbolName:@"app.fill" accessibilityDescription:@"App"];
        return;
    }

    NSString *appName = self.currentModel.appName.length > 0 ? self.currentModel.appName : [self.currentModel.fileURL.lastPathComponent stringByDeletingPathExtension];
    NSString *bundleID = self.currentModel.bundleID.length > 0 ? self.currentModel.bundleID : @"-";
    NSString *shortVersion = self.currentModel.shortVersion.length > 0 ? self.currentModel.shortVersion : @"-";
    NSString *buildVersion = self.currentModel.buildVersion.length > 0 ? self.currentModel.buildVersion : @"-";
    NSString *minOSVersion = self.currentModel.minOSVersion.length > 0 ? self.currentModel.minOSVersion : @"-";
    NSString *sizeString = [NSByteCountFormatter stringFromByteCount:self.currentModel.fileSize
                                                          countStyle:NSByteCountFormatterCountStyleFile];

    self.appNameLabel.stringValue = [NSString stringWithFormat:@"应用名称：%@", appName];
    self.bundleLabel.stringValue = [NSString stringWithFormat:@"Bundle ID：%@", bundleID];
    self.versionLabel.stringValue = [NSString stringWithFormat:@"版本：%@ (%@)", shortVersion, buildVersion];
    self.iosVersionLabel.stringValue = [NSString stringWithFormat:@"最低 iOS：%@", minOSVersion];
    self.sizeLabel.stringValue = [NSString stringWithFormat:@"文件大小：%@", sizeString];
    if (self.currentModel.appIcon) {
        self.iconImageView.image = self.currentModel.appIcon;
    }
}

- (NSUInteger)folderSizeAtURL:(NSURL *)folderURL {
    NSDirectoryEnumerator<NSURL *> *enumerator = [[NSFileManager defaultManager] enumeratorAtURL:folderURL
                                                                      includingPropertiesForKeys:@[NSURLFileSizeKey]
                                                                                         options:NSDirectoryEnumerationSkipsHiddenFiles
                                                                                    errorHandler:nil];

    unsigned long long totalSize = 0;
    for (NSURL *url in enumerator) {
        NSNumber *fileSize = nil;
        if ([url getResourceValue:&fileSize forKey:NSURLFileSizeKey error:nil]) {
            totalSize += fileSize.unsignedLongLongValue;
        }
    }

    return totalSize > NSUIntegerMax ? NSUIntegerMax : (NSUInteger)totalSize;
}

#pragma mark - Path Defaults

- (NSURL *)defaultOutputPathForIPA:(NSURL *)ipaURL {
    NSURL *recentURL = [self recentDirectoryForKey:IPASpeedLastOutputDirectoryKey];
    if (recentURL) {
        return recentURL;
    }

    NSURL *ipaDirectory = [ipaURL URLByDeletingLastPathComponent];
    return [ipaDirectory URLByAppendingPathComponent:@"IPAspeed Output" isDirectory:YES];
}

- (NSURL *)recentDirectoryForKey:(NSString *)key {
    NSString *path = [[NSUserDefaults standardUserDefaults] stringForKey:key];
    if (path.length == 0) {
        return nil;
    }

    BOOL isDirectory = NO;
    if ([[NSFileManager defaultManager] fileExistsAtPath:path isDirectory:&isDirectory] && isDirectory) {
        return [NSURL fileURLWithPath:path isDirectory:YES];
    }

    return nil;
}

- (void)setSelectedOutputPath:(NSURL *)selectedOutputPath persist:(BOOL)persist {
    _selectedOutputPath = selectedOutputPath;
    self.pathTextField.stringValue = selectedOutputPath.path ?: @"未选择";

    if (persist && selectedOutputPath.path.length > 0) {
        [[NSUserDefaults standardUserDefaults] setObject:selectedOutputPath.path forKey:IPASpeedLastOutputDirectoryKey];
    }

    [self refreshIdleControlState];
}

#pragma mark - State

- (void)beginOperationAllowingCancel:(BOOL)allowsCancel {
    self.isOperationRunning = YES;
    self.browseButton.enabled = NO;
    self.dropAreaView.selectFileButton.enabled = NO;
    self.dropAreaView.selectPayloadButton.enabled = NO;
    self.pathTextField.enabled = NO;
    [self updateActionButtonsForExtractedApp:NO];
    [self setPaperButton:self.extractButton available:NO disabledReason:@"操作运行中"];
    self.progressIndicator.hidden = NO;
    [self.progressIndicator startAnimation:nil];
    self.stopButton.hidden = !allowsCancel;
    self.stopButton.enabled = allowsCancel;
}

- (void)endOperation {
    [self.progressIndicator stopAnimation:nil];
    self.progressIndicator.hidden = YES;
    self.stopButton.hidden = YES;
    self.stopButton.enabled = NO;
    self.isOperationRunning = NO;
    self.browseButton.enabled = YES;
    self.dropAreaView.selectFileButton.enabled = YES;
    self.dropAreaView.selectPayloadButton.enabled = YES;
    self.pathTextField.enabled = YES;
    [self refreshIdleControlState];
}

- (void)updateActionButtonsForExtractedApp:(BOOL)hasExtractedApp {
    NSString *reason = @"请先解压 IPA 或选择 Payload";
    [self setPaperButton:self.removeEmbeddedButton available:hasExtractedApp disabledReason:reason];
    [self setPaperButton:self.repackButton available:hasExtractedApp disabledReason:reason];
    [self setPaperButton:self.openInFinderButton available:hasExtractedApp disabledReason:reason];
    [self setPaperButton:self.openInVSCodeButton available:hasExtractedApp disabledReason:reason];
    [self setPaperButton:self.exportPlistButton available:hasExtractedApp disabledReason:reason];
    [self setPaperButton:self.checkOMSDKPlistButton available:hasExtractedApp disabledReason:reason];
    [self setPaperButton:self.check3387SDKPlistButton available:hasExtractedApp disabledReason:reason];
}

- (void)refreshIdleControlState {
    BOOL hasIPA = self.currentModel != nil;
    BOOL hasOutput = self.selectedOutputPath != nil;
    BOOL hasExtractedApp = self.currentModel.isExtracted && self.currentModel.extractedPath != nil;
    BOOL canExtract = hasIPA && hasOutput && [self currentModelCanExtractIPA];
    NSString *extractReason = hasIPA
        ? ([self currentModelCanExtractIPA] ? @"请确认输出目录" : @"Payload 已载入，无需解压")
        : @"请先导入 IPA 或选择 Payload";

    [self setPaperButton:self.extractButton
               available:canExtract
          disabledReason:extractReason];
    self.browseButton.enabled = !self.isOperationRunning;
    self.dropAreaView.selectFileButton.enabled = !self.isOperationRunning;
    self.dropAreaView.selectPayloadButton.enabled = !self.isOperationRunning;
    self.pathTextField.enabled = !self.isOperationRunning;
    [self updateActionButtonsForExtractedApp:hasExtractedApp];
}

- (BOOL)currentModelCanExtractIPA {
    return [[self.currentModel.fileURL.pathExtension lowercaseString] isEqualToString:@"ipa"];
}

- (void)setPaperButton:(NSButton *)button available:(BOOL)available disabledReason:(NSString *)disabledReason {
    button.enabled = !self.isOperationRunning;
    button.alphaValue = self.isOperationRunning ? 0.52 : (available ? 1.0 : 0.72);
    button.toolTip = available ? nil : disabledReason;
}

#pragma mark - SDK Results

- (void)runSDKCheckWithTitle:(NSString *)title
                   workBlock:(NSDictionary *(^)(NSError **error))workBlock
                successBlock:(void (^)(NSDictionary *result))successBlock {
    [self log:@"========================================"];
    [self log:[NSString stringWithFormat:@"开始检查 %@ Info.plist 配置", title]];
    [self log:@"========================================"];
    [self.statusBarView setStatusText:[NSString stringWithFormat:@"正在检查 %@", title] detail:self.currentModel.extractedPath.path];
    [self.statusBarView setStatusColor:[NSColor systemBlueColor]];
    [self beginOperationAllowingCancel:NO];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *error = nil;
        NSDictionary *result = workBlock(&error);

        dispatch_async(dispatch_get_main_queue(), ^{
            [self endOperation];
            if (result) {
                successBlock(result);
                [self log:@"========================================"];
                [self log:@"检查完成"];
                [self log:@"========================================"];
            } else {
                [self log:@"检查失败"];
                [self logErrorWithPrefix:@"错误" error:error];
                [self.statusBarView setStatusText:@"检查失败" detail:error.localizedDescription ?: @"未知错误"];
                [self.statusBarView setStatusColor:[NSColor systemRedColor]];
                [self showAlert:@"检查失败" message:error.localizedDescription ?: @"未知错误"];
            }
        });
    });
}

- (void)displayOMSDKResult:(NSDictionary *)result {
    NSDictionary *urlSchemes = result[@"URLSchemes"];
    NSDictionary *ats = result[@"ATS"];
    NSDictionary *privacy = result[@"Privacy"];
    NSDictionary *querySchemes = result[@"QuerySchemes"];

    NSArray<NSString *> *missingPrivacy = [self missingPrivacyNamesForOMSDK:privacy];
    NSArray<NSDictionary *> *items = @[
        [self resultItemWithTitle:@"Gamekey URL Scheme"
                           passed:[urlSchemes[@"hasGamekey"] boolValue]
                           status:[urlSchemes[@"hasGamekey"] boolValue] ? @"通过" : @"缺少"
                           detail:[urlSchemes[@"hasGamekey"] boolValue] ? [NSString stringWithFormat:@"Gamekey: %@", urlSchemes[@"gamekey"]] : @"未找到 OM 开头的 Gamekey"],
        [self resultItemWithTitle:@"ATS 任意加载"
                           passed:[ats[@"allowsArbitraryLoads"] boolValue]
                           status:[ats[@"allowsArbitraryLoads"] boolValue] ? @"通过" : @"缺少"
                           detail:[ats[@"allowsArbitraryLoads"] boolValue] ? @"NSAllowsArbitraryLoads = YES" : @"需要 NSAllowsArbitraryLoads = YES"],
        [self resultItemWithTitle:@"隐私权限说明"
                           passed:missingPrivacy.count == 0
                           status:missingPrivacy.count == 0 ? @"通过" : [NSString stringWithFormat:@"缺少 %lu 项", (unsigned long)missingPrivacy.count]
                           detail:missingPrivacy.count == 0 ? @"媒体库、相机、相册已配置" : [NSString stringWithFormat:@"缺少: %@", [missingPrivacy componentsJoinedByString:@", "]]],
        [self querySchemesItemWithTitle:@"白名单 Schemes" result:querySchemes]
    ];

    [self displaySDKItems:items title:@"OMSDK 检查结果"];
}

- (void)display3387SDKResult:(NSDictionary *)result {
    NSDictionary *camera = result[@"Camera"];
    NSDictionary *microphone = result[@"Microphone"];
    NSDictionary *querySchemes = result[@"QuerySchemes"];
    NSDictionary *urlSchemes = result[@"URLSchemes"];

    NSArray<NSDictionary *> *items = @[
        [self valueCheckItemWithTitle:@"相机权限" result:camera keyName:@"NSCameraUsageDescription"],
        [self valueCheckItemWithTitle:@"麦克风权限" result:microphone keyName:@"NSMicrophoneUsageDescription"],
        [self querySchemesItemWithTitle:@"白名单 Schemes" result:querySchemes],
        [self resultItemWithTitle:@"TTES URL Scheme"
                           passed:[urlSchemes[@"hasTTES"] boolValue]
                           status:[urlSchemes[@"hasTTES"] boolValue] ? @"通过" : @"缺少"
                           detail:[urlSchemes[@"hasTTES"] boolValue] ? [NSString stringWithFormat:@"TTES: %@", urlSchemes[@"ttesValue"]] : @"未找到 TTES 开头的 URL Scheme"]
    ];

    [self displaySDKItems:items title:@"3387 SDK 检查结果"];
}

- (NSArray<NSString *> *)missingPrivacyNamesForOMSDK:(NSDictionary *)privacy {
    NSMutableArray<NSString *> *missing = [NSMutableArray array];
    if (![privacy[@"appleMusic"][@"exists"] boolValue]) {
        [missing addObject:@"NSAppleMusicUsageDescription"];
    }
    if (![privacy[@"camera"][@"exists"] boolValue]) {
        [missing addObject:@"NSCameraUsageDescription"];
    }
    if (![privacy[@"photoLibrary"][@"exists"] boolValue]) {
        [missing addObject:@"NSPhotoLibraryUsageDescription"];
    }
    return missing;
}

- (NSDictionary *)valueCheckItemWithTitle:(NSString *)title result:(NSDictionary *)result keyName:(NSString *)keyName {
    BOOL passed = [result[@"exists"] boolValue];
    NSString *value = result[@"value"];
    return [self resultItemWithTitle:title
                              passed:passed
                              status:passed ? @"通过" : @"缺少"
                              detail:passed ? [NSString stringWithFormat:@"%@: %@", keyName, value] : [NSString stringWithFormat:@"缺少 %@", keyName]];
}

- (NSDictionary *)querySchemesItemWithTitle:(NSString *)title result:(NSDictionary *)result {
    NSArray *missingSchemes = result[@"missingSchemes"];
    BOOL passed = missingSchemes.count == 0;
    NSString *status = passed ? @"通过" : [NSString stringWithFormat:@"缺少 %lu 项", (unsigned long)missingSchemes.count];
    NSString *detail = passed
        ? [NSString stringWithFormat:@"已配置 %@/%@ 项", result[@"foundCount"], result[@"totalCount"]]
        : [NSString stringWithFormat:@"缺少: %@", [missingSchemes componentsJoinedByString:@", "]];

    return [self resultItemWithTitle:title passed:passed status:status detail:detail];
}

- (NSDictionary *)resultItemWithTitle:(NSString *)title
                               passed:(BOOL)passed
                               status:(NSString *)status
                               detail:(NSString *)detail {
    return @{
        SDKResultItemTitleKey: title ?: @"-",
        SDKResultItemStatusKey: status ?: @"",
        SDKResultItemDetailKey: detail ?: @"",
        SDKResultItemStateKey: passed ? @"pass" : @"fail"
    };
}

- (void)displaySDKItems:(NSArray<NSDictionary *> *)items title:(NSString *)title {
    NSUInteger issueCount = 0;
    for (NSDictionary *item in items) {
        NSString *state = item[SDKResultItemStateKey];
        if (![state isEqualToString:@"pass"]) {
            issueCount++;
        }
    }

    NSString *summary = issueCount == 0 ? @"全部通过" : [NSString stringWithFormat:@"缺少 %lu 项", (unsigned long)issueCount];
    [self.resultListView setTitle:title summary:summary items:items];
    [self.statusBarView setStatusText:[title stringByReplacingOccurrencesOfString:@"结果" withString:@"完成"] detail:summary];
    [self.statusBarView setStatusColor:issueCount == 0 ? [NSColor systemGreenColor] : [NSColor systemRedColor]];
}

- (void)logOMSDKCheckResult:(NSDictionary *)result {
    NSDictionary *urlSchemes = result[@"URLSchemes"];
    [self log:@"【URL Schemes】"];
    [self log:[NSString stringWithFormat:@"  状态: %@", urlSchemes[@"status"]]];
    if ([urlSchemes[@"hasGamekey"] boolValue]) {
        [self log:[NSString stringWithFormat:@"  Gamekey: %@", urlSchemes[@"gamekey"]]];
    } else {
        [self log:@"  未找到 Gamekey 配置"];
    }
    [self log:@""];

    NSDictionary *ats = result[@"ATS"];
    [self log:@"【ATS (允许任意加载)】"];
    [self log:[NSString stringWithFormat:@"  状态: %@", ats[@"status"]]];
    [self log:@""];

    [self log:@"【隐私权限说明】"];
    NSDictionary *privacy = result[@"Privacy"];
    [self log:[NSString stringWithFormat:@"  媒体库访问: %@", privacy[@"appleMusic"][@"status"]]];
    [self log:[NSString stringWithFormat:@"  相机访问: %@", privacy[@"camera"][@"status"]]];
    [self log:[NSString stringWithFormat:@"  相册访问: %@", privacy[@"photoLibrary"][@"status"]]];
    [self log:@""];

    NSDictionary *querySchemes = result[@"QuerySchemes"];
    [self log:@"【LSApplicationQueriesSchemes】"];
    [self log:[NSString stringWithFormat:@"  状态: %@", querySchemes[@"status"]]];
    [self log:[NSString stringWithFormat:@"  已配置: %@/%@ 项", querySchemes[@"foundCount"], querySchemes[@"totalCount"]]];

    NSArray *missingSchemes = querySchemes[@"missingSchemes"];
    if (missingSchemes.count > 0) {
        [self log:[NSString stringWithFormat:@"  缺少: %@", [missingSchemes componentsJoinedByString:@", "]]];
    } else {
        [self log:@"  配置完整"];
    }
}

- (void)log3387SDKCheckResult:(NSDictionary *)result {
    NSDictionary *camera = result[@"Camera"];
    [self log:@"【NSCameraUsageDescription (相机权限)】"];
    [self log:[NSString stringWithFormat:@"  状态: %@", camera[@"status"]]];
    if ([camera[@"exists"] boolValue]) {
        [self log:[NSString stringWithFormat:@"  值: %@", camera[@"value"]]];
    }
    [self log:@""];

    NSDictionary *microphone = result[@"Microphone"];
    [self log:@"【NSMicrophoneUsageDescription (麦克风权限)】"];
    [self log:[NSString stringWithFormat:@"  状态: %@", microphone[@"status"]]];
    if ([microphone[@"exists"] boolValue]) {
        [self log:[NSString stringWithFormat:@"  值: %@", microphone[@"value"]]];
    }
    [self log:@""];

    NSDictionary *querySchemes = result[@"QuerySchemes"];
    [self log:@"【LSApplicationQueriesSchemes (白名单)】"];
    [self log:[NSString stringWithFormat:@"  状态: %@", querySchemes[@"status"]]];
    [self log:[NSString stringWithFormat:@"  已配置: %@/%@ 项", querySchemes[@"foundCount"], querySchemes[@"totalCount"]]];

    NSArray *missingSchemes = querySchemes[@"missingSchemes"];
    if (missingSchemes.count > 0) {
        [self log:[NSString stringWithFormat:@"  缺少: %@", [missingSchemes componentsJoinedByString:@", "]]];
    } else {
        [self log:@"  配置完整"];
    }
    [self log:@""];

    NSDictionary *urlSchemes = result[@"URLSchemes"];
    [self log:@"【CFBundleURLTypes (URL Schemes)】"];
    [self log:[NSString stringWithFormat:@"  状态: %@", urlSchemes[@"status"]]];
    if ([urlSchemes[@"hasTTES"] boolValue]) {
        [self log:[NSString stringWithFormat:@"  TTES 值: %@", urlSchemes[@"ttesValue"]]];
    } else {
        [self log:@"  未找到 TTES 开头的 URL Scheme"];
    }
}

#pragma mark - Logging

- (void)logErrorWithPrefix:(NSString *)prefix error:(NSError *)error {
    NSString *message = error.localizedDescription ?: @"未知错误";
    [self log:[NSString stringWithFormat:@"%@: %@", prefix, message]];

    NSString *reason = error.userInfo[NSLocalizedFailureReasonErrorKey];
    if (reason.length > 0) {
        [self log:reason];
    }
}

- (void)log:(NSString *)message {
    if (!message) {
        return;
    }

    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"HH:mm:ss";
    NSString *timeString = [formatter stringFromDate:[NSDate date]];
    NSString *logMessage = [NSString stringWithFormat:@"[%@] %@\n", timeString, message];

    if ([NSThread isMainThread]) {
        [self appendLog:logMessage];
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self appendLog:logMessage];
        });
    }
}

- (void)appendLog:(NSString *)logMessage {
    if (!self.logTextView) {
        return;
    }

    NSString *currentText = self.logTextView.string ?: @"";
    self.logTextView.string = [currentText stringByAppendingString:logMessage];
    [self.logTextView scrollRangeToVisible:NSMakeRange(self.logTextView.string.length, 0)];
}

- (void)clearLog {
    if (!self.logTextView) {
        return;
    }

    if ([NSThread isMainThread]) {
        self.logTextView.string = @"";
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            self.logTextView.string = @"";
        });
    }
}

- (void)showAlert:(NSString *)title message:(NSString *)message {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = title;
    alert.informativeText = message ?: @"";
    [alert runModal];
}

@end
