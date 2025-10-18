//
//  CreateTaskIntentHandler.m
//  Quick List
//
//  Created by olive on 24/06/18.
//

#import "CreateTaskIntentHandler.h"
#import "ListManager.h"
#import "DataModelImports.h"
#import "NSDate+Util.h"
#import "ExtensionUtil.h"

@interface CreateTaskIntentHandler()

@end

//-----------------------------------------------

@implementation CreateTaskIntentHandler

#pragma mark - Protocol Implementation
- (void)handleAddTasks:(INAddTasksIntent *)intent completion:(void (^)(INAddTasksIntentResponse *response))completion {
	//handle the intent, perform the task, return the response as a parameter in the completion block
	NSLog(@"handleAddTasks... taskTitles = %@", intent.taskTitles);
	NSLog(@"handleAddTasks... targetList = %@", intent.targetTaskList.title);

	NSArray *itemNames = nil;
	if(intent.taskTitles.count > 0) {
		//ignore duplicate names for task titles
		NSMutableArray *temp = [NSMutableArray arrayWithCapacity:intent.taskTitles.count];
		for(INSpeakableString *speakableText in intent.taskTitles) {
			if(![temp containsObject:speakableText.spokenPhrase.capitalizedString]) {
				[temp addObject:speakableText.spokenPhrase.capitalizedString];
			}
		}
		//ignore task titles that fail validation criteria
		for(NSUInteger i=0; i<temp.count; i++) {
			NSString *text = temp[i];
			if(![[ListManager sharedManager] isValidNameForItem:text]) {
				[temp removeObject:text];
			}
		}
		itemNames = [NSArray arrayWithArray:temp];
	}

	__block INAddTasksIntentResponse *response = nil;
	if(intent.targetTaskList.identifier) {
		NSDate *date = nil;
		if(intent.temporalEventTrigger.dateComponentsRange.startDateComponents) {
			date = [[NSCalendar currentCalendar]
					dateFromComponents:intent.temporalEventTrigger.dateComponentsRange.startDateComponents];
		}
		[[ListManager sharedManager]
		 addItems:itemNames toListWithUUIDString:intent.targetTaskList.identifier reminderDate:date
		 completion:^(BOOL success, NSError *error, id obj) {
			 if(success) {
				 NSLog(@"handleAddTasks ... completed");
				 response = [[INAddTasksIntentResponse alloc] initWithCode:INAddTasksIntentResponseCodeSuccess userActivity:nil];
				 NSMutableArray *temp = [NSMutableArray array];
				 for(NSString *name in itemNames) {
					 INSpeakableString *speakableName = [[INSpeakableString alloc] initWithSpokenPhrase:name];
					 INTask *task = [[INTask alloc] initWithTitle:speakableName status:INTaskStatusNotCompleted taskType:INTaskTypeCompletable spatialEventTrigger:nil temporalEventTrigger:nil createdDateComponents:nil modifiedDateComponents:nil identifier:name];
					 [temp addObject:task];
				 }
				 response.addedTasks = [NSArray arrayWithArray:temp];
				 NSLog(@"sending INAddTasksIntentResponseCodeSuccess ...");
			 } else {
				 response = [[INAddTasksIntentResponse alloc] initWithCode:INAddTasksIntentResponseCodeFailure userActivity:nil];
				 NSLog(@"sending INCreateTaskListIntentResponseCodeFailure ... %@", error.localizedDescription);
			 }
			 completion(response);
		 }];
	} else {
		[[ListManager sharedManager] createListWithName:intent.targetTaskList.title.spokenPhrase.capitalizedString iconIndex:0 items:itemNames completion:^(BOOL success, NSError *error, id obj) {
			INAddTasksIntentResponse *response = nil;
			if(success) {
				NSLog(@"createListWithName ... completed");
				response = [[INAddTasksIntentResponse alloc] initWithCode:INAddTasksIntentResponseCodeSuccess
															 userActivity:nil];
				NSMutableArray *temp = [NSMutableArray array];
				for(NSString *name in itemNames) {
					INSpeakableString *speakableName = [[INSpeakableString alloc] initWithSpokenPhrase:name];
					INTask *task = [[INTask alloc] initWithTitle:speakableName status:INTaskStatusNotCompleted taskType:INTaskTypeCompletable spatialEventTrigger:nil temporalEventTrigger:nil createdDateComponents:nil modifiedDateComponents:nil identifier:name];
					[temp addObject:task];
				}
				response.addedTasks = [NSArray arrayWithArray:temp];
				NSLog(@"sending INAddTasksIntentResponseCodeSuccess ...");
			} else {
				response = [[INAddTasksIntentResponse alloc] initWithCode:INAddTasksIntentResponseCodeFailure
															 userActivity:nil];
				NSLog(@"sending INAddTasksIntentResponseCodeFailure ... %@", error.localizedDescription);
			}
			completion(response);
		}];
	}
}


//- (void)confirmAddTasks:(INAddTasksIntent *)intent
//			 completion:(void (^)(INAddTasksIntentResponse *response))completion {
//
//}


