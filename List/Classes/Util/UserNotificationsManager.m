//
//  UserNotificationsManager.m
//  QuickChecklist
//
//  Created by olive on 19/06/18.
//

#import "UserNotificationsManager.h"
#import "ListManager.h"

NSString *ReminderCategoryIdentifier = @"notification.category.reminder";
NSString *Snooze30MinActionIdentifier = @"notification.action.snooze30min";
NSString *Snooze60MinActionIdentifier = @"notification.action.snooze60min";
NSString *MarkCompletedActionIdentifier = @"notification.action.markcompleted";

@interface UserNotificationsManager()

@end
//-----------------------------------------------------------------

@implementation UserNotificationsManager

#pragma mark - Shared Manager
+(UserNotificationsManager*)sharedManager {
	static UserNotificationsManager *manager = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		manager = [[UserNotificationsManager alloc] init];
	});
	return manager;
}


#pragma mark - Initial Setup
- (void)performInitialSetup {
	//https://stackoverflow.com/questions/41740193/action-button-not-appearing-in-notification-ios-10
	/*
	 The buttons do not appear on their own. On supported devices you have to 3D touch the notifications to show the content or buttons. On non-supported devices you can try swiping down or left/right for the buttons to show.
	 */
	//add actions & categories
	UNNotificationAction *snooze30min = [UNNotificationAction actionWithIdentifier:Snooze30MinActionIdentifier title:@"Snooze for 30 minutes" options:UNNotificationActionOptionNone];
	UNNotificationAction *snooze60min = [UNNotificationAction actionWithIdentifier:Snooze60MinActionIdentifier title:@"Snooze for an hour" options:UNNotificationActionOptionNone];
	UNNotificationAction *markCompleted = [UNNotificationAction actionWithIdentifier:MarkCompletedActionIdentifier title:@"Mark as Completed" options:UNNotificationActionOptionNone];

	UNNotificationCategory *reminderCategory = [UNNotificationCategory categoryWithIdentifier:ReminderCategoryIdentifier actions:@[snooze30min, snooze60min, markCompleted] intentIdentifiers:@[] options:UNNotificationCategoryOptionNone];

	//set delegate
	[[UNUserNotificationCenter currentNotificationCenter] setNotificationCategories:[NSSet setWithObject:reminderCategory]];
}

/*
- (void)decrementBadgeNumber {
	//reset badge number
	if([NSThread isMainThread]) {
		UIApplication.sharedApplication.applicationIconBadgeNumber--;
	} else {
		dispatch_sync(dispatch_get_main_queue(), ^{
			UIApplication.sharedApplication.applicationIconBadgeNumber--;
		});
	}
}
*/


#pragma mark - Public Methods
/*
- (void)resetBadgeNumber {
	//reset badge number
	if([NSThread isMainThread]) {
		UIApplication.sharedApplication.applicationIconBadgeNumber = 0;
	} else {
		dispatch_sync(dispatch_get_main_queue(), ^{
			UIApplication.sharedApplication.applicationIconBadgeNumber = 0;
		});
	}
}
*/


- (void)addNotificationRequestWithIdentifier:(NSString*)identifier body:(NSString*)body date:(NSDate*)date {
	//notification content
	UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
	content.title = @"";
	content.body = body;
	content.sound = [UNNotificationSound defaultSound];
	content.categoryIdentifier = ReminderCategoryIdentifier;

	//notification trigger
	NSCalendarUnit calendarUnits = NSCalendarUnitYear|NSCalendarUnitMonth|NSCalendarUnitDay|NSCalendarUnitHour|NSCalendarUnitMinute;
	NSDateComponents *components = [[NSCalendar currentCalendar] components:calendarUnits fromDate:date];
	UNCalendarNotificationTrigger *trigger = [UNCalendarNotificationTrigger triggerWithDateMatchingComponents:components repeats:NO];

	//notification request
	UNNotificationRequest *notificationRequest = [UNNotificationRequest requestWithIdentifier:identifier content:content trigger:trigger];
	[[UNUserNotificationCenter currentNotificationCenter] addNotificationRequest:notificationRequest withCompletionHandler:^(NSError * _Nullable error) {
		
	}];
}


- (void)removeNotificationRequestWithIdentifier:(NSString*)identifier {
	[[UNUserNotificationCenter currentNotificationCenter]removePendingNotificationRequestsWithIdentifiers:@[identifier]];
}


- (void)snoozeNotificationRequest:(UNNotificationRequest*)request byMinutes:(NSUInteger)minutes {
	//notification trigger
	UNCalendarNotificationTrigger *trigger = (UNCalendarNotificationTrigger *)request.trigger;
	NSDateComponents *components = trigger.dateComponents;
	components.minute += minutes;

	//notification request
	UNNotificationRequest *notificationRequest = [UNNotificationRequest requestWithIdentifier:request.identifier content:request.content trigger:trigger];
	[[UNUserNotificationCenter currentNotificationCenter] addNotificationRequest:notificationRequest withCompletionHandler:^(NSError * _Nullable error) {
	}];
}


#pragma mark - UNUserNotificationCenterDelegate
- (void)userNotificationCenter:(UNUserNotificationCenter *)center didReceiveNotificationResponse:(UNNotificationResponse *)response withCompletionHandler:(void (^)(void))completionHandler {
	if([response.actionIdentifier isEqualToString:Snooze30MinActionIdentifier]) {
		[self snoozeNotificationRequest:response.notification.request byMinutes:30];
	} else if([response.actionIdentifier isEqualToString:Snooze60MinActionIdentifier]) {
		[self snoozeNotificationRequest:response.notification.request byMinutes:60];
	} else if([response.actionIdentifier isEqualToString:MarkCompletedActionIdentifier]) {
		[[ListManager sharedManager] markItemAsCompleted:response.notification.request.identifier];
	} else if([response.actionIdentifier isEqualToString:UNNotificationDefaultActionIdentifier]) {
		
	}
	completionHandler();
}


- (void)userNotificationCenter:(UNUserNotificationCenter *)center willPresentNotification:(UNNotification *)notification withCompletionHandler:(void (^)(UNNotificationPresentationOptions))completionHandler {
	completionHandler(UNNotificationPresentationOptionAlert|UNNotificationPresentationOptionSound);
}


@end
