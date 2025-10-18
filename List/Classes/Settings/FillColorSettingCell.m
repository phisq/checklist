//
//  FillColorSettingCell.m
//  Easy List
//
//  Created by olive on 26/06/18.
//

#import "FillColorSettingCell.h"
#import "ThemeManager.h"

@interface FillColorSettingCell()

@property (nonatomic, weak) IBOutlet UISwitch *toggleSwitch;

@end
//---------------------------------------------------------------------

@implementation FillColorSettingCell

- (void)awakeFromNib {
	[super awakeFromNib];
	// Initialization code
	[self.toggleSwitch setOnTintColor:[ThemeManager sharedManager].themeColor];
	[self.toggleSwitch setOn:[ThemeManager sharedManager].fillColor];
}


- (void)observeThemeChangeNotification:(BOOL)flag {
	if(flag) {
		[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(themeChanged:) name:ThemeDidChangeColorNotification object:[ThemeManager sharedManager]];
	} else {
		[[NSNotificationCenter defaultCenter] removeObserver:ThemeDidChangeColorNotification];
	}
}


- (void)themeChanged:(NSNotification*)notification {
	[self.toggleSwitch setOnTintColor:[ThemeManager sharedManager].themeColor];
}


-(IBAction)handleSwitchAction:(id)sender {
	[ThemeManager sharedManager].fillColor = self.toggleSwitch.on;
}


@end
