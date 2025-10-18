//
//  DeleteLocalRecordsOperation.m
//  Easy List
//
//  Created by olive on 13/07/18.
//

#import "DeleteLocalRecordsOperation.h"

#import <CloudKit/CloudKit.h>
#import <CoreData/CoreData.h>
#import "DataModelImports.h"

@interface DeleteLocalRecordsOperation()

@property (nonatomic, strong) NSError *operationError;
@property (nonatomic, strong) NSManagedObjectContext *context;

@end
//--------------------------------------------------------

@implementation DeleteLocalRecordsOperation

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context {
	self = [super init];
	if (self) {
		self.context = context;
	}
	return self;
}


- (void)main {
	NSMutableArray <NSUUID*> *UUIDs = [NSMutableArray array];
	for(CKRecordID* recordID in self.recordIDsToDelete) {
		NSUUID *uuid = [[NSUUID alloc] initWithUUIDString:recordID.recordName];
		if(uuid) {
			[UUIDs addObject:uuid];
		}
	}

	__weak DeleteLocalRecordsOperation *weakSelf = self;
	[self.context performBlock:^{
		NSFetchRequest *request = [MOAbstractItem fetchRequest];
		NSPredicate *predicate = [NSPredicate predicateWithFormat:@"uuid IN %@", UUIDs];
		[request setPredicate:predicate];
		NSError *error = nil;
		NSArray *results = [request execute:&error];
		if(error) {
			weakSelf.operationError = error;
			[weakSelf finishOperation];
		} else {
			for(MOAbstractItem *item in results) {
				[self.context deleteObject:item];
			}
			NSError *saveError = nil;
			[self.context save:&error];
			if(saveError) {
				[self.context rollback];
				weakSelf.operationError = saveError;
			}
			[weakSelf finishOperation];
		}
	}];
}


@end
