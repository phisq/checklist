//
//  UserNotificationsManagerSetupOperation.m
//  Easy List
//
//  Created by olive on 03/07/18.
//

#import "UserNotificationsSetupOperation.h"
#import "UserNotificationsManager.h"

@interface UserNotificationsSetupOperation()

@property (nonatomic, strong) UserNotificationsManager *userNotificationsManager;
@property BOOL authorized;

@end
//-----------------------------------------------

@implementation UserNotificationsSetupOperation

- (instancetype)init {
	self = [super init];
	if (self) {
		self.authorized = NO;
	}
	return self;
}


- (void)main {
	__weak UserNotificationsSetupOperation *weakSelf = self;
	[[UNUserNotificationCenter currentNotificationCenter] getNotificationSettingsWithCompletionHandler:
	 ^(UNNotificationSettings * _Nonnull settings) {
		 if(settings.authorizationStatus == UNAuthorizationStatusDenied) {
			 weakSelf.authorized = NO;
			 [weakSelf finishOperation];
		 } else if(settings.authorizationStatus == UNAuthorizationStatusAuthorized) {
			 weakSelf.authorized = YES;
			 [weakSelf createUseNotificationManager];
			 [weakSelf finishOperation];
		 } else if(settings.authorizationStatus == UNAuthorizationStatusNotDetermined) {
			 [[UNUserNotificationCenter currentNotificationCenter] requestAuthorizationWithOptions:UNAuthorizationOptionAlert|UNAuthorizationOptionSound completionHandler:^(BOOL granted, NSError * _Nullable error) {
				 if(granted) {
					 weakSelf.authorized = YES;
					 [weakSelf createUseNotificationManager];
					 [weakSelf finishOperation];
				 } else {
					 weakSelf.authorized = NO;
					 [weakSelf finishOperation];
				 }
			 }];
		 }
	}];
}


- (void)createUseNotificationManager {
	self.userNotificationsManager = [UserNotificationsManager sharedManager];
	[self.userNotificationsManager performInitialSetup];
	[[UNUserNotificationCenter currentNotificationCenter] setDelegate:self.userNotificationsManager];
}


@end
