//
//  RecordZoneSubscriptionsManager.m
//  Easy List
//
//  Created by olive on 30/08/18.
//

#import "RecordZoneSubscriptionsManager.h"
#import <CloudKit/CloudKit.h>
#import "CloudManager.h"

NSString * SetupRecordZoneChangeSubscriptionsDidComplete = @"SetupRecordZoneChangeSubscriptionsDidComplete";
NSString * SetupRecordZoneChangeSubscriptionsFailed = @"SetupRecordZoneChangeSubscriptionsFailed";

@interface RecordZoneSubscriptionsManager ()

@end
//-----------------------------------------------------------

@implementation RecordZoneSubscriptionsManager

+(RecordZoneSubscriptionsManager*)sharedManager {
	static RecordZoneSubscriptionsManager *manager = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		manager = [[RecordZoneSubscriptionsManager alloc] init];
	});

	return manager;
}


- (void)setupSubscriptionsForRecordZones:(NSArray<CKRecordZoneID*>*)recordZoneIDs inDatabase:(CKDatabase*)database {
	NSOperationQueue *queue = [[NSOperationQueue alloc] init];
	queue.qualityOfService = NSQualityOfServiceUserInitiated;

	CKModifySubscriptionsOperation *updateSubscriptions = [[CKModifySubscriptionsOperation alloc] init];

	//fetch all subscriptions
	__block NSDictionary *subscriptionsByID = nil;
	CKFetchSubscriptionsOperation *fetchSubscriptions = [CKFetchSubscriptionsOperation fetchAllSubscriptionsOperation];
	fetchSubscriptions.database = database;
	[fetchSubscriptions setFetchSubscriptionCompletionBlock:^(NSDictionary<NSString *,CKSubscription *> * _Nullable subscriptionsBySubscriptionID, NSError * _Nullable operationError) {
		if(operationError) {
			NSLog(@"Error in fetching subscriptions: %@", operationError);
		} else {
			subscriptionsByID = [NSDictionary dictionaryWithDictionary:subscriptionsBySubscriptionID];
		}
	}];
	[queue addOperation:fetchSubscriptions];

	//process subscriptions
	__block NSArray *subscriptionsToSave = nil;
	NSMutableArray<CKRecordZoneID*> *zoneIDsToSubscribe = [[NSMutableArray alloc] initWithArray:recordZoneIDs];
	NSMutableArray<NSString*> *subscriptionIDsToRemove = [NSMutableArray array];
	__block CKModifySubscriptionsOperation *temp_updateSubscriptions = updateSubscriptions;
	NSBlockOperation *processSubscriptions = [NSBlockOperation blockOperationWithBlock:^{
		[subscriptionsByID enumerateKeysAndObjectsUsingBlock:^(NSString * _Nonnull key, CKSubscription * _Nonnull obj, BOOL * _Nonnull stop) {
			CKRecordZoneSubscription *subscription = (CKRecordZoneSubscription *)obj;

			if([zoneIDsToSubscribe containsObject:subscription.zoneID]) {
				[zoneIDsToSubscribe removeObject:subscription.zoneID];
			} else if(![recordZoneIDs containsObject:subscription.zoneID]) {
				[subscriptionIDsToRemove addObject:subscription.subscriptionID];
			}
		}];

		if(zoneIDsToSubscribe.count > 0) {
			NSMutableArray *temp = [NSMutableArray array];
			for(CKRecordZoneID *zoneID in zoneIDsToSubscribe) {
				CKDatabaseSubscription *subscription = [[CKDatabaseSubscription alloc] initWithSubscriptionID:zoneID.zoneName];
				CKNotificationInfo *notificationInfo = [CKNotificationInfo new];
				notificationInfo.shouldSendContentAvailable = YES;
				subscription.notificationInfo = notificationInfo;
				[temp addObject:subscription];
			}
			subscriptionsToSave = [NSArray arrayWithArray:temp];
			[temp_updateSubscriptions setSubscriptionsToSave:subscriptionsToSave];
		}
		NSArray *subIDsToDelete = [NSArray arrayWithArray:subscriptionIDsToRemove];
		[temp_updateSubscriptions setSubscriptionIDsToDelete:subIDsToDelete];
		temp_updateSubscriptions = nil;
	}];
	[processSubscriptions addDependency:fetchSubscriptions];
	[queue addOperation:processSubscriptions];

	//update subscriptions
	updateSubscriptions.database = database;
	[updateSubscriptions setModifySubscriptionsCompletionBlock:^(NSArray<CKSubscription *> * _Nullable savedSubscriptions, NSArray<NSString *> * _Nullable deletedSubscriptionIDs, NSError * _Nullable operationError) {
		if(operationError) {
			NSLog(@"Error in updating subscriptions: %@", operationError);
			//post notification for error
			NSNotification *notification = [NSNotification notificationWithName:SetupRecordZoneChangeSubscriptionsFailed object:self userInfo:@{NSUnderlyingErrorKey:operationError}];
			[[NSNotificationCenter defaultCenter] postNotification:notification];
		} else {
			//post notification for success
			NSNotification *notification = [NSNotification notificationWithName:SetupRecordZoneChangeSubscriptionsDidComplete object:self userInfo:nil];
			[[NSNotificationCenter defaultCenter] postNotification:notification];
		}
	}];
	[updateSubscriptions addDependency:processSubscriptions];
	[queue addOperation:updateSubscriptions];
}


@end
