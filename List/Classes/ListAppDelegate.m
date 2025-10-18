//
//  ListAppDelegate.m
//  QuickChecklists
//
//  Created by olive on 30/09/11.
//  Copyright 2011 __MyCompanyName__. All rights reserved.
//

#import "ListAppDelegate.h"
#import "ListViewController.h"
#import "SettingsViewController.h"
#import "Util.h"
#import <UserNotifications/UserNotifications.h>
#import "CoreDataManager.h"
#import "UserNotificationsManager.h"
#import <Intents/Intents.h>
#import "ListManager.h"
#import "CloudManager.h"
#import "ShowAlertControllerOperation.h"
#import "SiriAuthorizationOperation.h"
#import "UserNotificationsSetupOperation.h"
#import "DataStoreController.h"
#import "CloudConstants.h"
#import "SyncController.h"
#import "Constants.h"
#import "VerifyAccountStatusOperation.h"
#import "Reachability.h"
#import "ShareController.h"
#import "RecordZoneSubscriptionsManager.h"

@interface ListAppDelegate()  <UIApplicationDelegate, UNUserNotificationCenterDelegate>

@property (nonatomic, strong) NSOperationQueue *operationQueue;
@property (nonatomic, strong) SyncController *syncController;
@property BOOL networkConnectionAvailable;
@property (nonatomic, strong) Reachability *reachability;

@end
//---------------------------------------------------------------------

@implementation ListAppDelegate

@synthesize window;

#pragma mark - UIAppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
	NSLog(@"didFinishLaunchingWithOptions ...");

	//UI updates
	dispatch_async(dispatch_get_main_queue(), ^{
		//navigation bar title attributes
		UINavigationController *navigationController = (UINavigationController *)self.window.rootViewController;
		NSDictionary *textAttributes = @{NSFontAttributeName:[UIFont systemFontOfSize:22 weight:UIFontWeightLight]};
		[navigationController.navigationBar setTitleTextAttributes:textAttributes];

		//settings item
		ListViewController *itemsListViewController = [self listViewController];
		UIBarButtonItem *settingsItem = [[UIBarButtonItem alloc] initWithImage:[UIImage imageNamed:@"settings"] style:UIBarButtonItemStyleDone target:self action:@selector(handleSettingsButtonTap:)];
		itemsListViewController.navigationItem.leftBarButtonItem = settingsItem;
	});

	//operation queue to perform initial processes
	self.operationQueue = [[NSOperationQueue alloc] init];
	__weak ListAppDelegate *weakSelf = self;

	//setup coredata manager
	CoreDataManager *coreDataManager = [CoreDataManager sharedManager];
	NSInvocationOperation *operation = [[NSInvocationOperation alloc] initWithTarget:coreDataManager
																			selector:@selector(performInitialSetup) object:nil];
	[operation setCompletionBlock:^{
		if(coreDataManager.initialSetupError) {
			ShowAlertControllerOperation *alertOperation = [[ShowAlertControllerOperation alloc] initWithTitle:@"" message:coreDataManager.initialSetupError.localizedDescription context:[weakSelf currentViewController]];
			[alertOperation addActionWithTitle:@"Dismiss" style:UIAlertActionStyleCancel handler:nil];
			[weakSelf.operationQueue addOperation:alertOperation];
		} else {
			[weakSelf.operationQueue addOperationWithBlock:^{
				DataStoreController *dataStoreController = [DataStoreController dataStoreControllerWithManagedObjectContext:
															[CoreDataManager sharedManager].viewContext];
				[[weakSelf listViewController] setDataStoreController:dataStoreController];
			}];

			UserNotificationsSetupOperation *setupNotificationsManager = [[UserNotificationsSetupOperation alloc] init];
			[weakSelf.operationQueue addOperation:setupNotificationsManager];

			if([INPreferences siriAuthorizationStatus] == INSiriAuthorizationStatusNotDetermined) {
				SiriAuthorizationOperation *requestSiriAuth = [[SiriAuthorizationOperation alloc] init];
				[requestSiriAuth addDependency:setupNotificationsManager];
				[requestSiriAuth setCompletionBlock:^{
					NSInvocationOperation *checkConnectivity = [[NSInvocationOperation alloc] initWithTarget:self selector:@selector(checkConnectivity) object:nil];
					[checkConnectivity setCompletionBlock:^{
						if(weakSelf.networkConnectionAvailable) {
							[weakSelf setupCloudManager];
						} else {
							[weakSelf showNetworkErrorAlert];
						}
					}];
					[self.operationQueue addOperation:checkConnectivity];
				}];
				[weakSelf.operationQueue addOperation:requestSiriAuth];
			} else {
				NSInvocationOperation *checkConnectivity = [[NSInvocationOperation alloc] initWithTarget:self selector:@selector(checkConnectivity) object:nil];
				[checkConnectivity setCompletionBlock:^{
					if(weakSelf.networkConnectionAvailable) {
						[weakSelf setupCloudManager];
					} else {
						[weakSelf showNetworkErrorAlert];
					}
				}];
				[self.operationQueue addOperation:checkConnectivity];
			}
		}
	}];
	[self.operationQueue addOperation:operation];

	return YES;
}


