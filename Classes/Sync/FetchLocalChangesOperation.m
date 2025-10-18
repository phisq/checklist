//
//  FetchLocalChangesOperation.m
//  Easy List
//
//  Created by olive on 06/07/18.
//

#import "FetchLocalChangesOperation.h"
#import <CoreData/CoreData.h>
#import "DataModelImports.h"

@interface FetchLocalChangesOperation()

@property(nonatomic, strong) NSManagedObjectContext *context;
@property (nonatomic, strong) NSArray<MOAbstractItem*>* changedEntities;
@property (nonatomic, strong) NSError* error;

@end
//--------------------------------------------------------

@implementation FetchLocalChangesOperation

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context {
	self = [super init];
	if (self) {
		self.context = context;
	}
	return self;
}


- (void)main {
	[self.context performBlock:^{
		NSFetchRequest *request = [MOAbstractItem fetchRequest];
		NSPredicate *predicate = [NSPredicate predicateWithFormat:@"(addedLocally=YES)||(modifiedLocally=YES)"];
		[request setPredicate:predicate];
		NSError *error = nil;
		NSArray *results = [self.context executeFetchRequest:request error:&error];
		if(error) {
			NSLog(@"error in fetching locally added records ... %@", error.localizedDescription);
			self.error = error;
			[self finishOperation];
		} else {
			if(![self isCancelled]) {
				self.changedEntities = [NSArray arrayWithArray:results];
			}
			[self finishOperation];
		}
	}];
}


@end
