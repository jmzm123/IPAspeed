// DropAreaView.m
#import "DropAreaView.h"
#import <Masonry/Masonry.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

@interface DropAreaView ()
@property (nonatomic, assign) BOOL isDragging;
@property (nonatomic, strong) NSTextField *mainTextLabel;
@property (nonatomic, strong) NSTextField *subTextLabel;
@end

@implementation DropAreaView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self registerForDraggedTypes:@[NSPasteboardTypeFileURL]];
        self.wantsLayer = YES;
        self.layer.cornerRadius = 12;
        [self setupSubviews];
    }
    return self;
}

- (void)setCurrentFileURL:(NSURL *)currentFileURL {
    _currentFileURL = currentFileURL;
    [self updateText];
    [self updateLayoutForCurrentState];
    [self setNeedsDisplay:YES];
}

- (void)setCollapsed:(BOOL)collapsed {
    if (_collapsed == collapsed) {
        return;
    }

    _collapsed = collapsed;
    [self updateText];
    [self updateLayoutForCurrentState];
    [self setNeedsDisplay:YES];
}

- (void)setupSubviews {
    // 主文字标签
    self.mainTextLabel = [[NSTextField alloc] initWithFrame:NSZeroRect];
    self.mainTextLabel.editable = NO;
    self.mainTextLabel.bezeled = NO;
    self.mainTextLabel.drawsBackground = NO;
    self.mainTextLabel.alignment = NSTextAlignmentCenter;
    self.mainTextLabel.font = [NSFont boldSystemFontOfSize:18];
    self.mainTextLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.mainTextLabel];

    // 副文字标签
    self.subTextLabel = [[NSTextField alloc] initWithFrame:NSZeroRect];
    self.subTextLabel.editable = NO;
    self.subTextLabel.bezeled = NO;
    self.subTextLabel.drawsBackground = NO;
    self.subTextLabel.alignment = NSTextAlignmentCenter;
    self.subTextLabel.font = [NSFont systemFontOfSize:12];
    self.subTextLabel.textColor = [NSColor colorWithCalibratedRed:0.24 green:0.20 blue:0.14 alpha:0.76];
    self.subTextLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.subTextLabel];

    // 选择文件按钮
    self.selectFileButton = [NSButton buttonWithTitle:@"选择 IPA 文件" target:self action:@selector(selectFile:)];
    self.selectFileButton.bezelStyle = NSBezelStyleTexturedRounded;
    self.selectFileButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.selectFileButton];

    self.selectPayloadButton = [NSButton buttonWithTitle:@"选择 Payload" target:self action:@selector(selectPayload:)];
    self.selectPayloadButton.bezelStyle = NSBezelStyleTexturedRounded;
    self.selectPayloadButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.selectPayloadButton];

    // 初始化文字
    [self updateText];
    [self updateLayoutForCurrentState];
}

- (void)updateText {
    if (self.currentFileURL) {
        NSString *sourceName = [self isIPAFileURL:self.currentFileURL] ? @"IPA" : @"Payload";
        self.mainTextLabel.stringValue = self.currentFileURL.lastPathComponent;
        self.subTextLabel.stringValue = self.isCollapsed
            ? [NSString stringWithFormat:@"已载入 %@，输出目录可在左侧调整", sourceName]
            : [NSString stringWithFormat:@"已载入 %@，可以继续操作或重新选择", sourceName];
        self.mainTextLabel.textColor = [NSColor colorWithCalibratedRed:0.13 green:0.11 blue:0.08 alpha:1.0];
        [self applyButtonTitle:@"重新选 IPA" toButton:self.selectFileButton];
        [self applyButtonTitle:@"重新选 Payload" toButton:self.selectPayloadButton];
        self.selectFileButton.hidden = !self.isCollapsed;
        self.selectPayloadButton.hidden = !self.isCollapsed;
    } else {
        self.mainTextLabel.stringValue = @"拖拽 IPA 或 Payload 到这里";
        self.subTextLabel.stringValue = @"也可以点按钮选择 .ipa 文件或已解压目录";
        self.mainTextLabel.textColor = [NSColor colorWithCalibratedRed:0.13 green:0.11 blue:0.08 alpha:1.0];
        [self applyButtonTitle:@"选择 IPA 文件" toButton:self.selectFileButton];
        [self applyButtonTitle:@"选择 Payload" toButton:self.selectPayloadButton];
        self.selectFileButton.hidden = NO;
        self.selectPayloadButton.hidden = NO;
    }
}

