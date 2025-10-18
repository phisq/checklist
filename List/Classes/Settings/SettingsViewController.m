//
//  AQSettingsViewController.m
//  Aquarium Logs
//
//  Created by olive on 25/02/16.
//  Copyright © 2016 Parabolic Apps. All rights reserved.
//

#import "SettingsViewController.h"
#import "DataModelImports.h"
#import "ThemeManager.h"
#import "Util.h"
#import "ColorSettingCell.h"
#import "LineSettingCell.h"
#import "FillColorSettingCell.h"
#import <MessageUI/MFMailComposeViewController.h>

NSString *AQFeedbackEmailURL = @"mailto:kabeer@parabolicapps.com";
NSString *AQFeedbackEmail = @"kabeer@parabolicapps.com";
NSString *AQFeedbackEmailSubject = @"Quick Checklist App Comments";
NSString *AQEmailNotConfiguredMessage = @"There are no email accounts configured to send a feedback email. Please setup an email account and try again.";
NSString *AQFeedbackSuccessMessage = @"Thanks for your feedback!";
NSString *AQFeedbackFailedMessageUnknownError = @"An unknown error occurred. Please try again.";
NSString *AppStoreLink = @"https://itunes.apple.com/in/developer/kabeer-a/id603575430";

static NSString *keyAction = @"keyAction";
static NSString *keyActionNone = @"keyActionNone";
static NSString *keyActionOpen = @"keyActionOpen";
static NSString *keyActionOpenExternal = @"keyActionOpenExternal";

static NSString *keyTitle = @"Title";
static NSString *keyIconName = @"IconName";

static NSString *kSettingsViewCellID = @"SettingsCellID";
static NSString *kInformation = @"HELP & INFO";
static NSString *kSettings = @"THEME";

NSString *ReuseIdColorsViewCell = @"ReuseIdColorsViewCell";
NSString *ReuseIdLineSettingCell = @"ReuseIdLineSettingCell";
NSString *ReuseIdFillColorSettingCell = @"ReuseIdFillColorSettingCell";

typedef enum:NSUInteger {
	SettingsSection = 0,
	InformationSection,
	SectionsCount
} MenuSections;


typedef enum:NSUInteger {
	SettingsMenuItemThemeColor = 0,
	SettingsMenuItemThemeLineStyle,
	SettingsMenuItemThemeFillColor,
	SettingsMenuItemsCount
} SettingsMenuItems;


typedef enum:NSUInteger {
	InfoMenuItemEmail = 0,
	InfoMenuItemShare,
	InfoMenuItemWebsite,
	InfoMenuItemAppStore,
	InfoMenuItemCredits,
	InfoMenuItemVisitFreepik,
	InfoMenuItemsCount,
} InfoMenuItems;
//------------------------------------------------------------------

@interface SettingsViewController () <MFMailComposeViewControllerDelegate>

@property BOOL refreshTheme;
@property (nonatomic, readonly, strong) NSArray* settingsMenuItemIcons;
@property (nonatomic, readonly, strong) NSArray* infoMenuItems;

@end
//------------------------------------------------------------------

@implementation SettingsViewController

#pragma mark UIViewController life cycle

- (void)viewDidLoad {
	[super viewDidLoad];
	_infoMenuItems = @[
					   @{keyTitle:@"e-mail Your Comments", keyIconName:@"email.png", keyAction:keyActionNone},
					   @{keyTitle:@"Share This App's Link", keyIconName:@"share.png", keyAction:keyActionNone},
					   @{keyTitle:@"Visit App's Website", keyIconName:@"website.png", keyAction:keyActionNone},
					   @{keyTitle:@"My Other Apps on AppStore", keyIconName:@"appstore.png", keyAction:keyActionNone},
					   @{keyTitle:@"Icons made by Freepik from www.flaticon.com", keyIconName:@"credits.png", keyAction:keyActionOpenExternal},
					   @{keyTitle:@"Visit Freepik Website", keyIconName:@"credits.png", keyAction:keyActionOpenExternal}];


	[self.tableView registerClass:[UITableViewCell class] forCellReuseIdentifier:kSettingsViewCellID];

	self.refreshTheme = YES;
	//register for color change notification
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(themeChanged:) name:ThemeDidChangeColorNotification object:nil];
}


- (void) viewWillAppear:(BOOL)animated {
	[self.navigationController setToolbarHidden:YES];
	if(self.refreshTheme) {
		[self applyTheme];
		self.refreshTheme = NO;
	}
}


#pragma mark - Table view delegate
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
	if(indexPath.section == SettingsSection) {
		if(indexPath.row == SettingsMenuItemThemeLineStyle) {
			[(LineSettingCell *)cell observeThemeChangeNotification:YES];
		} else if(indexPath.row == SettingsMenuItemThemeFillColor) {
			[(FillColorSettingCell *)cell observeThemeChangeNotification:YES];
		}
	}
}


