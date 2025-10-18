//
//  ConditionalOperation.m
//  Easy List
//
//  Created by olive on 04/07/18.
//

#import "ConditionalOperation.h"

NSString *isCancelledKey = @"isCancelled";

@interface ConditionalOperation() {
}

@property (getter=isCancelled) BOOL cancelled;

@end
//------------------------------------------------------

@implementation ConditionalOperation

//https://stackoverflow.com/questions/19784454/when-should-i-use-synthesize-explicitly
@synthesize cancelled = _cancelled;

#pragma mark - Overridden

- (BOOL)isReady {
	if([super isReady]) {
		if(self.conditionBlock) {
			if(!self.conditionBlock()) {
				[self setCancelled:YES];
			}
			return YES;
		} else {
			return YES;
		}
	} else {
		return NO;
	}
}


- (BOOL)isCancelled {
	return _cancelled;
}


-(void)setCancelled:(BOOL)flag {
	if(_cancelled != flag) {
		[self willChangeValueForKey:isCancelledKey];
		_cancelled = flag;
		[self didChangeValueForKey:isCancelledKey];
	}
}


@end