- (void)applicationDidBecomeActive:(UIApplication *)application {
	NSLog(@"[<%@> <%@>]", NSStringFromClass([self class]), NSStringFromSelector(_cmd));
	[self.reachability startNotifier];
}


- (void)applicationWillResignActive:(UIApplication *)application {
	NSLog(@"[<%@> <%@>]", NSStringFromClass([self class]), NSStringFromSelector(_cmd));
}


- (void)applicationDidEnterBackground:(UIApplication *)application {
	NSLog(@"[<%@> <%@>]", NSStringFromClass([self class]), NSStringFromSelector(_cmd));
	[self.reachability stopNotifier];
}


- (void)applicationWillEnterForeground:(UIApplication *)application {
	NSLog(@"[<%@> <%@>]", NSStringFromClass([self class]), NSStringFromSelector(_cmd));
}


- (void)applicationWillTerminate:(UIApplication *)application {
}


- (void)application:(UIApplication *)application userDidAcceptCloudKitShareWithMetadata:(CKShareMetadata *)metadata {
	NSLog(@"metadata = %@", metadata);
	[[ShareController sharedController] acceptShareWithMetaData:metadata];
}


#pragma mark - Remote Notifications
- (void)application:(UIApplication *)application didReceiveRemoteNotification:(nonnull NSDictionary *)userInfo fetchCompletionHandler:(nonnull void (^)(UIBackgroundFetchResult))completionHandler {
	NSLog(@"didReceiveRemoteNotification: \n%@", userInfo);
	if([UIApplication sharedApplication].applicationState == UIApplicationStateActive) {
		//check for pre-conditions: n/w connectivity, iCloud acc status
		if(self.syncController) {
			[self.syncController performSync];
		}
		completionHandler(UIBackgroundFetchResultNewData);
	} else if([UIApplication sharedApplication].applicationState == UIApplicationStateInactive) {
		//to do
		completionHandler(UIBackgroundFetchResultNoData);
	} else if([UIApplication sharedApplication].applicationState == UIApplicationStateBackground) {
		//to do
		completionHandler(UIBackgroundFetchResultNoData);
	}
}


- (void)application:(UIApplication *)application didRegisterForRemoteNotificationsWithDeviceToken:(NSData *)deviceToken {
	NSLog(@"deviceToken = %@", deviceToken);
}


- (void)application:(UIApplication *)application didFailToRegisterForRemoteNotificationsWithError:(NSError *)error {
	NSLog(@"didFailToRegisterForRemoteNotificationsWithError = %@", error);
}


#pragma mark - Other Methods
- (void)handleSettingsButtonTap:(id)sender {
	UIStoryboard *storyboard = [UIStoryboard storyboardWithName:@"Settings" bundle:[NSBundle mainBundle]];
	UINavigationController *viewController = [storyboard instantiateInitialViewController];
	UINavigationController *navigationController = (UINavigationController *)self.window.rootViewController;
	[navigationController presentViewController:viewController animated:YES completion:nil];
}


- (ListViewController*)listViewController {
	__block UINavigationController *navigationController = nil;
	if([NSThread isMainThread]) {
		navigationController = (UINavigationController *)self.window.rootViewController;
	} else {
		dispatch_sync(dispatch_get_main_queue(), ^{
			navigationController = (UINavigationController *)self.window.rootViewController;
		});
	}
	return (ListViewController*)navigationController.viewControllers.firstObject;
}


- (UIViewController*)currentViewController {
	__block UINavigationController *navigationController = nil;
	if([NSThread isMainThread]) {
		navigationController = (UINavigationController *)self.window.rootViewController;
	} else {
		dispatch_sync(dispatch_get_main_queue(), ^{
			navigationController = (UINavigationController *)self.window.rootViewController;
		});
	}
	return navigationController.topViewController;
}


#pragma mark - Private Methods
- (void)showNetworkErrorAlert {
	NSString *message = @"Network connection unavailable. Please check the internet connectivity. You can continue to use the app in offline mode.";
	ShowAlertControllerOperation *alertOperation = [[ShowAlertControllerOperation alloc]
													initWithTitle:@"" message:message context:[self listViewController]];
	[alertOperation addActionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil];
	[self.operationQueue addOperation:alertOperation];
}


