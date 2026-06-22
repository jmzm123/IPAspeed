#import "StatusBarView.h"
#import <Masonry/Masonry.h>

@interface StatusBarView ()

@property (nonatomic, strong) NSView *statusDot;
@property (nonatomic, strong) NSTextField *statusLabel;
@property (nonatomic, strong) NSTextField *detailLabel;

@end

@implementation StatusBarView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self setupUI];
    }
    return self;
}

- (instancetype)initWithFillColor:(NSColor *)fillColor {
    self = [super initWithFillColor:fillColor];
    if (self) {
        [self setupUI];
    }
    return self;
}

- (void)setupUI {
    self.statusDot = [[NSView alloc] initWithFrame:NSZeroRect];
    self.statusDot.wantsLayer = YES;
    self.statusDot.layer.cornerRadius = 5.0;
    self.statusDot.layer.backgroundColor = [NSColor systemBlueColor].CGColor;
    self.statusDot.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.statusDot];

    self.statusLabel = [NSTextField labelWithString:@"准备就绪"];
    self.statusLabel.font = [NSFont boldSystemFontOfSize:14];
    self.statusLabel.textColor = [NSColor colorWithCalibratedRed:0.13 green:0.11 blue:0.08 alpha:1.0];
    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.statusLabel];

    self.detailLabel = [NSTextField labelWithString:@"拖入或选择 IPA 文件开始"];
    self.detailLabel.font = [NSFont systemFontOfSize:12];
    self.detailLabel.textColor = [NSColor colorWithCalibratedRed:0.24 green:0.20 blue:0.14 alpha:0.78];
    self.detailLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
    self.detailLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.detailLabel];

    [self.statusDot mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(14);
        make.centerY.equalTo(self);
        make.size.mas_equalTo(CGSizeMake(10, 10));
    }];

    [self.statusLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.statusDot.mas_right).offset(10);
        make.centerY.equalTo(self);
        make.width.greaterThanOrEqualTo(@90);
    }];

    [self.detailLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.statusLabel.mas_right).offset(12);
        make.right.equalTo(self).offset(-14);
        make.centerY.equalTo(self);
    }];
}

- (void)setStatusText:(NSString *)status detail:(nullable NSString *)detail {
    self.statusLabel.stringValue = status ?: @"";
    self.detailLabel.stringValue = detail ?: @"";
}

- (void)setStatusColor:(NSColor *)color {
    self.statusDot.layer.backgroundColor = color.CGColor;
}

@end
