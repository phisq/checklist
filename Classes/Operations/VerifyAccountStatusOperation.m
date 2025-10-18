//
//  VerifyAccountStatusOperation.m
//  Easy List
//
//  Created by olive on 02/07/18.
//

#import "VerifyAccountStatusOperation.h"
#import <CloudKit/CloudKit.h>

@interface VerifyAccountStatusOperation()

@property CKAccountStatus accountStatus;
@property (strong, nonatomic) NSError *accountStatusError;

@end
//------------------------------------------------------

@implementation VerifyAccountStatusOperation

#pragma mark - Init

- (instancetype)init {
	self = [super init];
	if (self) {
		self.accountStatus = CKAccountStatusAvailable; //Doc: An error occurred when getting the account status, consult the corresponding NSError
	}
	return self;
}


#pragma mark - Overridden

- (void)main {
	__weak VerifyAccountStatusOperation *weakSelf = self;
	[[CKContainer defaultContainer] accountStatusWithCompletionHandler:^(CKAccountStatus accountStatus, NSError *error) {
		weakSelf.accountStatus = accountStatus;
		if(accountStatus == CKAccountStatusCouldNotDetermine) {
			weakSelf.accountStatusError = error;
		}
		[weakSelf finishOperation];
	 }];
}


@end
