//
//  ColorsViewCell.m
//  Quick List
//
//  Created by olive on 26/06/18.
//

#import "ColorSettingCell.h"
#import "ThemeManager.h"

@interface ColorSettingCell()

@property (nonatomic, weak) IBOutlet UIStackView *stackView;

@end
//---------------------------------------------------------------------

@implementation ColorSettingCell

- (void)awakeFromNib {
    [super awakeFromNib];
    // Initialization code
	//remove the placeholder button that was added to the stack view in storyboard for setting up constraints
	UIView * dummyView = self.stackView.arrangedSubviews.firstObject;
	[self.stackView removeArrangedSubview:dummyView];
	[dummyView removeFromSuperview];

	const CGFloat width = 36.0f;
	const CGFloat height = 36.0f;
	NSArray *themeColors = [[ThemeManager sharedManager] themeColors];
	for(ThemeColorIndex colorIndex=FirstThemeColor; colorIndex<ThemeColorsCount; colorIndex++) {
		UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
		button.tag = colorIndex;

		//appearance
		[button.layer setBorderColor:[UIColor darkGrayColor].CGColor];
		if(colorIndex == [ThemeManager sharedManager].themeIndex) {
			[self highlightButton:button highlight:YES];
		}
		[button setBackgroundColor:themeColors[colorIndex]];

		//action
		[button addTarget:self action:@selector(handleColorSelection:) forControlEvents:UIControlEventTouchUpInside];

		//width & height constraints
		button.translatesAutoresizingMaskIntoConstraints = NO;
		[button addConstraint:[NSLayoutConstraint constraintWithItem:button attribute:NSLayoutAttributeWidth relatedBy:NSLayoutRelationEqual toItem:nil attribute:NSLayoutAttributeNotAnAttribute multiplier:1 constant:width]];
		[button addConstraint:[NSLayoutConstraint constraintWithItem:button attribute:NSLayoutAttributeHeight relatedBy:NSLayoutRelationEqual toItem:nil attribute:NSLayoutAttributeNotAnAttribute multiplier:1 constant:height]];

		[self.stackView addArrangedSubview:button];
	}
}


- (IBAction)handleColorSelection:(id)sender {
	if([self.stackView.arrangedSubviews containsObject:sender]) {
		ThemeManager *manager = [ThemeManager sharedManager];
		UIButton *button = self.stackView.arrangedSubviews[manager.themeIndex];
		[self highlightButton:button highlight:NO];

		[manager setThemeIndex:[(UIButton*)sender tag]];
		button = self.stackView.arrangedSubviews[manager.themeIndex];
		[self highlightButton:button highlight:YES];
	}
}


- (void)highlightButton:(UIButton*)button highlight:(BOOL)flag {
	[button.layer setBorderWidth:flag?1.5f:0.0f];
}

@end
