//
//  SyncManager.m
//  Easy List
//
//  Created by olive on 28/06/18.
//

#import "CloudManager.h"
#import <CloudKit/CloudKit.h>
#import "VerifyAccountStatusOperation.h"
#import "CloudConstants.h"

@interface CloudManager()

@property CloudManagerState setupState;
@property (copy) InitialSetupCompletionHandler initialSetupHandler;

@property (nonatomic, copy) NSArray <CKRecordZoneID*> *sharedZoneIDs;
@property (nonatomic, strong) CKRecordZoneID *listZoneID;
@property (nonatomic, strong) CKRecordID *userRecordID;

@end
//-----------------------------------------------

@implementation CloudManager

#pragma mark - Shared Instance
+(CloudManager*)sharedManager {
	static CloudManager *manager = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		manager = [[CloudManager alloc] init];
		manager.setupState = InitialSetupPending;
	});
	return manager;
}


#pragma mark - Public Methods
- (void)performInitialSetup:(InitialSetupCompletionHandler)completion {
	NSAssert((self == [CloudManager sharedManager]),
			 @"[<%@> <%@>] can only be invoked on the shared manager.", NSStringFromClass([self class]), NSStringFromSelector(_cmd));
	NSAssert((self.setupState == InitialSetupPending)||(self.setupState == InitialSetupFailed),
			 @"[<%@> <%@>] can be called only in pending or failed states.", NSStringFromClass([self class]), NSStringFromSelector(_cmd));

	self.initialSetupHandler = completion;
	self.setupState = InitialInSetupInProgress;

	//iCloud acc status check
	[self verifyAccountStatus];
}


- (CKDatabase*)privateDatabase {
	return [CKContainer defaultContainer].privateCloudDatabase;
}


#pragma mark - Private Methods
- (void)verifyAccountStatus {
	//this method can also be implemented using the VerifyAccountStatusOperation operation (call its start method, instead of using operation queue)
	__weak CloudManager *weakSelf = self;
	VerifyAccountStatusOperation *operation = [[VerifyAccountStatusOperation alloc] init];
	__block VerifyAccountStatusOperation *tempOperation = operation;
	[operation setCompletionBlock:^{
		if(tempOperation.accountStatus == CKAccountStatusNoAccount) {
			NSString *message = @"Please login into your iCloud Account on this device.";
			NSError *error = [NSError errorWithDomain:kEasyListErrorDomain code:ErrorCodeiCloudAccountStatusIssue
											 userInfo:@{NSLocalizedDescriptionKey:message}];
			[weakSelf reportInitialSetupError:error];
		} else if(tempOperation.accountStatus == CKAccountStatusRestricted) {
			NSString *message = @"iCloud account is unavailable on this device. Please enable iCloud account on this device to sync the lists on this device with your other iOS devices where this app is installed. You can continue to use this app in offline mode.";
			NSError *error = [NSError errorWithDomain:kEasyListErrorDomain code:ErrorCodeiCloudAccountStatusIssue
											 userInfo:@{NSLocalizedDescriptionKey:message}];
			[weakSelf reportInitialSetupError:error];
		} else if(tempOperation.accountStatus == CKAccountStatusCouldNotDetermine) {
			//Doc: Indicates that an error occurred during an attempt to retrieve the account status. The provided NSError object contains additional information.
			[weakSelf reportInitialSetupError:tempOperation.accountStatusError];
		} else if(tempOperation.accountStatus == CKAccountStatusAvailable) {
			[self fetchUserRecord];
		}
	}];
	[operation start];
}


- (void)fetchUserRecord {
	__weak CloudManager *weakSelf = self;
	[[CKContainer defaultContainer] fetchUserRecordIDWithCompletionHandler:^(CKRecordID * _Nullable recordID,
																			 NSError * _Nullable error) {
		if(error) {
			[weakSelf reportInitialSetupError:error];
		} else {
			weakSelf.userRecordID = recordID;
			[self fetchRecordZone];
		}
	}];
}


- (void)fetchRecordZone {
	__weak CloudManager *weakSelf = self;
	self.listZoneID = [[CKRecordZoneID alloc] initWithZoneName:PrivateDBCustomRecordZoneName ownerName:CKCurrentUserDefaultName];
	CKFetchRecordZonesOperation *fetchRecordZone = [[CKFetchRecordZonesOperation alloc] initWithRecordZoneIDs:@[self.listZoneID]];
	[fetchRecordZone setDatabase:[weakSelf privateDatabase]];
	[fetchRecordZone setFetchRecordZonesCompletionBlock:^(NSDictionary<CKRecordZoneID *,CKRecordZone *> * _Nullable recordZonesByZoneID, NSError * _Nullable operationError) {
		//todo: check for CKErrorUserDeletedZone?
		if(operationError) {
			//check for CKErrorZoneNotFound error
			if(operationError.code == CKErrorPartialFailure) {
				NSDictionary *errorsByZoneIDs = operationError.userInfo[CKPartialErrorsByItemIDKey];
				NSError *zoneSpecificError = errorsByZoneIDs[weakSelf.listZoneID];
				if(zoneSpecificError) {
					if(zoneSpecificError.code == CKErrorZoneNotFound) {
						dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
							[weakSelf createListZone];
						});
					} else {
						//ToDo
					}
				}
			} else {
				[weakSelf reportInitialSetupError:operationError];
			}
		} else {
			[weakSelf fetchRecordZonesInSharedDB];
		}
	}];
	[[self privateDatabase] addOperation:fetchRecordZone];
}


- (void)fetchRecordZonesInSharedDB {
	__weak CloudManager *weakSelf = self;
	CKFetchRecordZonesOperation *fetchOperation = [CKFetchRecordZonesOperation fetchAllRecordZonesOperation];
	[fetchOperation setFetchRecordZonesCompletionBlock:^(NSDictionary<CKRecordZoneID *,CKRecordZone *> * _Nullable recordZonesByZoneID, NSError * _Nullable operationError) {
		if(operationError) {
			NSLog(@"operationError = %@", operationError);
		} else {
			NSMutableArray *temp = [NSMutableArray array];
			for(CKRecordZoneID *zoneId in recordZonesByZoneID.allKeys) {
				if(![zoneId.zoneName isEqualToString:CKRecordZoneDefaultName]){
					[temp addObject:zoneId];
				}
			}
			weakSelf.sharedZoneIDs = [NSArray arrayWithArray:temp];
			weakSelf.setupState = InitialInSetupCompleted;
			weakSelf.initialSetupHandler(YES, nil);
		}
	}];
	[[CKContainer defaultContainer].sharedCloudDatabase addOperation:fetchOperation];
}


- (void)createListZone {
	CKRecordZone *listZone = [[CKRecordZone alloc] initWithZoneID:self.listZoneID];
	CKModifyRecordZonesOperation *operation = [[CKModifyRecordZonesOperation alloc] initWithRecordZonesToSave:@[listZone] recordZoneIDsToDelete:@[]];
	__weak CloudManager *weakSelf = self;
	[operation setModifyRecordZonesCompletionBlock:^(NSArray<CKRecordZone *> * _Nullable savedRecordZones, NSArray<CKRecordZoneID *> * _Nullable deletedRecordZoneIDs, NSError * _Nullable operationError) {
		 if(operationError) {
			 [weakSelf reportInitialSetupError:operationError];
		 } else {
			 [weakSelf fetchRecordZonesInSharedDB];
		 }
	 }];
	[[self privateDatabase] addOperation:operation];
}


- (void)reportInitialSetupError:(NSError*)error {
	self.setupState = InitialSetupFailed;
	self.initialSetupHandler(NO, error);
}


@end