- (void)tableView:(UITableView *)tableView didEndDisplayingCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
	if(indexPath.section == SettingsSection) {
		if(indexPath.row == SettingsMenuItemThemeLineStyle) {
			[(LineSettingCell *)cell observeThemeChangeNotification:NO];
		} else if(indexPath.row == SettingsMenuItemThemeFillColor) {
			[(FillColorSettingCell *)cell observeThemeChangeNotification:NO];
		}
	}
}


- (void) tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	if(indexPath.section == SettingsSection) {
		[tableView deselectRowAtIndexPath:indexPath animated:NO];
	} else if(indexPath.section == InformationSection) {
		[tableView deselectRowAtIndexPath:indexPath animated:YES];
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			[self handleInfoMenuItemSelected:indexPath.row];
		});
	}
}


#pragma mark - Table view data source
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return SectionsCount;
}


- (NSInteger) tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return (section == SettingsSection)?SettingsMenuItemsCount:InfoMenuItemsCount;
}


- (UITableViewCell*) tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if(indexPath.section == SettingsSection) {
		if(indexPath.row == SettingsMenuItemThemeColor) {
			ColorSettingCell *cell = [tableView dequeueReusableCellWithIdentifier:ReuseIdColorsViewCell];
			return cell;
		} else if(indexPath.row == SettingsMenuItemThemeLineStyle) {
			LineSettingCell *cell = [tableView dequeueReusableCellWithIdentifier:ReuseIdLineSettingCell];
			return cell;
		} else if(indexPath.row == SettingsMenuItemThemeFillColor) {
			FillColorSettingCell *cell = [tableView dequeueReusableCellWithIdentifier:ReuseIdFillColorSettingCell];
			return cell;
		} else {
			UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:kSettingsViewCellID forIndexPath:indexPath];
			return cell;
		}
	} else {
		UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:kSettingsViewCellID forIndexPath:indexPath];
		[cell.textLabel setFont:[UIFont systemFontOfSize:18 weight:UIFontWeightLight]];
		//configure cell
		UIView *selectedBackgroundView = [[UIView alloc] init];
		[selectedBackgroundView setBackgroundColor:[[UIColor lightGrayColor] colorWithAlphaComponent:0.2f]];
		[cell setSelectedBackgroundView:selectedBackgroundView];

		NSDictionary *menuItemInfo = self.infoMenuItems[indexPath.row];

		//title
		NSString *title = menuItemInfo[keyTitle];
		[cell.textLabel setNumberOfLines:0];
		[cell.textLabel setText:title];

		//icon
		NSString *iconName = menuItemInfo[keyIconName];
		UIImage *icon = [UIImage imageNamed:iconName];
		[cell.imageView setImage:icon];

		//accessory
		/*
		 https://stackoverflow.com/questions/10860579/multiple-uitableviewcell-cells-accessoryview-referencing-same-view-fails
		 We can't use the same image view as accessory view for multiple cells. Each cell should have its own accessory view
		 */
		if([menuItemInfo[keyAction] isEqualToString:keyActionNone]) {
			[cell setAccessoryType:UITableViewCellAccessoryNone];
		}  else if([menuItemInfo[keyAction] isEqualToString:keyActionOpen]) {
			[cell setAccessoryType:UITableViewCellAccessoryDetailDisclosureButton];
		} else if([menuItemInfo[keyAction] isEqualToString:keyActionOpenExternal]) {
			UIImageView *accessoryView = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"external.png"]];
			[cell setAccessoryView:accessoryView];
		} else {
			[cell setAccessoryType:UITableViewCellAccessoryNone];
		}
		
		return cell;
	}
}


- (NSString*)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return (section == InformationSection)?kInformation:kSettings;
}


#pragma mark - Private Methods
- (void)handleInfoMenuItemSelected:(InfoMenuItems)menuItem {
	switch (menuItem) {
		case InfoMenuItemShare: {
			[self shareApp];
			break;
		} case InfoMenuItemEmail: {
			[self sendFeedback];
			break;
		} case InfoMenuItemWebsite: {
			[self openLink:@"https://parabolicapps.com/home/aquarium-logs/"];
			break;
		} case InfoMenuItemCredits: {
			//https://www.flaticon.com/
			[self openLink:@"https://www.flaticon.com/"];
			break;
		} case InfoMenuItemVisitFreepik: {
			//https://www.flaticon.com/
			[self openLink:@"https://www.flaticon.com/authors/freepik"];
			break;
		} case InfoMenuItemAppStore: {
			//http://itunes.com/apps/developername
			[self openLink:AppStoreLink];
			break;
		} case InfoMenuItemsCount: {
			//no action needed
			break;
		}
	}
}


