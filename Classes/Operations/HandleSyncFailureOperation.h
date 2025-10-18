//
//  HandleSyncErrorOperation.h
//  Easy List
//
//  Created by olive on 31/07/18.
//

#import "ConcurrentOperation.h"

@class SyncController;

@interface HandleSyncFailureOperation : ConcurrentOperation

- (instancetype)initWithSyncController:(SyncController*)controller error:(NSError*)error;

@end
