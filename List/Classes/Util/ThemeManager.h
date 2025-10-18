//
//  ThemeManager.h
//  Easy List
//
//  Created by olive on 26/06/18.
//

#import <Foundation/Foundation.h>

FOUNDATION_EXPORT NSString *ThemeDidChangeColorNotification;
FOUNDATION_EXPORT NSString *ListViewPreferencesDidChangeNotification;

typedef enum : NSInteger {
	FirstThemeColor = 0,

	ThemeColorGold = 0,
	ThemeColorYellow,
	ThemeColorGreen,
	ThemeColorPink,
	ThemeColorBlue,
	ThemeColorGray,

	ThemeColorsCount,
	DefaultThemeColor = ThemeColorYellow
} ThemeColorIndex;


@interface ThemeManager : NSObject

@property (nonatomic) BOOL showSeparatorLinesInList;
@property (nonatomic) BOOL fillColor;
@property (nonatomic) ThemeColorIndex themeIndex;
- (NSArray <UIColor*>*)themeColors;
- (UIColor *)themeColor;

+(ThemeManager*)sharedManager;

@end
