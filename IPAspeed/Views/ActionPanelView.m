// ActionPanelView.m
#import "ActionPanelView.h"

@interface ActionPanelView ()
@property (nonatomic, strong) NSTextField *infoLabel;
@property (nonatomic, strong) NSButton *extractButton;
@property (nonatomic, strong) NSButton *extractAndOpenButton;
@property (nonatomic, strong) NSButton *removeEmbeddedButton;
@property (nonatomic, strong) NSButton *bundleIDButton;
@property (nonatomic, strong) NSButton *repackButton;
@property (nonatomic, strong) NSButton *exportPlistButton;
@property (nonatomic, strong) NSButton *checkOMSDKPlistButton;
@end

@implementation ActionPanelView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self setupUI];
    }
    return self;
}

- (void)setupUI {
    // 信息标签
    self.infoLabel = [[NSTextField alloc] initWithFrame:NSZeroRect];
    self.infoLabel.editable = NO;
    self.infoLabel.selectable = YES;
    self.infoLabel.bezeled = NO;
    self.infoLabel.drawsBackground = NO;
    self.infoLabel.alignment = NSTextAlignmentCenter;
    [self addSubview:self.infoLabel];

    // 创建按钮
    self.extractButton = [self createButton:@"📂 解压到输出目录" action:@selector(extract:)];
    self.extractAndOpenButton = [self createButton:@"📂 解压并在 Finder 中打开" action:@selector(extractAndOpen:)];
    self.removeEmbeddedButton = [self createButton:@"🗑️ 删除 embedded.mobileprovision" action:@selector(removeEmbedded:)];
    self.bundleIDButton = [self createButton:@"📋 复制 Bundle ID" action:@selector(copyBundleID:)];
    self.repackButton = [self createButton:@"📦 重新打包成 IPA" action:@selector(repack:)];
    self.exportPlistButton = [self createButton:@"📄 导出 Info.plist" action:@selector(exportPlist:)];
    self.checkOMSDKPlistButton = [self createButton:@"🔍 检查 OMSDK Info.plist" action:@selector(checkOMSDKPlist:)];

    [self layoutButtons];
}

- (NSButton *)createButton:(NSString *)title action:(SEL)action {
    NSButton *button = [NSButton buttonWithTitle:title target:self action:action];
    button.bezelStyle = NSBezelStyleRounded;
    [self addSubview:button];
    return button;
}

- (void)layoutButtons {
    // 简单的垂直布局
    NSRect bounds = self.bounds;
    CGFloat y = bounds.size.height - 40;
    CGFloat buttonHeight = 30;
    CGFloat spacing = 10;

    self.infoLabel.frame = NSMakeRect(20, y, bounds.size.width - 40, 30);
    y -= 40;

    NSArray *buttons = @[
        self.extractButton,
        self.extractAndOpenButton,
        self.removeEmbeddedButton,
        self.bundleIDButton,
        self.repackButton,
        self.exportPlistButton,
        self.checkOMSDKPlistButton
    ];

    for (NSButton *button in buttons) {
        button.frame = NSMakeRect(20, y, bounds.size.width - 40, buttonHeight);
        y -= (buttonHeight + spacing);
    }
}

- (void)updateWithModel:(IPAModel *)model {
    self.model = model;
    NSString *sizeStr = [NSByteCountFormatter stringFromByteCount:model.fileSize
                                                       countStyle:NSByteCountFormatterCountStyleFile];
    self.infoLabel.stringValue = [NSString stringWithFormat:@"📦 %@\n大小: %@",
                                  model.bundleID ?: @"未知", sizeStr];
}

#pragma mark - Actions

- (void)extract:(id)sender {
    [self.delegate actionPanelDidClickExtract:self.model];
}

- (void)extractAndOpen:(id)sender {
    [self.delegate actionPanelDidClickExtractAndOpen:self.model];
}

- (void)removeEmbedded:(id)sender {
    [self.delegate actionPanelDidClickRemoveEmbedded:self.model];
}

- (void)copyBundleID:(id)sender {
    [self.delegate actionPanelDidClickCopyBundleID:self.model];
}

- (void)repack:(id)sender {
    [self.delegate actionPanelDidClickRepack:self.model];
}

- (void)exportPlist:(id)sender {
    [self.delegate actionPanelDidClickExportPlist:self.model];
}

- (void)checkOMSDKPlist:(id)sender {
    [self.delegate actionPanelDidClickCheckOMSDKPlist:self.model];
}

@end
