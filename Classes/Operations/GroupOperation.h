//
//  GroupOperation.h
//  Easy List
//
//  Created by olive on 04/07/18.
//

#import "ConcurrentOperation.h"

//Reference: http://ioscoachfrank.com/2017/04/01/grouping-operations.html

@interface GroupOperation : ConcurrentOperation

- (void)addOperation:(NSOperation*)operation;
- (void)addOperations:(NSArray<NSOperation*>*)operations;

@end
