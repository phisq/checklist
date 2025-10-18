//
//  SharingControllerDelegate.m
//  Easy List
//
//  Created by olive on 31/08/18.
//

#import "SharingControllerDelegate.h"
#import "DataModelImports.h"

NSString *ShareNotificationShareObjectKey = @"ShareNotificationShareObjectKey";
NSString *ShareAttemptFailedNotification = @"ShareAttemptFailedNotification";
NSString *SharingDidStopSharingNotification = @"SharingDidStopSharingNotification";

@interface SharingControllerDelegate()

@property (nonatomic, strong) MOList *list;
@property (nonatomic, strong) CKRecord *listRecord;

@end
//-----------------------------------------------------

@implementation SharingControllerDelegate

- (instancetype)initWithList:(MOList*)list cloudkitRecord:(CKRecord*)record {
	self = [super init];
	if (self) {
		self.list = list;
		self.listRecord = record;
	}
	return self;
}


#pragma mark - UICloudSharingControllerDelegate
- (void)cloudSharingController:(UICloudSharingController *)sharingController failedToSaveShareWithError:(NSError *)error {
	NSNotification *notification = [NSNotification notificationWithName:ShareAttemptFailedNotification object:self userInfo:@{ShareNotificationShareObjectKey:sharingController.share}];
	[[NSNotificationCenter defaultCenter] postNotification:notification];
}


// corresponds to CKShareTitleKey on the expected share
- (NSString *)itemTitleForCloudSharingController:(UICloudSharingController *)sharingController {
	__block NSString *title = nil;
	[self.list.managedObjectContext performBlockAndWait:^{
		title = self.list.name;
	}];
	return title?title:@"List";
}


// corresponds to CKShareThumbnailImageDataKey on the expected share
- (nullable NSData *)itemThumbnailDataForCloudSharingController:(UICloudSharingController *)sharingController {
	NSDataAsset *icon = [[NSDataAsset alloc] initWithName:@"share_icon"];
	return [icon data];
}

//- (NSString *)itemTypeForCloudSharingController:(UICloudSharingController *)csc {}


- (void)cloudSharingControllerDidSaveShare:(UICloudSharingController *)sharingController {
	[self refreshRecord];
}


- (void)cloudSharingControllerDidStopSharing:(UICloudSharingController *)sharingController {
	[self refreshRecord];
}


#pragma mark - Private Methods
- (void)refreshRecord {
	__weak SharingControllerDelegate *weakSelf = self;
	CKFetchRecordsOperation *fetchRecord = [[CKFetchRecordsOperation alloc] initWithRecordIDs:@[self.listRecord.recordID]];
	[fetchRecord setQualityOfService:NSQualityOfServiceUserInitiated];
	[fetchRecord setFetchRecordsCompletionBlock:^(NSDictionary<CKRecordID *,CKRecord *> * _Nullable recordsByRecordID, NSError * _Nullable operationError) {
		if(operationError) {
			//handle error
		} else {
			CKRecord *record = recordsByRecordID[weakSelf.listRecord.recordID];
			[weakSelf updateListWithRecord:record];
		}
	}];
	[[CKContainer defaultContainer].privateCloudDatabase addOperation:fetchRecord];
}


- (void)updateListWithRecord:(CKRecord*)record {
	__weak SharingControllerDelegate *weakSelf = self;
	[self.list.managedObjectContext performBlock:^{
		[weakSelf.list updateWithValuesFromRecord:record];
	}];

	BOOL saved = [self.list.managedObjectContext save:nil];
	if(!saved) {
		[self.list.managedObjectContext rollback];
	}
}


@end
