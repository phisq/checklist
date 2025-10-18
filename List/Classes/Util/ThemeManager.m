//
//  ThemeManager.m
//  Easy List
//
//  Created by olive on 26/06/18.
//

#import "ThemeManager.h"
#import "Util.h"

NSString *ThemeDidChangeColorNotification = @"ThemeDidChangeNotification";
NSString *ListViewPreferencesDidChangeNotification = @"ListViewPreferencesDidChangeNotificatio";

NSString *ThemeKey = @"ThemeKeyColor";
NSString *ThemeKeySeparatorLines = @"ThemeKeySeparatorLines";
NSString *ThemeKeyFillColor = @"ThemeKeyFillColor";

@implementation ThemeManager

#pragma mark - Singleton

+(ThemeManager*)sharedManager {
	static ThemeManager* manager = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		manager = [[ThemeManager alloc] init];
	});

	return manager;
}


- (instancetype)init {
	self = [super init];
	if (self) {
		//theme
		NSNumber *number = [Util objectForKeyInSharedUserDefaults:ThemeKey];
		if(number) {
			_themeIndex = number.integerValue;
		} else {
			_themeIndex = DefaultThemeColor;
			[Util setObject:[NSNumber numberWithInteger:self.themeIndex] forKeyInSharedUserDefaults:ThemeKey];
		}

		//separator lines
		number = [Util objectForKeyInSharedUserDefaults:ThemeKeySeparatorLines];
		if(number) {
			_showSeparatorLinesInList = number.boolValue;
		} else {
			_showSeparatorLinesInList = YES;
			[Util setObject:[NSNumber numberWithBool:self.showSeparatorLinesInList] forKeyInSharedUserDefaults:ThemeKeySeparatorLines];
		}

		//fill color
		number = [Util objectForKeyInSharedUserDefaults:ThemeKeyFillColor];
		if(number) {
			_fillColor = number.boolValue;
		} else {
			_fillColor = YES;
			[Util setObject:[NSNumber numberWithBool:self.fillColor] forKeyInSharedUserDefaults:ThemeKeyFillColor];
		}
	}
	return self;
}


#pragma mark - Public Methods

-(NSArray <UIColor*>*)themeColors {
	NSMutableArray<UIColor*> *temp = [NSMutableArray array];
	UIColor *color = nil;
	for(ThemeColorIndex colorIndex=FirstThemeColor; colorIndex<ThemeColorsCount; colorIndex++) {
		color = [self colorForThemeIndex:colorIndex];
		if(color) {
			[temp addObject:color];
		}
	}
	return [NSArray arrayWithArray:temp];
}


- (UIColor*)themeColor {
	return [self colorForThemeIndex:self.themeIndex];
}


- (void)setThemeIndex:(ThemeColorIndex) index {
	_themeIndex = index;
	[Util setObject:[NSNumber numberWithInteger:self.themeIndex] forKeyInSharedUserDefaults:ThemeKey];
	[[NSNotificationCenter defaultCenter] postNotificationName:ThemeDidChangeColorNotification object:self];
}


- (void)setFillColor:(BOOL)flag {
	_fillColor = flag;
	[Util setObject:[NSNumber numberWithBool:flag] forKeyInSharedUserDefaults:ThemeKeyFillColor];
	[[NSNotificationCenter defaultCenter] postNotificationName:ListViewPreferencesDidChangeNotification object:self];
}


- (void)setShowSeparatorLinesInList:(BOOL)flag {
	_showSeparatorLinesInList = flag;
	[Util setObject:[NSNumber numberWithBool:flag] forKeyInSharedUserDefaults:ThemeKeySeparatorLines];
	[[NSNotificationCenter defaultCenter] postNotificationName:ListViewPreferencesDidChangeNotification object:self];
}


#pragma mark - Private Methods

- (UIColor*)colorForThemeIndex:(ThemeColorIndex)index {
	UIColor *color = nil;
	switch(index) {
		case ThemeColorBlue: {
			color = [UIColor colorWithRed:0.35 green:0.78 blue:1.0 alpha: 1.0f];
			break;
		} case ThemeColorPink: {
			color = [UIColor colorWithRed:1.0 green:0.51 blue:0.51 alpha: 1.0f];
			break;
		} case ThemeColorGreen: {
			color = [UIColor colorWithRed:0.63 green:0.93 blue:0.44 alpha: 1.0f];
			break;
		} case ThemeColorYellow: {
			color = [UIColor colorWithRed:0.99 green:0.92 blue:0.46 alpha: 1.0f];
			break;
		} default: case ThemeColorGold: {
			color = [UIColor colorWithRed:0.95 green:0.90 blue:0.85 alpha: 1.0f];
			break;
		} case ThemeColorGray: {
			color = [UIColor colorWithRed:0.75 green:0.75 blue:0.75 alpha: 1.0f];
			break;
		}
	}
	return color;
}

@end
