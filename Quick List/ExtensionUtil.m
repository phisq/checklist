//
//  ExtensionUtil.m
//  Quick List
//
//  Created by olive on 25/06/18.
//

#import "ExtensionUtil.h"
#import <Intents/Intents.h>
#import "DataModelImports.h"
#import "CoreDataManager.h"

@implementation ExtensionUtil

#pragma mark - Private Methods
+ (INTask*)intentTaskForItem:(NSManagedObjectID*)objId {
	__block NSString *itemname = nil;
	__block NSString *itemIdentifier = nil;
	__block BOOL completed = nil;
	__block NSDate *reminderDate = nil;

	NSManagedObjectContext *context = [CoreDataManager sharedManager].backgroundContext;
	[context performBlockAndWait:^{
		MOItem *item = [context objectWithID:objId];
		itemname = item.name;
		itemIdentifier = item.uuid.UUIDString;
		completed = item.completed;
		reminderDate = item.reminderDate;
	}];

	INSpeakableString *speakableText = [[INSpeakableString alloc] initWithSpokenPhrase:itemname];
	INTaskStatus status = completed?INTaskStatusCompleted:INTaskStatusNotCompleted;
	INTemporalEventTrigger *trigger = nil;

	if(reminderDate) {
		NSCalendarUnit unit = NSCalendarUnitYear|NSCalendarUnitMonth|NSCalendarUnitDay|NSCalendarUnitHour|NSCalendarUnitMinute;
		NSDateComponents *components = [[NSCalendar currentCalendar] components:unit fromDate:reminderDate];
		INDateComponentsRange *range = [[INDateComponentsRange alloc] initWithStartDateComponents:components endDateComponents:nil];
		trigger = [[INTemporalEventTrigger alloc] initWithDateComponentsRange:range];
	}

	INTask *task = [[INTask alloc] initWithTitle:speakableText status:status taskType:INTaskTypeCompletable spatialEventTrigger:nil temporalEventTrigger:trigger createdDateComponents:nil modifiedDateComponents:nil identifier:itemIdentifier];

	return task;
}


+ (INTaskList*)intentTaskListForListWithObjId:(NSManagedObjectID*)objId {
	__block NSString *listname = nil;
	__block NSString *identifier = nil;
	__block NSArray<MOItem*> *items = nil;

	NSManagedObjectContext *context = [CoreDataManager sharedManager].backgroundContext;
	__block NSError *error = nil;
	//get all items for the list
	[context performBlockAndWait:^{
		MOList *list = [context objectWithID:objId];
		listname = list.name;
		identifier = list.uuid.UUIDString;

		NSFetchRequest *request = [MOItem fetchRequest];
		NSPredicate *predicate = [NSPredicate predicateWithFormat:@"listUUID == %@", list.uuid];
		[request setPredicate:predicate];

		items = [context executeFetchRequest:request error:&error];
	}];

	INSpeakableString *speakableText = [[INSpeakableString alloc] initWithSpokenPhrase:listname];
	NSArray<INTask*> *tasks =nil;
	if(items) {
		NSMutableArray *temp = [NSMutableArray array];
		[context performBlockAndWait:^{
			for(MOItem *item in items) {
				INSpeakableString *speakableText = [[INSpeakableString alloc] initWithSpokenPhrase:item.name];
				INTaskStatus status = item.completed?INTaskStatusCompleted:INTaskStatusNotCompleted;
				INTemporalEventTrigger *trigger = nil;

				if(item.reminderDate) {
					NSCalendarUnit unit = NSCalendarUnitYear|NSCalendarUnitMonth|NSCalendarUnitDay|NSCalendarUnitHour|NSCalendarUnitMinute;
					NSDateComponents *components = [[NSCalendar currentCalendar] components:unit fromDate:item.reminderDate];
					INDateComponentsRange *range = [[INDateComponentsRange alloc] initWithStartDateComponents:components endDateComponents:nil];
					trigger = [[INTemporalEventTrigger alloc] initWithDateComponentsRange:range];
				}

				INTask *task = [[INTask alloc] initWithTitle:speakableText status:status taskType:INTaskTypeCompletable spatialEventTrigger:nil temporalEventTrigger:trigger createdDateComponents:nil modifiedDateComponents:nil identifier:item.uuid.UUIDString];

				[temp addObject:task];
			}
		}];
		tasks = [NSArray arrayWithArray:temp];
	} else {
		tasks = @[];
	}
	INTaskList *taskList = [[INTaskList alloc] initWithTitle:speakableText tasks:tasks groupName:nil
									   createdDateComponents:nil modifiedDateComponents:nil
												  identifier:identifier];

	return taskList;
}


@end
