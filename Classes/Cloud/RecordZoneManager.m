//
//  ZoneManager.m
//  Easy List
//
//  Created by olive on 30/06/18.
//

//https://stackoverflow.com/questions/37451722/how-to-know-if-the-cloudkit-zone-exists-already
/* Answer by "rmaddy": To see if a specific zone exists, use CKFetchRecordZonesOperation and pass just the one record zone ID. You only need to do this once if your code is setup properly. Create a class that represents a record zone. This class should perform all of the CloudKit operations for a given zone. When you initialize an instance of this class for a specific zone, you can check to see if the zone exists. If not, then create the zone. Then you use that specific instance of this zone helper class each time you need to read or write data to that zone. Of course every read and write operation needs to check error results to check for CKErrorZoneNotFound errors. Getting such an error probably means the zone was deleted from another copy of the app.
 */

#import "RecordZoneManager.h"
#import <CloudKit/CloudKit.h>

NSString *kServerChangeTokenKey = @"ServerChangeTokenKey";

@interface RecordZoneManager()

@property (nonatomic, strong) CKRecordZone *recordZone;
@property (nonatomic, strong) CKDatabase *database;

@end
//-------------------------------------------------------------

@implementation RecordZoneManager

- (instancetype)initWithRecordZone:(CKRecordZone*)zone database:(CKDatabase*)database {
	self = [super init];
	if (self) {
		self.database = database;
		self.recordZone = zone;
	}
	return self;
}


- (void)fetchZoneChanges {
	CKFetchRecordZoneChangesOptions *options = [[CKFetchRecordZoneChangesOptions alloc] init];
	options.previousServerChangeToken = [RecordZoneManager
										 previousServerChangeTokenForZoneWithName:self.recordZone.zoneID.zoneName];
	NSDictionary *info = @{self.recordZone.zoneID:options};
	CKFetchRecordZoneChangesOperation *fetchZoneChangesOperation = [[CKFetchRecordZoneChangesOperation alloc]
																	initWithRecordZoneIDs:@[self.recordZone.zoneID]
																	optionsByRecordZoneID:info];

	[fetchZoneChangesOperation setRecordChangedBlock:^(CKRecord * _Nonnull record) {
		
	}];

	[fetchZoneChangesOperation setRecordWithIDWasDeletedBlock:
	 ^(CKRecordID * _Nonnull recordID, NSString * _Nonnull recordType) {
		 
	}];

	[fetchZoneChangesOperation setRecordZoneFetchCompletionBlock:
	 ^(CKRecordZoneID * _Nonnull recordZoneID, CKServerChangeToken * _Nullable serverChangeToken,
	   NSData * _Nullable clientChangeTokenData, BOOL moreComing, NSError * _Nullable recordZoneError) {
		
	}];

	[fetchZoneChangesOperation setFetchRecordZoneChangesCompletionBlock:^(NSError * _Nullable operationError) {
		
	}];
	[self.database addOperation:fetchZoneChangesOperation];
}


#pragma mark - Private Util Methods

+ (CKServerChangeToken*)previousServerChangeTokenForZoneWithName:(NSString*)zoneName {
	CKServerChangeToken *token = nil;
	NSData *data = [[NSUserDefaults standardUserDefaults] objectForKey:zoneName];
	if(data) {
		token = [NSKeyedUnarchiver unarchiveObjectWithData:data];
	}
	return token;
}


@end
