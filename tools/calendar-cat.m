#import <AppKit/AppKit.h>
#import <EventKit/EventKit.h>
#import <math.h>

typedef NS_ENUM(NSInteger, CalendarMode) {
    CalendarModeWaiting,
    CalendarModeSystem,
    CalendarModeText,
};

@interface CalendarCat : NSObject <NSApplicationDelegate, NSWindowDelegate>
@property (strong) EKEventStore *store;
@property (strong) NSPanel *panel;
@property (strong) NSTextField *titleLabel;
@property (strong) NSTextField *timeLabel;
@property (strong) NSURL *textURL;
@property (strong) NSDate *nextStart;
@property (copy) NSString *nextTitle;
@property (copy) NSString *emptyMessage;
@property (strong) NSDate *refreshAfter;
@property CalendarMode mode;
@end

@implementation CalendarCat

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    self.textURL = [NSBundle.mainBundle.bundleURL.URLByDeletingLastPathComponent
        URLByAppendingPathComponent:@"yotei.txt"];
    [self createPanel];
    self.store = [EKEventStore new];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(calendarChanged:)
        name:EKEventStoreChangedNotification object:self.store];
    [self configureCalendar];
    NSTimer *timer = [NSTimer timerWithTimeInterval:1 target:self
        selector:@selector(updateDisplay:) userInfo:nil repeats:YES];
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
    [self updateDisplay:nil];
}

- (void)createPanel {
    NSRect contentRect = NSMakeRect(0, 0, 275, 71);
    self.panel = [[NSPanel alloc] initWithContentRect:contentRect
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskUtilityWindow
        backing:NSBackingStoreBuffered defer:NO];
    self.panel.title = @"予定の猫";
    self.panel.delegate = self;
    self.panel.level = NSFloatingWindowLevel;
    self.panel.hidesOnDeactivate = NO;
    self.panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
                                    NSWindowCollectionBehaviorFullScreenAuxiliary;

    NSTextField *cat = [NSTextField labelWithString:@"🐱"];
    cat.font = [NSFont systemFontOfSize:28];
    cat.frame = NSMakeRect(13, 17, 38, 39);
    [self.panel.contentView addSubview:cat];

    self.titleLabel = [NSTextField labelWithString:@""];
    self.titleLabel.font = [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold];
    self.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    self.titleLabel.frame = NSMakeRect(58, 38, 203, 20);
    [self.panel.contentView addSubview:self.titleLabel];

    self.timeLabel = [NSTextField labelWithString:@""];
    self.timeLabel.textColor = NSColor.secondaryLabelColor;
    self.timeLabel.frame = NSMakeRect(58, 14, 203, 19);
    [self.panel.contentView addSubview:self.timeLabel];

    NSScreen *screen = NSScreen.mainScreen;
    if (screen) {
        NSRect visible = screen.visibleFrame;
        [self.panel setFrameOrigin:NSMakePoint(NSMaxX(visible) - self.panel.frame.size.width - 16,
                                              NSMinY(visible) + 16)];
    }
    [self.panel orderFrontRegardless];
}

- (void)windowWillClose:(NSNotification *)notification {
    [NSApp terminate:nil];
}

- (void)configureCalendar {
    EKAuthorizationStatus status = [EKEventStore authorizationStatusForEntityType:EKEntityTypeEvent];
    if (status == EKAuthorizationStatusFullAccess) {
        self.mode = CalendarModeSystem;
    } else if (status == EKAuthorizationStatusNotDetermined) {
        self.mode = CalendarModeWaiting;
        [self.store requestFullAccessToEventsWithCompletion:^(BOOL granted, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                self.mode = granted && !error ? CalendarModeSystem : CalendarModeText;
                self.refreshAfter = nil;
                [self updateDisplay:nil];
            });
        }];
    } else {
        self.mode = CalendarModeText;
    }
}

- (void)calendarChanged:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.refreshAfter = nil;
        [self updateDisplay:nil];
    });
}

