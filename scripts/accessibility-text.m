// Prints the texts of the app's windows, as VoiceOver is given them, when the app quits:
// scripts/variant-references.sh builds this library and loads it into a copy of the app
// (DYLD_INSERT_LIBRARIES). The Mac App Store edition is built without `--dump-accessibility`
// (scripts/verify-appstore.sh refuses the attribute it needs), and what ships must not change for
// a check: hence a reader outside the app, the same for both editions.
//
// One line per element that says something: "role: label = value (help: ...) (dimmed)". Left out:
// images and scroll bars, the nesting and the class names, which change with the macOS version.

#import <AppKit/AppKit.h>

/// The text of an attribute, empty when there is none. Asks first whether the element has it: on
/// macOS 26 SwiftUI's elements have no `accessibilityTitle`, and the exception ended the reading.
static NSString *text(id element, SEL attribute) {
    if (![element respondsToSelector:attribute]) return @"";
    id value = ((id (*)(id, SEL))[element methodForSelector:attribute])(element, attribute);
    if ([value isKindOfClass:NSAttributedString.class]) return [value string];
    return value ? [value description] : @"";
}

static NSString *line(id element) {
    static NSDictionary<NSString *, NSString *> *roles;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        roles = @{
            NSAccessibilityStaticTextRole : @"text",
            NSAccessibilityButtonRole : @"button",
            NSAccessibilityCheckBoxRole : @"switch",
            NSAccessibilityPopUpButtonRole : @"picker",
            NSAccessibilityMenuButtonRole : @"menu",
            NSAccessibilityLinkRole : @"link",
            NSAccessibilityGroupRole : @"group",
            @"AXHeading" : @"heading",
        };
    });
    NSString *axRole = text(element, @selector(accessibilityRole));
    if ([@[ NSAccessibilityImageRole, NSAccessibilityScrollBarRole, NSAccessibilityValueIndicatorRole ]
            containsObject:axRole]) return nil;
    NSString *role = roles[axRole] ?: axRole;
    NSString *label = text(element, @selector(accessibilityLabel));
    if (label.length == 0) label = text(element, @selector(accessibilityTitle));
    NSString *value = text(element, @selector(accessibilityValue));
    BOOL isSwitch = [role isEqual:@"switch"];
    if (isSwitch) value = value.boolValue ? @"on" : @"off";
    // An AppKit button has a state, always 0.
    if ([role isEqual:@"button"] && [value isEqual:@"0"]) value = @"";
    NSString *help = text(element, @selector(accessibilityHelp));
    if ([help isEqual:label]) help = @"";
    if (label.length + value.length + help.length == 0) return nil;

    NSMutableString *line = [NSMutableString stringWithFormat:@"%@:", role];
    if (label.length > 0) [line appendFormat:@" %@", label];
    if (value.length > 0) [line appendFormat:label.length > 0 || isSwitch ? @" = %@" : @" %@", value];
    if (help.length > 0) [line appendFormat:@" (help: %@)", help];
    if ([@[ @"button", @"switch", @"picker", @"menu" ] containsObject:role]
        && [element respondsToSelector:@selector(isAccessibilityEnabled)] && ![element isAccessibilityEnabled])
        [line appendString:@" (dimmed)"];
    return [line stringByReplacingOccurrencesOfString:@"\n" withString:@" "];
}

static void printTexts(id element, int depth) {
    if (depth > 30 || ![element respondsToSelector:@selector(accessibilityRole)]) return;
    NSString *said = line(element);
    if (said) printf("%s\n", said.UTF8String);
    if (![element respondsToSelector:@selector(accessibilityChildren)]) return;
    for (id child in [element accessibilityChildren]) printTexts(child, depth + 1);
}

__attribute__((constructor)) static void start(void) {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserverForName:NSApplicationWillFinishLaunchingNotification object:nil queue:nil
                    usingBlock:^(NSNotification *note) {
        // SwiftUI only builds its accessibility tree for an assistive technology.
        #pragma clang diagnostic push
        #pragma clang diagnostic ignored "-Wdeprecated-declarations"
        [NSApp accessibilitySetValue:@YES forAttribute:@"AXEnhancedUserInterface"];
        #pragma clang diagnostic pop
    }];
    [center addObserverForName:NSApplicationWillTerminateNotification object:nil queue:nil
                    usingBlock:^(NSNotification *note) {
        for (NSWindow *window in NSApp.windows) {
            if (!window.visible || !(window.styleMask & NSWindowStyleMaskTitled)) continue;
            printf("window: %s\n", window.title.UTF8String);
            printTexts(window.contentView, 0);
        }
        // Its absence tells the script that the reading was cut short.
        printf("(end)\n");
        fflush(stdout);
    }];
}
