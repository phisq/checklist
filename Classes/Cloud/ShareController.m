//
//  ShareController.m
//  Easy List
//
//  Created by olive on 02/08/18.
//

#import "ShareController.h"
#import "CloudManager.h"
#import "DataModelImports.h"
#import <CloudKit/CloudKit.h>
#import "SharingControllerDelegate.h"

NSString *ShareControllerDidAcceptShareNotification = @"ShareControllerDidAcceptShareNotification";
NSString *ShareControllerSharedRecordKey = @"ShareControllerSharedRecordKey";

@interface ShareController()

@property (nonatomic, strong) SharingControllerDelegate *sharingControllerDelegate;

@end

//---------------------------------------------------------

@implementation ShareController

#pragma mark - Singleton Instance

+(ShareController*)sharedController {
	static ShareController *controller = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		controller = [[ShareController alloc] init];
	});
	return controller;
}


#pragma mark - Public Methods

- (void)presentSharingPaneForList:(MOList*)list inviewController:(UIViewController*)viewController sender:(UIBarButtonItem*)sender {
	__weak ShareController *weakSelf = self;
	CKRecord *listRecord = [list cloudkitRecord];
	self.sharingControllerDelegate = [[SharingControllerDelegate alloc] initWithList:list cloudkitRecord:listRecord];
	if(listRecord.share) {
		CKFetchRecordsOperation *fetchShare = [[CKFetchRecordsOperation alloc] initWithRecordIDs:@[listRecord.share.recordID]];
		[fetchShare setQualityOfService:NSQualityOfServiceUserInitiated];
		[fetchShare setFetchRecordsCompletionBlock:^(NSDictionary<CKRecordID *,CKRecord *> * _Nullable recordsByRecordID, NSError * _Nullable operationError) {
			if(operationError) {
				//handle error
			} else {
				CKShare *share = (CKShare *)recordsByRecordID[listRecord.share.recordID];
				[weakSelf _presentSharingControllerWithShare:share sharedRecord:listRecord inViewController:viewController popoverBarButtonItem:sender];
			}
		}];
		[[CKContainer defaultContainer].privateCloudDatabase addOperation:fetchShare];
	} else {
		[weakSelf _presentSharingControllerWithShare:nil sharedRecord:listRecord inViewController:viewController popoverBarButtonItem:sender];
	}
}


- (void)acceptShareWithMetaData:(CKShareMetadata*)metadata {
	CKAcceptSharesOperation *operation = [[CKAcceptSharesOperation alloc] initWithShareMetadatas:@[metadata]];
	[operation setPerShareCompletionBlock:^(CKShareMetadata * _Nonnull shareMetadata, CKShare * _Nullable acceptedShare, NSError * _Nullable error) {
		if(error) {
			NSLog(@"perShareCompletionBlock error: %@", error);
		}
	}];
	[operation setAcceptSharesCompletionBlock:^(NSError * _Nullable operationError) {
		if(operationError) {
			NSLog(@"acceptSharesCompletionBlock error: %@", operationError);
		} else {
			[self fetchSharedRecordWithID:metadata.rootRecordID];
		}
	}];
	[[CKContainer defaultContainer] addOperation:operation];
}


- (void)removeSharedList:(MOList*)list {
	CKRecord *record = [list cloudkitRecord];
	CKModifyRecordsOperation *operation = [[CKModifyRecordsOperation alloc] initWithRecordsToSave:nil recordIDsToDelete:@[record.share.recordID]];
	[operation setPerRecordCompletionBlock:^(CKRecord * _Nonnull record, NSError * _Nullable error) {
		NSLog(@"error in removing share = %@", error);
	}];
	[operation setModifyRecordsCompletionBlock:^(NSArray<CKRecord *> * _Nullable savedRecords, NSArray<CKRecordID *> * _Nullable deletedRecordIDs, NSError * _Nullable operationError) {
		if(operationError) {
			NSLog(@"operationError (removing share) = %@", operationError);
		} else {
			NSLog(@"removed share ...");
		}
	}];
	[[CKContainer defaultContainer].sharedCloudDatabase addOperation:operation];
}


#pragma mark - Private Methods

- (void)fetchSharedRecordWithID:(CKRecordID*)recordID {
	CKFetchRecordsOperation *fetchShare = [[CKFetchRecordsOperation alloc] initWithRecordIDs:@[recordID]];
	[fetchShare setQualityOfService:NSQualityOfServiceUserInitiated];
	[fetchShare setFetchRecordsCompletionBlock:^(NSDictionary<CKRecordID *,CKRecord *> * _Nullable recordsByRecordID, NSError * _Nullable operationError) {
		if(operationError) {
			//handle error
		} else {
			CKRecord *record = recordsByRecordID[recordID];
			NSNotification *notification = [[NSNotification alloc] initWithName:ShareControllerDidAcceptShareNotification object:self userInfo:@{ShareControllerSharedRecordKey:record}];
			[[NSNotificationCenter defaultCenter] postNotification:notification];
		}
	}];
	[[CKContainer defaultContainer].sharedCloudDatabase addOperation:fetchShare];
}


- (void)createShareForRecord:(CKRecord*)record completion:(void(^)(CKShare*, CKContainer*, NSError*))handler {
	CKShare *share = [[CKShare alloc] initWithRootRecord:record];
	CKModifyRecordsOperation *operation = [[CKModifyRecordsOperation alloc] initWithRecordsToSave:@[record, share] recordIDsToDelete:nil];
	operation.savePolicy = CKRecordSaveAllKeys;

	[operation setPerRecordCompletionBlock:^(CKRecord * _Nonnull record, NSError * _Nullable error) {
		NSLog(@"perRecordCompletionBlock = %@", error);
	}];
	[operation setModifyRecordsCompletionBlock:^(NSArray<CKRecord *> * _Nullable savedRecords, NSArray<CKRecordID *> * _Nullable deletedRecordIDs, NSError * _Nullable operationError) {
		handler(share, [CKContainer defaultContainer], operationError);
	}];
	[[CloudManager sharedManager].privateDatabase addOperation:operation];
}


- (void)_presentSharingControllerWithShare:(CKShare*)share sharedRecord:(CKRecord*)record
						  inViewController:(UIViewController*)viewController popoverBarButtonItem:(UIBarButtonItem*)buttonItem {
	__weak ShareController *weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		UICloudSharingController *sharingController = nil;
		if(share) {
			sharingController = [[UICloudSharingController alloc] initWithShare:share container:[CKContainer defaultContainer]];
		} else {
			sharingController = [[UICloudSharingController alloc] initWithPreparationHandler:
								 ^(UICloudSharingController * _Nonnull controller, void (^ _Nonnull preparationCompletionHandler)(CKShare * _Nullable, CKContainer * _Nullable, NSError * _Nullable)) {
									 [weakSelf createShareForRecord:record completion:preparationCompletionHandler];
								 }];
		}

		sharingController.delegate = weakSelf.sharingControllerDelegate;
		UIPopoverPresentationController *popoverPresentationController = sharingController.popoverPresentationController;
		if(popoverPresentationController) {
			//https://developer.apple.com/documentation/uikit/uicloudsharingcontroller?language=objc
			popoverPresentationController.barButtonItem = buttonItem;
		}
		[viewController presentViewController:sharingController animated:YES completion:nil];
	});
}


@end
