//
//  VerifyAccountStatusOperation.h
//  Easy List
//
//  Created by olive on 02/07/18.
//

#import "ConcurrentOperation.h"
#import <CloudKit/CloudKit.h>

@interface VerifyAccountStatusOperation : ConcurrentOperation

@property (readonly) CKAccountStatus accountStatus;
@property (readonly) NSError *accountStatusError;

@end