- (void)checkConnectivity {
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleReachabilityChangedNotification:)
												 name:kReachabilityChangedNotification object:nil];

	self.reachability = [Reachability reachabilityForInternetConnection];
	self.networkConnectionAvailable = ([self.reachability currentReachabilityStatus] != NotReachable);
	[self.reachability startNotifier];
}


- (void)setupCloudManager {
	__weak ListAppDelegate *weakSelf = self;
	CloudManager *cloudManager = [CloudManager sharedManager];
	[cloudManager performInitialSetup:^(BOOL success, NSError *error) {
		if(success) {
			[[RecordZoneSubscriptionsManager sharedManager] setupSubscriptionsForRecordZones:@[cloudManager.listZoneID] inDatabase:[CKContainer defaultContainer].privateCloudDatabase];
			[[RecordZoneSubscriptionsManager sharedManager] setupSubscriptionsForRecordZones:cloudManager.sharedZoneIDs inDatabase:[CKContainer defaultContainer].sharedCloudDatabase];
			dispatch_async(dispatch_get_main_queue(), ^{
				[[UIApplication sharedApplication] registerForRemoteNotifications];
			});
			[weakSelf setupSyncController];
		} else {
			ShowAlertControllerOperation *alertOperation = [[ShowAlertControllerOperation alloc] initWithTitle:@"" message:error.localizedDescription context:[weakSelf listViewController]];
			[alertOperation addActionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil];
			[weakSelf.operationQueue addOperation:alertOperation];
		}
		
		[[NSNotificationCenter defaultCenter] addObserver:weakSelf selector:@selector(handleAccountStatusChangedNotification:)
													 name:CKAccountChangedNotification object:nil];
	}];
}


- (void)setupSyncController {
	self.syncController = [[SyncController alloc] initWithCloudManager:[CloudManager sharedManager]
													   coreDataManager:[CoreDataManager sharedManager]];
	if(self.networkConnectionAvailable) {
		[self.syncController performSync];
	}
	[[self listViewController] setSyncController:self.syncController];
}


- (void)removeSyncController {
	[self.syncController cancelFutureSync];
	self.syncController = nil;
	[[self listViewController] setSyncController:nil];
}


#pragma mark - CKAccountChangedNotification
- (void)handleAccountStatusChangedNotification:(NSNotification*)notification {
	VerifyAccountStatusOperation *operation = [[VerifyAccountStatusOperation alloc] init];
	__block VerifyAccountStatusOperation *tempOperation = operation;
	__weak ListAppDelegate *weakSelf = self;
	[operation setCompletionBlock:^{
		if (tempOperation.accountStatus == CKAccountStatusNoAccount) {
			if(weakSelf.syncController) {
				[weakSelf removeSyncController];
			}
		} else if (tempOperation.accountStatus == CKAccountStatusRestricted) {
			if(weakSelf.syncController) {
				[weakSelf removeSyncController];
			}
		} else if (tempOperation.accountStatus == CKAccountStatusCouldNotDetermine) {
			if(weakSelf.syncController) {
				[weakSelf removeSyncController];
			}
		} else if(tempOperation.accountStatus == CKAccountStatusAvailable) {
			if(([CloudManager sharedManager].setupState == InitialSetupFailed)||
			   [CloudManager sharedManager].setupState == InitialSetupPending) {
				if(weakSelf.networkConnectionAvailable) {
					[weakSelf setupCloudManager];
				}
			} else {
				if(weakSelf.syncController) {
					if(weakSelf.networkConnectionAvailable) {
						[weakSelf.syncController performSync];
					}
				} else {
					[weakSelf setupSyncController];
				}
			}
		}
	}];
	[operation start];
}


#pragma mark - Reachability
- (void)handleReachabilityChangedNotification:(NSNotification *)notification {
	NSLog(@"handleReachabilityChangedNotification ...");
	self.networkConnectionAvailable = ([self.reachability currentReachabilityStatus] != NotReachable);
	if(self.networkConnectionAvailable) {
		if(([CloudManager sharedManager].setupState == InitialSetupFailed)||
		   [CloudManager sharedManager].setupState == InitialSetupPending) {
			[self setupCloudManager];
		} else {
			if(self.syncController) {
				[self.syncController performSync];
			} else {
				[self setupSyncController];
			}
		}
	} else {
		if(self.syncController) {
			[self removeSyncController];
		}
	}
}


@end