- (void)resolveTargetTaskListForAddTasks:(INAddTasksIntent *)intent
						  withCompletion:(void (^)(INTaskListResolutionResult *resolutionResult))completion {
	NSLog(@"resolveTargetTaskListForAddTasks... targetList = %@", intent.targetTaskList.title);
	NSLog(@"resolveTargetTaskListForAddTasks... targetList Identifier = %@", intent.targetTaskList.identifier);

	if(intent.targetTaskList.identifier) {
		completion([INTaskListResolutionResult successWithResolvedTaskList:intent.targetTaskList]);
	} else if(intent.targetTaskList.title) {
		NSString *title = intent.targetTaskList.title.spokenPhrase.capitalizedString;
		[[ListManager sharedManager] findListsWithName:title exactMatch:YES completion:^(BOOL success, NSError *error, id obj) {
			INTaskListResolutionResult *result = nil;
			if(error) {
				//even if error in finding lists, send as success. While creating tasks, if this error re-occurs, failure  response shall be sent
				result = [INTaskListResolutionResult successWithResolvedTaskList:intent.targetTaskList];
			} else {
				NSArray<NSManagedObjectID*> *listObjIds = obj;
				if(listObjIds.count == 0) {
					//if no list found, send as success. New list with the name shall be created in handleAddTasks
					result = [INTaskListResolutionResult successWithResolvedTaskList:intent.targetTaskList];
				} else if(listObjIds.count == 1) {
					INTaskList *taskList = [ExtensionUtil intentTaskListForListWithObjId:listObjIds.firstObject];
					result = [INTaskListResolutionResult successWithResolvedTaskList:taskList];
				} else {
					NSMutableArray *temp = [NSMutableArray array];
					for(NSManagedObjectID *objId in listObjIds) {
						INTaskList *taskList = [ExtensionUtil intentTaskListForListWithObjId:objId];
						[temp addObject:taskList];
					}
					NSArray *taskLists = [NSArray arrayWithArray:temp];
					result = [INTaskListResolutionResult disambiguationWithTaskListsToDisambiguate:taskLists];
				}
			}
			completion(result);
		}];
	} else {
		completion([INTaskListResolutionResult needsValue]);
	}
}


- (void)resolveTaskTitlesForAddTasks:(INAddTasksIntent *)intent
					  withCompletion:(void (^)(NSArray<INSpeakableStringResolutionResult *> *resolutionResults))completion {
	NSMutableArray<INSpeakableStringResolutionResult *> *results = [NSMutableArray array];

	if(intent.taskTitles.count == 0) {
		INSpeakableStringResolutionResult *result = [INSpeakableStringResolutionResult needsValue];
		NSLog(@"resolveTaskTitlesForAddTasks ... needsValue");
		[results addObject:result];
	} else {
		for(INSpeakableString *title in intent.taskTitles) {
			INSpeakableStringResolutionResult *result = nil;
			NSString *proposedListTitle = title.spokenPhrase.capitalizedString;
			if(proposedListTitle) {
				INSpeakableString *resolvedText = [[INSpeakableString alloc] initWithSpokenPhrase:proposedListTitle];
				result = [INSpeakableStringResolutionResult successWithResolvedString:resolvedText];
			} else {
				result = [INSpeakableStringResolutionResult needsValue];
			}
			[results addObject:result];
		}
		NSLog(@"resolveTaskTitlesForAddTasks ... %@", results);
	}
	completion(results);
}


- (void)resolveSpatialEventTriggerForAddTasks:(INAddTasksIntent *)intent
							   withCompletion:(void (^)(INSpatialEventTriggerResolutionResult *resolutionResult))completion {
	NSLog(@"resolveSpatialEventTriggerForAddTasks...");
	completion([INSpatialEventTriggerResolutionResult notRequired]);
}


- (void)resolveTemporalEventTriggerForAddTasks:(INAddTasksIntent *)intent
								withCompletion:(void (^)(INTemporalEventTriggerResolutionResult *resolutionResult))completion {
	INTemporalEventTriggerResolutionResult *result = nil;
	NSLog(@"intent.temporalEventTrigger = %@", intent.temporalEventTrigger.dateComponentsRange);
	if(intent.temporalEventTrigger) {
		NSLog(@"intent.temporalEventTrigger = %@", intent.temporalEventTrigger.dateComponentsRange);
		if(intent.temporalEventTrigger.dateComponentsRange.recurrenceRule) {
			//recurrence rules are not supported in the app
			result = [INTemporalEventTriggerResolutionResult unsupported];
		} else {
			NSDateComponents *components = intent.temporalEventTrigger.dateComponentsRange.startDateComponents;
			NSDate *startDate = [[NSCalendar currentCalendar] dateFromComponents:components];
			if([startDate compare:[NSDate date]] != NSOrderedDescending) {
				result = [INTemporalEventTriggerResolutionResult unsupported];
			} else {
				result = [INTemporalEventTriggerResolutionResult successWithResolvedTemporalEventTrigger:intent.temporalEventTrigger];
			}
		}
		result = [INTemporalEventTriggerResolutionResult successWithResolvedTemporalEventTrigger:intent.temporalEventTrigger];
	} else {
		result = [INTemporalEventTriggerResolutionResult notRequired];
	}
	completion(result);
}


@end
