#import "SDKResultListView.h"
#import <Masonry/Masonry.h>

NSString *const SDKResultItemTitleKey = @"title";
NSString *const SDKResultItemStatusKey = @"status";
NSString *const SDKResultItemDetailKey = @"detail";
NSString *const SDKResultItemStateKey = @"state";

@interface SDKResultListView ()

@property (nonatomic, strong) NSTextField *titleLabel;
@property (nonatomic, strong) NSTextField *summaryLabel;
@property (nonatomic, strong) NSStackView *stackView;

@end

@implementation SDKResultListView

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
    self.titleLabel = [NSTextField labelWithString:@"检查结果"];
    self.titleLabel.font = [NSFont boldSystemFontOfSize:15];
    self.titleLabel.textColor = [NSColor colorWithCalibratedRed:0.13 green:0.11 blue:0.08 alpha:1.0];
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.titleLabel];

    self.summaryLabel = [NSTextField labelWithString:@"运行 SDK 检查后会显示便签清单"];
    self.summaryLabel.font = [NSFont systemFontOfSize:12];
    self.summaryLabel.textColor = [NSColor colorWithCalibratedRed:0.24 green:0.20 blue:0.14 alpha:0.76];
    self.summaryLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    self.summaryLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.summaryLabel];

    self.stackView = [[NSStackView alloc] init];
    self.stackView.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.stackView.spacing = 8;
    self.stackView.alignment = NSLayoutAttributeLeading;
    self.stackView.distribution = NSStackViewDistributionGravityAreas;
    self.stackView.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.stackView];

    [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self).offset(14);
        make.left.equalTo(self).offset(14);
        make.right.equalTo(self).offset(-14);
    }];

    [self.summaryLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.titleLabel.mas_bottom).offset(4);
        make.left.right.equalTo(self.titleLabel);
    }];

    [self.stackView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.summaryLabel.mas_bottom).offset(12);
        make.left.equalTo(self).offset(14);
        make.right.equalTo(self).offset(-14);
        make.bottom.lessThanOrEqualTo(self).offset(-14);
    }];

    [self clearResultsWithMessage:@"运行 SDK 检查后会显示便签清单"];
}

- (void)setTitle:(NSString *)title summary:(NSString *)summary items:(NSArray<NSDictionary *> *)items {
    self.titleLabel.stringValue = title ?: @"检查结果";
    self.summaryLabel.stringValue = summary ?: @"";
    [self clearStack];

    for (NSDictionary *item in items) {
        NSView *itemView = [self itemViewForItem:item];
        [self.stackView addArrangedSubview:itemView];
        [itemView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.width.equalTo(self.stackView);
            make.height.greaterThanOrEqualTo(@54);
        }];
    }
}

- (void)clearResultsWithMessage:(NSString *)message {
    self.titleLabel.stringValue = @"检查结果";
    self.summaryLabel.stringValue = message ?: @"";
    [self clearStack];

    NSTextField *placeholder = [NSTextField labelWithString:@"等待检查"];
    placeholder.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    placeholder.textColor = [NSColor colorWithCalibratedRed:0.24 green:0.20 blue:0.14 alpha:0.72];
    placeholder.alignment = NSTextAlignmentCenter;
    placeholder.translatesAutoresizingMaskIntoConstraints = NO;
    [self.stackView addArrangedSubview:placeholder];
    [placeholder mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.equalTo(self.stackView);
        make.height.mas_equalTo(34);
    }];
}

- (void)clearStack {
    for (NSView *view in self.stackView.arrangedSubviews.copy) {
        [self.stackView removeArrangedSubview:view];
        [view removeFromSuperview];
    }
}

- (NSView *)itemViewForItem:(NSDictionary *)item {
    NSString *state = item[SDKResultItemStateKey] ?: @"neutral";
    StickyCardView *card = [[StickyCardView alloc] initWithFillColor:[self colorForState:state]];
    card.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *titleLabel = [NSTextField labelWithString:item[SDKResultItemTitleKey] ?: @"-"];
    titleLabel.font = [NSFont boldSystemFontOfSize:12];
    titleLabel.textColor = [NSColor colorWithCalibratedRed:0.13 green:0.11 blue:0.08 alpha:1.0];
    titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:titleLabel];

    NSTextField *statusLabel = [NSTextField labelWithString:item[SDKResultItemStatusKey] ?: @""];
    statusLabel.font = [NSFont systemFontOfSize:12 weight:NSFontWeightSemibold];
    statusLabel.textColor = [NSColor colorWithCalibratedRed:0.13 green:0.11 blue:0.08 alpha:1.0];
    statusLabel.alignment = NSTextAlignmentRight;
    statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:statusLabel];

    NSTextField *detailLabel = [NSTextField labelWithString:item[SDKResultItemDetailKey] ?: @""];
    detailLabel.font = [NSFont systemFontOfSize:11];
    detailLabel.textColor = [NSColor colorWithCalibratedRed:0.24 green:0.20 blue:0.14 alpha:0.78];
    detailLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    detailLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:detailLabel];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(card).offset(8);
        make.left.equalTo(card).offset(10);
        make.right.lessThanOrEqualTo(statusLabel.mas_left).offset(-8);
    }];

    [statusLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(titleLabel);
        make.right.equalTo(card).offset(-10);
        make.width.mas_equalTo(86);
    }];

    [detailLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(titleLabel.mas_bottom).offset(4);
        make.left.equalTo(titleLabel);
        make.right.equalTo(card).offset(-10);
        make.bottom.equalTo(card).offset(-8);
    }];

    return card;
}

- (NSColor *)colorForState:(NSString *)state {
    if ([state isEqualToString:@"pass"]) {
        return [NSColor colorWithCalibratedRed:0.78 green:0.88 blue:0.68 alpha:1.0];
    }
    if ([state isEqualToString:@"warn"]) {
        return [NSColor colorWithCalibratedRed:0.94 green:0.77 blue:0.50 alpha:1.0];
    }
    if ([state isEqualToString:@"fail"]) {
        return [NSColor colorWithCalibratedRed:0.91 green:0.63 blue:0.56 alpha:1.0];
    }
    return [NSColor colorWithCalibratedRed:0.94 green:0.88 blue:0.67 alpha:1.0];
}

@end
