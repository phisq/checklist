//
//  FetchUserRecordOperation.h
//  Easy List
//
//  Created by olive on 03/07/18.
//

#import "ConcurrentOperation.h"

@class CKRecordID, CKContainer;

@interface FetchUserRecordOperation : ConcurrentOperation

@property (readonly) CKRecordID *userRecordID;
@property (readonly) NSError *operationError;

- (instancetype)initWithCloudKitContainer:(CKContainer*)container;

@end
