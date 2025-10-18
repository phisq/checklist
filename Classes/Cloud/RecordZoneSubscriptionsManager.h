//
//  RecordZoneSubscriptionsManager.h
//  Easy List
//
//  Created by olive on 30/08/18.
//

#import <Foundation/Foundation.h>

FOUNDATION_EXPORT NSString * SetupRecordZoneChangeSubscriptionsDidComplete;
FOUNDATION_EXPORT NSString * SetupRecordZoneChangeSubscriptionsFailed;

@class CKRecordZoneID, CKDatabase;

@interface RecordZoneSubscriptionsManager : NSObject

+(RecordZoneSubscriptionsManager*)sharedManager;

- (void)setupSubscriptionsForRecordZones:(NSArray<CKRecordZoneID*>*)recordZoneIDs inDatabase:(CKDatabase*)database;

@end
