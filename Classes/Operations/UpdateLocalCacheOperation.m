//
//  UpdateLocalCacheOperation.m
//  Easy List
//
//  Created by olive on 12/07/18.
//

#import "UpdateLocalCacheOperation.h"
#import <CloudKit/CloudKit.h>
#import <CoreData/CoreData.h>
#import "DataModelImports.h"
#import "CloudConstants.h"
#import "UserNotificationsManager.h"

@interface UpdateLocalCacheOperation()

@property (nonatomic, strong) NSError *operationError;
@property (nonatomic, strong) NSManagedObjectContext *context;

@end
//--------------------------------------------------------

@implementation UpdateLocalCacheOperation

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context {
	self = [super init];
	if (self) {
		self.context = context;
	}
	return self;
}


- (void)main {
	NSMutableArray <NSUUID*> *uuids = [NSMutableArray array];
	NSMutableDictionary *recordsByUUIDString = [NSMutableDictionary dictionary];
	for(CKRecord* record in self.recordsToSave) {
		[uuids addObject:[[NSUUID alloc] initWithUUIDString:record.recordID.recordName]];
		[recordsByUUIDString setObject:record forKey:record.recordID.recordName];
	}

	__weak UpdateLocalCacheOperation *weakSelf = self;
	NSMutableArray *createdItems = [NSMutableArray array];
	[self.context performBlock:^{
		NSFetchRequest *request = [MOAbstractItem fetchRequest] ;
		NSPredicate *predicate = [NSPredicate predicateWithFormat:@"uuid IN %@", uuids];
		[request setPredicate:predicate];
		NSError *error = nil;
		NSArray *results = [request execute:&error];
		if(error) {
			weakSelf.operationError = error;
			[weakSelf finishOperation];
		} else {
			//update records that were modified in the cloud
			for(MOAbstractItem *abstractItem in results) {
				if([abstractItem isKindOfClass:[MOList class]]) {
					[(MOList*)abstractItem updateWithValuesFromRecord:recordsByUUIDString[abstractItem.uuid.UUIDString]];
				} else if([abstractItem isKindOfClass:[MOItem class]]) {
					[(MOItem*)abstractItem updateWithValuesFromRecord:recordsByUUIDString[abstractItem.uuid.UUIDString]];
				}
				[uuids removeObject:abstractItem.uuid];
			}

			//insert records that were added in the cloud
			CKRecord *record = nil;
			for(NSUUID *uuid in uuids) {
				record = recordsByUUIDString[uuid.UUIDString];
				if([record.recordType isEqualToString:kRecordTypeList]) {
					[MOList insertEntityForRecord:record context:self.context];
				} else if([record.recordType isEqualToString:kRecordTypeItem]) {
					MOItem *item = [MOItem insertEntityForRecord:record context:self.context];
					[createdItems addObject:item];
				}
			}

			NSError *saveError = nil;
			[self.context save:&error];
			if(saveError) {
				[self.context rollback];
				weakSelf.operationError = saveError;
			} else {
				for(MOAbstractItem *abstractItem in results) {
					if([abstractItem isKindOfClass:[MOItem class]]) {
						CKRecord *record = recordsByUUIDString[abstractItem.uuid.UUIDString];
						if([record.allKeys containsObject:@"reminder"]) {
							[weakSelf updateLocalNotificationRequestForItem:(MOItem*)abstractItem];
						}
					}
				}
				for(MOItem *item in createdItems) {
					if(item.reminderDate && ([[NSDate date] compare:item.reminderDate] == NSOrderedAscending)) {
						[weakSelf setLocalNotificationRequestForItem:item];
					}
				}
			}
			[weakSelf finishOperation];
		}
	}];
}


- (void)updateLocalNotificationRequestForItem:(MOItem*)item {
	//this method must be called from within the performBlock/performBlockAndWait of the context
	NSString *title = item.name;
	NSString *identifier = item.uuid.UUIDString;
	NSDate *reminderDate = item.reminderDate;

	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		//remove existing notification request for the previous reminder date (if any)
		[[UserNotificationsManager sharedManager] removeNotificationRequestWithIdentifier:identifier];
		if(reminderDate && ([[NSDate date] compare:reminderDate] == NSOrderedAscending)) {
			//schedule new notification request for the current date
			[[UserNotificationsManager sharedManager] addNotificationRequestWithIdentifier:identifier body:title
																					  date:reminderDate];
		}
	});
}


- (void)setLocalNotificationRequestForItem:(MOItem*)item {
	//this method must be called from within the performBlock/performBlockAndWait of the context
	NSString *title = item.name;
	NSString *identifier = item.uuid.UUIDString;
	NSDate *reminderDate = item.reminderDate;
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		[[UserNotificationsManager sharedManager] addNotificationRequestWithIdentifier:identifier body:title date:reminderDate];
	});
}


@end
