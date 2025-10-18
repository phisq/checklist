//
//  RemovedUploadedChangesOperation.m
//  Easy List
//
//  Created by olive on 08/07/18.
//

#import "CleanupChangeTrackingOperation.h"
#import <CoreData/CoreData.h>
#import "DataModelImports.h"
#import <CloudKit/Cloudkit.h>

@interface CleanupChangeTrackingOperation()

@property (nonatomic, strong) NSMutableArray<CKRecord*>*savedRecords;
@property (nonatomic, strong) NSManagedObjectContext *context;
@property (nonatomic, strong) NSError *operationError;

@end
//--------------------------------------------------------

@implementation CleanupChangeTrackingOperation

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context {
	self = [super init];
	if (self) {
		self.context = context;
		self.savedRecords = [NSMutableArray array];
	}
	return self;
}


- (void)main {
	NSMutableArray <NSUUID*> *UUIDs = [NSMutableArray array];
	NSMutableDictionary *recordsByUUIDString = [NSMutableDictionary dictionary];
	for(CKRecord* record in self.savedRecords) {
		[UUIDs addObject:[[NSUUID alloc] initWithUUIDString:record.recordID.recordName]];
		[recordsByUUIDString setObject:record forKey:record.recordID.recordName];
	}

	__weak CleanupChangeTrackingOperation *weakSelf = self;
	[self.context performBlock:^{
		NSFetchRequest *request = [MOAbstractItem fetchRequest];
		NSPredicate *predicate = [NSPredicate predicateWithFormat:@"uuid IN %@", UUIDs];
		[request setPredicate:predicate];
		NSError *fetchError = nil;
		NSArray *results = [self.context executeFetchRequest:request error:&fetchError];
		if(fetchError) {
			weakSelf.operationError = fetchError;
			[weakSelf finishOperation];
		} else {
			for(MOAbstractItem *abstractItem in results) {
				[abstractItem setAddedLocally:NO];
				[abstractItem setModifiedLocally:NO];
				[abstractItem setTimestamp:nil];

				if([abstractItem isKindOfClass:[MOList class]]) {
					[(MOList*)abstractItem updateWithValuesFromRecord:recordsByUUIDString[abstractItem.uuid.UUIDString]];
				} else if([abstractItem isKindOfClass:[MOItem class]]) {
					[(MOItem*)abstractItem updateWithValuesFromRecord:recordsByUUIDString[abstractItem.uuid.UUIDString]];
				}
			}
			NSError *saveError = nil;
			BOOL saved = [self.context save:&saveError];
			if(!saved) {
				[weakSelf.context rollback];
				weakSelf.operationError = saveError;
			}
			[weakSelf finishOperation];
		}
	}];
}


#pragma mark - Public Methods
- (void)addRecordsSaved:(NSArray*)records {
	[self.savedRecords addObjectsFromArray:records];
//	@synchronized(self) {
//		[self.savedRecords addObjectsFromArray:records];
//	}
}


@end