- (void)applyButtonTitle:(NSString *)title toButton:(NSButton *)button {
    button.title = title;
    NSFont *font = button.font ?: [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    button.attributedTitle = [[NSAttributedString alloc] initWithString:title
                                                             attributes:@{
        NSForegroundColorAttributeName: [NSColor colorWithCalibratedRed:0.13 green:0.11 blue:0.08 alpha:1.0],
        NSFontAttributeName: font
    }];
}

- (void)updateLayoutForCurrentState {
    BOOL compact = self.isCollapsed && self.currentFileURL != nil;

    self.mainTextLabel.alignment = compact ? NSTextAlignmentLeft : NSTextAlignmentCenter;
    self.subTextLabel.alignment = compact ? NSTextAlignmentLeft : NSTextAlignmentCenter;
    self.mainTextLabel.font = compact ? [NSFont boldSystemFontOfSize:14] : [NSFont boldSystemFontOfSize:18];
    self.subTextLabel.font = [NSFont systemFontOfSize:12];

    [self.mainTextLabel mas_remakeConstraints:^(MASConstraintMaker *make) {
        if (compact) {
            make.left.equalTo(self).offset(18);
            make.top.equalTo(self).offset(11);
            make.right.lessThanOrEqualTo(self.selectFileButton.mas_left).offset(-12);
        } else {
            make.centerX.equalTo(self);
            make.centerY.equalTo(self).offset(-20);
            make.left.greaterThanOrEqualTo(self).offset(16);
            make.right.lessThanOrEqualTo(self).offset(-16);
        }
    }];

    [self.subTextLabel mas_remakeConstraints:^(MASConstraintMaker *make) {
        if (compact) {
            make.left.equalTo(self.mainTextLabel);
            make.top.equalTo(self.mainTextLabel.mas_bottom).offset(3);
            make.right.lessThanOrEqualTo(self.selectFileButton.mas_left).offset(-12);
        } else {
            make.centerX.equalTo(self);
            make.top.equalTo(self.mainTextLabel.mas_bottom).offset(8);
            make.left.greaterThanOrEqualTo(self).offset(16);
            make.right.lessThanOrEqualTo(self).offset(-16);
        }
    }];

    [self.selectFileButton mas_remakeConstraints:^(MASConstraintMaker *make) {
        if (compact) {
            make.centerY.equalTo(self);
            make.right.equalTo(self.selectPayloadButton.mas_left).offset(-8);
            make.width.mas_equalTo(108);
            make.height.mas_equalTo(30);
        } else {
            make.right.equalTo(self.mas_centerX).offset(-6);
            make.top.equalTo(self.subTextLabel.mas_bottom).offset(20);
            make.width.mas_equalTo(140);
        }
    }];

    [self.selectPayloadButton mas_remakeConstraints:^(MASConstraintMaker *make) {
        if (compact) {
            make.centerY.equalTo(self);
            make.right.equalTo(self).offset(-16);
            make.width.mas_equalTo(124);
            make.height.mas_equalTo(30);
        } else {
            make.left.equalTo(self.mas_centerX).offset(6);
            make.top.equalTo(self.selectFileButton);
            make.width.mas_equalTo(140);
        }
    }];
}

- (void)selectFile:(id)sender {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = YES;
    panel.canChooseDirectories = NO;
    panel.allowsMultipleSelection = NO;
    panel.prompt = @"选择";
    panel.message = @"选择 IPA 文件";
    UTType *ipaType = [UTType typeWithFilenameExtension:@"ipa"];
    if (ipaType) {
        panel.allowedContentTypes = @[ipaType];
    }

    if ([panel runModal] == NSModalResponseOK) {
        NSURL *fileURL = panel.URL;
        if ([self isIPAFileURL:fileURL]) {
            [self.delegate dropAreaView:self didReceiveFile:fileURL];
        }
    }
}

- (void)selectPayload:(id)sender {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = NO;
    panel.canChooseDirectories = YES;
    panel.allowsMultipleSelection = NO;
    panel.prompt = @"选择";
    panel.message = @"选择已解压 IPA 的 Payload 文件夹";

    if ([panel runModal] == NSModalResponseOK) {
        [self.delegate dropAreaView:self didReceivePayloadDirectory:panel.URL];
    }
}

- (void)resetView {
    self.currentFileURL = nil;
    self.collapsed = NO;
    [self setNeedsDisplay:YES];
}

- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender {
    NSURL *fileURL = [self firstDraggedFileURL:sender];
    if ([self isIPAFileURL:fileURL] || [self isPayloadDirectoryURL:fileURL]) {
        self.isDragging = YES;
        [self setNeedsDisplay:YES];
        return NSDragOperationCopy;
    }
    return NSDragOperationNone;
}

- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)sender {
    NSURL *fileURL = [self firstDraggedFileURL:sender];
    return ([self isIPAFileURL:fileURL] || [self isPayloadDirectoryURL:fileURL]) ? NSDragOperationCopy : NSDragOperationNone;
}

