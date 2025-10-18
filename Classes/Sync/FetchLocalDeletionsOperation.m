//
//  FetchLocalDeletionsOperation.m
//  Easy List
//
//  Created by olive on 07/07/18.
//

#import "FetchLocalDeletionsOperation.h"
#import <CoreData/CoreData.h>
#import "DataModelImports.h"
#import <CloudKit/CloudKit.h>

@interface FetchLocalDeletionsOperation()

@property (nonatomic, strong) NSManagedObjectContext *context;
@property (nonatomic, strong) NSArray<MODeletedRecord*>* deletions;
@property (nonatomic, strong) NSArray<CKRecordID*>* deletedRecordIDs;
@property (nonatomic, strong) NSError* error;

@end
//--------------------------------------------------------

@implementation FetchLocalDeletionsOperation

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context {
	self = [super init];
	if (self) {
		self.context = context;
	}
	return self;
}


- (void)main {
	[self.context performBlock:^{
		NSFetchRequest *request = [MODeletedRecord fetchRequest];
		NSError *error = nil;
		NSArray *results = [self.context executeFetchRequest:request error:&error];
		if(error) {
			NSLog(@"error in fetching locally added records ... %@", error.localizedDescription);
			self.error = error;
			[self finishOperation];
		} else {
			if(![self isCancelled]) {
				self.deletions = [NSArray arrayWithArray:results];

				NSMutableArray<CKRecordID*> *recordIDs = [NSMutableArray array];
				CKRecordID *recordID = nil;
				for(MODeletedRecord *deletion in self.deletions) {
					recordID = [deletion cloudkitRecordID];
					if(recordID) {[recordIDs addObject:recordID];}
				}
				self.deletedRecordIDs = [NSArray arrayWithArray:recordIDs];
			}
			[self finishOperation];
		}
	}];
}


@end
