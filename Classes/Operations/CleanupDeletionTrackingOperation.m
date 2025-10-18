//
//  RemoveDeletedRecordsOperation.m
//  Easy List
//
//  Created by olive on 08/07/18.
//

#import "CleanupDeletionTrackingOperation.h"
#import <CoreData/CoreData.h>
#import "DataModelImports.h"
#import <CloudKit/Cloudkit.h>

@interface CleanupDeletionTrackingOperation()

@property (nonatomic, copy) NSMutableArray<CKRecordID*>*deletedRecordIDs;
@property (nonatomic, strong) NSManagedObjectContext *context;
@property (nonatomic, strong) NSError *operationError;

@end
//--------------------------------------------------------

@implementation CleanupDeletionTrackingOperation

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context {
	self = [super init];
	if (self) {
		self.context = context;
	}
	return self;
}


- (void)main {
	NSMutableArray <NSUUID*> *UUIDs = [NSMutableArray array];
	for(CKRecordID *recordID in self.deletedRecordIDs) {
		[UUIDs addObject:[[NSUUID alloc] initWithUUIDString:recordID.recordName]];
	}

	[self.context performBlock:^{
		NSFetchRequest *request = [MODeletedRecord fetchRequest];
		NSPredicate *predicate = [NSPredicate predicateWithFormat:@"uuid IN %@", UUIDs];
		[request setPredicate:predicate];
		NSError *fetchError = nil;
		NSArray *results = [self.context executeFetchRequest:request error:&fetchError];
		if(fetchError) {
			self.operationError = fetchError;
			[self finishOperation];
		} else {
			for(MODeletedRecord *deletedRecord in results) {
				[self.context deleteObject:deletedRecord];
			}
			NSError *saveError = nil;
			BOOL saved = [self.context save:&saveError];
			if(!saved) {
				[self.context rollback];
				self.operationError = saveError;
			}
			[self finishOperation];
		}
	}];
}


#pragma mark - Public Methods
- (void)addDeletedRecordIDs:(NSArray<CKRecordID*>*)recordIDs {
	@synchronized(self) {
		[self.deletedRecordIDs addObjectsFromArray:recordIDs];
	}
}


@end
