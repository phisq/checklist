//
//  HandleSyncErrorOperation.m
//  Easy List
//
//  Created by olive on 31/07/18.
//

#import "HandleSyncFailureOperation.h"
#import <CloudKit/CloudKit.h>
#import "Constants.h"
#import "SyncController.h"

@interface HandleSyncFailureOperation()

@property (nonatomic, strong) NSError *syncError;
@property (nonatomic, strong) SyncController *syncController;

@end
//----------------------------------------------------

@implementation HandleSyncFailureOperation

- (instancetype)initWithSyncController:(SyncController*)controller error:(NSError*)error {
	self = [super init];
	if (self) {
		self.syncError = error;
		self.syncController = controller;
	}
	return self;
}


- (void)main {
	if(self.syncError.code != CKErrorNetworkUnavailable) {
		NSTimeInterval delay = SYNC_TIME_INTERVAL_SECONDS;
		if(self.syncError.userInfo[CKErrorRetryAfterKey]) {
			NSNumber *number = self.syncError.userInfo[CKErrorRetryAfterKey];
			delay = number.doubleValue;
		}
		[self.syncController performSyncAfterDelay:delay];
	}
	NSNotification *notification = [NSNotification notificationWithName:SyncDidFailNotification object:self userInfo:@{NSUnderlyingErrorKey:self.syncError}];
	[[NSNotificationCenter defaultCenter] postNotification:notification];
}


@end
