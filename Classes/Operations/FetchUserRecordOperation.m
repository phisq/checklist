//
//  FetchUserRecordOperation.m
//  Easy List
//
//  Created by olive on 03/07/18.
//

#import "FetchUserRecordOperation.h"
#import <CloudKit/CloudKit.h>

@interface FetchUserRecordOperation()

@property (strong) CKContainer *container;
@property (strong, nonatomic) CKRecordID *userRecordID;
@property (strong, nonatomic) NSError *operationError;

@end
//-------------------------------------------------------------------------

@implementation FetchUserRecordOperation

- (instancetype)initWithCloudKitContainer:(CKContainer*)container {
	self = [super init];
	if (self) {
		self.container = container;
	}
	return self;
}


- (void)main {
	__weak FetchUserRecordOperation *weakSelf = self;
	[self.container fetchUserRecordIDWithCompletionHandler:^(CKRecordID * _Nullable recordID, NSError * _Nullable error) {
		if(error) {
			weakSelf.operationError = error;
		} else {
			weakSelf.userRecordID = recordID;
		}
		[self finishOperation];
	}];
}


@end
