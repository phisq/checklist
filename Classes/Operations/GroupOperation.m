//
//  GroupOperation.m
//  Easy List
//
//  Created by olive on 04/07/18.
//

#import "GroupOperation.h"

@interface GroupOperation()

@property (nonatomic, strong) NSOperationQueue *internalQueue;
@property (nonatomic, strong) NSBlockOperation *lastOperation;

@end

//---------------------------------------------------------------------------------------
@implementation GroupOperation

- (instancetype)init {
	self = [super init];
	if (self) {
		self.internalQueue = [[NSOperationQueue alloc] init];
		[self.internalQueue setSuspended:YES]; //hold on until this group operation itself starts execution (that is, until the main method of this operation is executed)

		/* Terminal operation (lastOperation) is just an empty block. Since this group operation has to end at some point, we add this dummy "lastOperation", in whose completion block this group operation is set to finished state. All other operations added to this group are executed before this "lastOperation" using dependency.
		*/
		self.lastOperation = [NSBlockOperation blockOperationWithBlock:^{
			//empty block
		}];
		__weak GroupOperation *weakSelf = self;
		[self.lastOperation setCompletionBlock:^{
			[weakSelf finishOperation];
		}];
		[self.internalQueue addOperation:self.lastOperation];
	}
	return self;
}


- (void)addOperation:(NSOperation*)operation {
	[self.lastOperation addDependency:operation];
	[self.internalQueue addOperation:operation];
}


- (void)addOperations:(NSArray<NSOperation*>*)operations {
	for(NSOperation* operation in operations) {
		[self addOperation:operation];
	}
}


- (void)main {
	[self.internalQueue setSuspended:NO];
}


- (void)cancel {
	[self.internalQueue cancelAllOperations];
	[super cancel];
}


@end