- (void)draggingExited:(id<NSDraggingInfo>)sender {
    self.isDragging = NO;
    [self setNeedsDisplay:YES];
}

- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender {
    self.isDragging = NO;
    [self setNeedsDisplay:YES];

    NSURL *fileURL = [self firstDraggedFileURL:sender];
    if ([self isIPAFileURL:fileURL]) {
        [self.delegate dropAreaView:self didReceiveFile:fileURL];
        return YES;
    }
    if ([self isPayloadDirectoryURL:fileURL]) {
        [self.delegate dropAreaView:self didReceivePayloadDirectory:fileURL];
        return YES;
    }

    return NO;
}

- (NSURL *)firstDraggedFileURL:(id<NSDraggingInfo>)sender {
    NSDictionary *options = @{NSPasteboardURLReadingFileURLsOnlyKey: @YES};
    NSArray<NSURL *> *urls = [[sender draggingPasteboard] readObjectsForClasses:@[[NSURL class]]
                                                                        options:options];
    return urls.firstObject;
}

- (BOOL)isIPAFileURL:(NSURL *)fileURL {
    return fileURL.isFileURL && [[fileURL.pathExtension lowercaseString] isEqualToString:@"ipa"];
}

- (BOOL)isPayloadDirectoryURL:(NSURL *)fileURL {
    if (!fileURL.isFileURL) {
        return NO;
    }

    BOOL isDirectory = NO;
    BOOL exists = [[NSFileManager defaultManager] fileExistsAtPath:fileURL.path isDirectory:&isDirectory];
    return exists && isDirectory && [fileURL.lastPathComponent isEqualToString:@"Payload"];
}

- (void)drawRect:(NSRect)dirtyRect {
    NSRect bounds = self.bounds;

    NSColor *backgroundColor;
    NSColor *borderColor;
    CGFloat borderWidth;

    if (self.isDragging) {
        backgroundColor = [NSColor colorWithCalibratedRed:0.96 green:0.86 blue:0.58 alpha:1.0];
        borderColor = [NSColor colorWithCalibratedRed:0.14 green:0.12 blue:0.08 alpha:0.95];
        borderWidth = 2.2;
    } else if (self.isCollapsed && self.currentFileURL) {
        backgroundColor = [NSColor colorWithCalibratedRed:0.95 green:0.86 blue:0.62 alpha:1.0];
        borderColor = [NSColor colorWithCalibratedRed:0.14 green:0.12 blue:0.08 alpha:0.95];
        borderWidth = 1.7;
    } else {
        backgroundColor = [NSColor colorWithCalibratedRed:0.96 green:0.90 blue:0.70 alpha:1.0];
        borderColor = [NSColor colorWithCalibratedRed:0.14 green:0.12 blue:0.08 alpha:0.86];
        borderWidth = 1.7;
    }

    [backgroundColor setFill];
    NSBezierPath *backgroundPath = [NSBezierPath bezierPathWithRoundedRect:bounds xRadius:6 yRadius:6];
    [backgroundPath fill];

    [borderColor setStroke];
    NSBezierPath *borderPath = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(bounds, borderWidth/2, borderWidth/2) xRadius:6 yRadius:6];
    if (!self.isCollapsed || !self.currentFileURL) {
        CGFloat dashPattern[] = {8.0, 4.0};
        [borderPath setLineDash:dashPattern count:2 phase:0];
    }
    [borderPath setLineWidth:borderWidth];
    [borderPath stroke];
}

@end