- (void)considerTitle:(NSString *)title start:(NSDate *)start after:(NSDate *)now {
    if (!start || [start compare:now] == NSOrderedAscending ||
        (self.nextStart && [start compare:self.nextStart] != NSOrderedAscending)) {
        return;
    }
    self.nextStart = start;
    self.nextTitle = title.length ? title : @"無題の予定";
}

- (void)readCalendarAfter:(NSDate *)now {
    NSArray<EKCalendar *> *calendars = [self.store calendarsForEntityType:EKEntityTypeEvent];
    if (!calendars.count) {
        [self readTextAfter:now];
        return;
    }

    NSCalendar *calendar = NSCalendar.currentCalendar;
    NSDate *from = now;
    for (NSNumber *days in @[@7, @30, @365]) {
        NSDate *to = [calendar dateByAddingUnit:NSCalendarUnitDay value:days.integerValue toDate:now options:0];
        NSPredicate *predicate = [self.store predicateForEventsWithStartDate:from endDate:to calendars:calendars];
        for (EKEvent *event in [self.store eventsMatchingPredicate:predicate]) {
            if (event.status != EKEventStatusCanceled) {
                [self considerTitle:event.title start:event.startDate after:now];
            }
        }
        if (self.nextStart) return;
        from = to;
    }
    self.emptyMessage = @"今後1年の予定なし";
}

- (void)readTextAfter:(NSDate *)now {
    NSString *contents = [NSString stringWithContentsOfURL:self.textURL encoding:NSUTF8StringEncoding error:nil];
    self.emptyMessage = contents ? @"yotei.txt に今後の予定なし" : @"yotei.txt を読めません";
    if (!contents) return;

    NSDateFormatter *format = [NSDateFormatter new];
    format.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    format.timeZone = NSTimeZone.localTimeZone;
    format.dateFormat = @"yyyy-MM-dd HH:mm";
    NSCharacterSet *space = NSCharacterSet.whitespaceCharacterSet;
    BOOL invalid = NO;
    for (NSString *line in [contents componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]) {
        NSString *entry = [line stringByTrimmingCharactersInSet:space];
        if (!entry.length || [entry hasPrefix:@"#"]) continue;
        if (entry.length < 18 || ![space characterIsMember:[entry characterAtIndex:16]]) {
            invalid = YES;
            continue;
        }
        NSString *stamp = [entry substringToIndex:16];
        NSString *title = [[entry substringFromIndex:17] stringByTrimmingCharactersInSet:space];
        NSDate *start = [format dateFromString:stamp];
        if (!start || !title.length || ![[format stringFromDate:start] isEqualToString:stamp]) {
            invalid = YES;
            continue;
        }
        [self considerTitle:title start:start after:now];
    }
    if (invalid) self.emptyMessage = @"yotei.txt の書式を確認";
}

- (void)updateDisplay:(NSTimer *)timer {
    if (self.mode == CalendarModeWaiting) {
        self.titleLabel.stringValue = @"カレンダーの許可を確認中";
        return;
    }
    NSDate *now = [NSDate date];
    if (!self.refreshAfter || [now compare:self.refreshAfter] != NSOrderedAscending ||
        (self.nextStart && [self.nextStart compare:now] == NSOrderedAscending)) {
        self.nextStart = nil;
        self.nextTitle = nil;
        self.refreshAfter = [now dateByAddingTimeInterval:30];
        if (self.mode == CalendarModeSystem &&
            [EKEventStore authorizationStatusForEntityType:EKEntityTypeEvent] == EKAuthorizationStatusFullAccess) {
            [self readCalendarAfter:now];
        } else {
            [self readTextAfter:now];
        }
    }
    self.titleLabel.stringValue = self.nextTitle ?: self.emptyMessage;
    self.titleLabel.toolTip = self.nextTitle;
    self.timeLabel.stringValue = self.nextStart ? [NSString stringWithFormat:@"あと %ld 分",
        (long)ceil(MAX(0, [self.nextStart timeIntervalSinceDate:now]) / 60)] : @"";
}

@end

int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        __attribute__((objc_precise_lifetime)) CalendarCat *cat = [CalendarCat new];
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        app.delegate = cat;
        [app run];
    }
    return 0;
}