- (void)openLink:(NSString*)link {
	dispatch_async(dispatch_get_main_queue(), ^{
		NSURL *url = [NSURL URLWithString:link];
		UIApplication *sharedApplication = [UIApplication sharedApplication];
		if([sharedApplication canOpenURL:url]) {
			if([sharedApplication respondsToSelector:@selector(openURL:options:completionHandler:)]) {
				[sharedApplication openURL:url options:@{} completionHandler:^(BOOL success) {
					if(!success) {
						[self displayErrorAlertWithMessage:@"Unable to open the link."];
					}
				}];
			} else if([sharedApplication respondsToSelector:@selector(openURL:)]) {
				[sharedApplication openURL:url];
			}
		} else {
			[self displayErrorAlertWithMessage:@"Unable to open the link."];
		}
	});
}


- (void)displayErrorAlertWithMessage:(NSString*)message {
	UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Error" message:message preferredStyle:UIAlertControllerStyleAlert];
	UIAlertAction *dismiss = [UIAlertAction actionWithTitle:@"Dismiss" style:UIAlertActionStyleCancel handler:nil];
	[alert addAction:dismiss];
	dispatch_async(dispatch_get_main_queue(), ^{
		[self presentViewController:alert animated:YES completion:nil];
	});
}

#pragma mark - Share
- (void)shareApp {
	NSArray *activityItems = @[AppStoreLink];
	UIActivityViewController *activityViewControntroller = [[UIActivityViewController alloc]
															initWithActivityItems:activityItems applicationActivities:nil];
	activityViewControntroller.excludedActivityTypes = @[UIActivityTypePrint, UIActivityTypeAirDrop, UIActivityTypeOpenInIBooks, UIActivityTypePostToFlickr, UIActivityTypeAssignToContact, UIActivityTypeSaveToCameraRoll];
	if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) {
		activityViewControntroller.popoverPresentationController.sourceView = self.view;
		activityViewControntroller.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width/2, self.view.bounds.size.height/4, 0, 0);
	}
	[self presentViewController:activityViewControntroller animated:true completion:nil];
}


#pragma mark - eMail
- (void)sendFeedback {
	if ([MFMailComposeViewController canSendMail]) {
		MFMailComposeViewController *mailViewController = [[MFMailComposeViewController alloc] init];
		[mailViewController setMailComposeDelegate: self];
		[mailViewController setToRecipients:@[AQFeedbackEmail]];
		[mailViewController setSubject:AQFeedbackEmailSubject];
		[self presentViewController:mailViewController animated:YES completion:nil];
	} else {
		dispatch_async(dispatch_get_main_queue(), ^{
			NSURL *url = [NSURL URLWithString:AQFeedbackEmailURL];
			BOOL success = [[UIApplication sharedApplication] openURL:url];
			if(!success) {
				UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"" message:AQEmailNotConfiguredMessage preferredStyle:UIAlertControllerStyleAlert];
				UIAlertAction *dismiss = [UIAlertAction actionWithTitle:@"Dismiss" style:UIAlertActionStyleCancel handler:nil];
				[alertController addAction:dismiss];
				[self presentViewController:alertController animated:YES completion:nil];
			}
		});
	}
}


#pragma mark - MFMailComposeViewControllerDelegate
- (void) mailComposeController: (MFMailComposeViewController*) controller didFinishWithResult: (MFMailComposeResult) result error: (NSError*)error {
	[self dismissViewControllerAnimated:YES completion:nil];

	switch (result)	{
		case MFMailComposeResultSaved:
		case MFMailComposeResultCancelled: {
			break;
		} case MFMailComposeResultSent: {
			UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"" message:AQFeedbackSuccessMessage preferredStyle:UIAlertControllerStyleAlert];
			UIAlertAction *dismiss = [UIAlertAction actionWithTitle:@"Dismiss" style:UIAlertActionStyleCancel handler:nil];
			[alertController addAction:dismiss];
			[self presentViewController:alertController animated:YES completion:nil];
			break;
		} case MFMailComposeResultFailed: {
			NSString *errMessage = error?error.localizedDescription:AQFeedbackFailedMessageUnknownError;
			UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"Unable to send feedback!" message:errMessage preferredStyle:UIAlertControllerStyleAlert];
			UIAlertAction *dismiss = [UIAlertAction actionWithTitle:@"Dismiss" style:UIAlertActionStyleCancel handler:nil];
			[alertController addAction:dismiss];
			[self presentViewController:alertController animated:YES completion:nil];
			break;
		}
	}
}


#pragma mark - Theme Change Notification
- (void) themeChanged:(NSNotification*)notification {
	self.refreshTheme = YES;
	if(self.viewIfLoaded.window) {
		[self applyTheme];
		self.refreshTheme = NO;
	}
}


- (void)applyTheme {
	//navigation bar
	[self.navigationController.navigationBar setTintColor:[UIColor blackColor]];	//color of navigation item
	UIColor *themeColor = [ThemeManager sharedManager].themeColor;
	[self.navigationController.navigationBar setBarTintColor:themeColor];

}

@end
