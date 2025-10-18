//
//  ConcurrentOperation.m
//  Easy List
//
//  Created by olive on 02/07/18.
//

#import "ConcurrentOperation.h"

NSString *isExecutingKey = @"isExecuting";
NSString *isFinishedKey = @"isFinished";

@interface ConcurrentOperation() {
}

@property (getter=isExecuting) BOOL executing;
@property (getter=isFinished) BOOL finished;

@end
//------------------------------------------------------

@implementation ConcurrentOperation

@synthesize executing = _executing;
@synthesize finished = _finished;

#pragma mark - Init

- (instancetype)init {
	self = [super init];
	if (self) {
		self.executing = NO;
		self.finished = NO;
	}
	return self;
}


#pragma mark - Overridden

- (void)main {
	NSAssert(NO, @"[<%@>] is an abstract method and must be overridden.", NSStringFromClass([self class]));
}


- (void)start {
	//It is possible for an operation to be cancelled before it begins executing or at any time while it is executing. Therefore, checking the value at the beginning of your main() method (and periodically throughout that method) lets you exit as quickly as possible when an operation is cancelled.
	if([self isCancelled]) {
		[self finishOperation];
		return;
	}

	[self setExecuting:YES];
	[NSThread detachNewThreadSelector:@selector(main) toTarget:self withObject:nil];
}


- (BOOL)isExecuting {
	return _executing;
}


-(void)setExecuting:(BOOL)executing {
	if(_executing != executing) {
		[self willChangeValueForKey:isExecutingKey];
		_executing = executing;
		[self didChangeValueForKey:isExecutingKey];
	}
}


- (BOOL)isFinished {
	return _finished;
}


- (void)setFinished:(BOOL)finished {
	if(_finished != finished) {
		[self willChangeValueForKey:isFinishedKey];
		_finished = finished;
		[self didChangeValueForKey:isFinishedKey];
	}
}


- (BOOL)isAsynchronous {
	return YES;
}


#pragma  mark - Public Methods
- (void)finishOperation {
	[self setExecuting:NO];
	[self setFinished:YES];
}


@end
