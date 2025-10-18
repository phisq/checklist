//
//  SiriAuthorizationOperation.m
//  Easy List
//
//  Created by olive on 03/07/18.
//

#import "SiriAuthorizationOperation.h"

@interface SiriAuthorizationOperation()

@property INSiriAuthorizationStatus authorizationStatus;

@end
//---------------------------------------------------------------------

@implementation SiriAuthorizationOperation

- (void)main {
	__weak SiriAuthorizationOperation *weakSelf = self;
	[INPreferences requestSiriAuthorization:^(INSiriAuthorizationStatus status) {
		weakSelf.authorizationStatus = status;
		[weakSelf finishOperation];
	}];
}

@end
