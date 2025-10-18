//
//  TaskAttributeIntentHandler.m
//  Quick List
//
//  Created by olive on 24/06/18.
//

#import "TaskAttributeIntentHandler.h"
#import "ListManager.h"
#import "DataModelImports.h"
#import "NSDate+Util.h"
#import "ExtensionUtil.h"

@interface TaskAttributeIntentHandler()

@end

//-----------------------------------------------

@implementation TaskAttributeIntentHandler

#pragma mark - Protocol Implementation
- (void)handleSetTaskAttribute:(INSetTaskAttributeIntent *)intent
					completion:(void (^)(INSetTaskAttributeIntentResponse *response))completion {
	/*
	 In your implementation of this method, update the task based on the information in the intent parameter, create a response object with the relevant details, and call the provided completion handler.
	 */
	NSLog(@"handleSetTaskAttribute ... name = %@", intent.targetTask.title.spokenPhrase);
	NSString *name = intent.targetTask.title.spokenPhrase.capitalizedString;
	BOOL flag = (intent.status == INTaskStatusCompleted);
	NSDate *reminderDate = nil;
	if(intent.temporalEventTrigger.dateComponentsRange.startDateComponents) {
		reminderDate = [[NSCalendar currentCalendar]
						dateFromComponents:intent.temporalEventTrigger.dateComponentsRange.startDateComponents];
		NSLog(@"handleSetTaskAttribute ... reminderDate = %@", reminderDate);
	}

	[[ListManager sharedManager] updateItemWithUUIDString:intent.targetTask.identifier name:name reminder:reminderDate completionStatus:flag completion:^(BOOL success, NSError *error, id obj) {
		INSetTaskAttributeIntentResponse *response = nil;
		if(error) {
			NSLog(@"updateItemWithUUIDString ... error = %@", error.localizedDescription);
			response = [[INSetTaskAttributeIntentResponse alloc] initWithCode:INSetTaskAttributeIntentResponseCodeFailure userActivity:nil];
		} else {
			response = [[INSetTaskAttributeIntentResponse alloc] initWithCode:INSetTaskAttributeIntentResponseCodeSuccess userActivity:nil];
			response.modifiedTask = [[INTask alloc] initWithTitle:intent.targetTask.title status:intent.status taskType:intent.targetTask.taskType spatialEventTrigger:intent.targetTask.spatialEventTrigger temporalEventTrigger:intent.temporalEventTrigger createdDateComponents:intent.targetTask.createdDateComponents modifiedDateComponents:intent.targetTask.modifiedDateComponents identifier:intent.targetTask.identifier];
			NSLog(@"updateItemWithUUIDString ... success");
		}
		completion(response);
	}];
	
}


- (void)resolveTargetTaskForSetTaskAttribute:(INSetTaskAttributeIntent *)intent
							  withCompletion:(void (^)(INTaskResolutionResult *resolutionResult))completion {
	/*
	 Called when it is time for you to resolve which task the user wants to modify.

	 Use the intent object to obtain information about the task that the user wants to modify. Use the information in the INTask object to look up the corresponding task information in your app's data structures. Return a resolution that includes as much information about the task as you have available.
	 */
	NSLog(@"resolveTargetTaskForSetTaskAttribute ...");
	__block INTaskResolutionResult *result = nil;

	if(intent.targetTask.identifier) {
		NSManagedObjectID *itemObjId = [[ListManager sharedManager] fetchItemWithIdentifier:intent.targetTask.identifier];
		if(itemObjId) {
			//success
			INTask *intentTask = [ExtensionUtil intentTaskForItem:itemObjId];
			result = [INTaskResolutionResult successWithResolvedTask:intentTask];
			NSLog(@"successWithResolvedTask:intent.targetTask %@...", intent.targetTask.identifier);
		} else {
			NSLog(@"resolveTargetTaskForSetTaskAttribute: Programming Error ...");
		}
	} else if(intent.targetTask.title) {
		NSString *taskName = intent.targetTask.title.spokenPhrase.capitalizedString;
		NSLog(@"taskName = %@", taskName);
		[[ListManager sharedManager] fetchItemsWithName:taskName exactMatch:NO completion:^(BOOL success, NSError *error, id obj) {
			if(success) {
				NSArray *itemObjIds = obj;
				if(itemObjIds.count == 0) {
					//needs value
					result = [INTaskResolutionResult needsValue];
					NSLog(@"[INTaskResolutionResult needsValue]... items.count==0");
				} else if(itemObjIds.count == 1) {
					//success
					INTask *task = [ExtensionUtil intentTaskForItem:itemObjIds.firstObject];
					result = [INTaskResolutionResult successWithResolvedTask:task];
					NSLog(@"successWithResolvedTask %@...", task.title.spokenPhrase);
				} else {
					//disambiguation
					NSMutableArray *temp = [NSMutableArray array];
					for(NSManagedObjectID *objId in itemObjIds) {
						INTask *task = [ExtensionUtil intentTaskForItem:objId];
						[temp addObject:task];
					}
					result = [INTaskResolutionResult disambiguationWithTasksToDisambiguate:[NSArray arrayWithArray:temp]];
					NSLog(@"disambiguationWithTasksToDisambiguate %@...", temp);
				}
			} else {
				result = [INTaskResolutionResult needsValue];
			}
		}];
	} else {
		//needs value
		result = [INTaskResolutionResult needsValue];
		NSLog(@"[INTaskResolutionResult needsValue] ...");
	}
	completion(result);
}


- (void)resolveStatusForSetTaskAttribute:(INSetTaskAttributeIntent *)intent
						  withCompletion:(void (^)(INTaskStatusResolutionResult *resolutionResult))completion {
	NSLog(@"resolveStatusForSetTaskAttribute...");
	/*
	 In most cases, you return a successful resolution with the requested status. In the event that you cannot change the status to the requested value, return a successful result from this method and use your confirmation method to report the failure.
	 */
	INTaskStatusResolutionResult *result = nil;
	if(intent.targetTask.status == INTaskStatusCompleted) {
		if(intent.status == INTaskStatusCompleted) {
			NSLog(@"INTaskStatusCompleted  --> INTaskStatusCompleted...");
			result = [INTaskStatusResolutionResult notRequired];
		} else {
			result = [INTaskStatusResolutionResult confirmationRequiredWithTaskStatusToConfirm:INTaskStatusNotCompleted];
			NSLog(@"INTaskStatusCompleted  --> INTaskStatusNotCompleted...");
		}
	} else if(intent.targetTask.status == INTaskStatusNotCompleted) {
		if(intent.status == INTaskStatusCompleted) {
			result = [INTaskStatusResolutionResult successWithResolvedTaskStatus:INTaskStatusCompleted];
			NSLog(@"INTaskStatusNotCompleted  --> INTaskStatusCompleted...");
		} else {
			result = [INTaskStatusResolutionResult notRequired];
			NSLog(@"INTaskStatusNotCompleted  --> INTaskStatusNotCompleted...");
		}
	}
	completion(result);
}


- (void)resolveSpatialEventTriggerForSetTaskAttribute:(INSetTaskAttributeIntent *)intent
									   withCompletion:(void (^)(INSpatialEventTriggerResolutionResult *resolutionResult))completion {
	NSLog(@"resolveSpatialEventTriggerForSetTaskAttribute... %@", intent.spatialEventTrigger);
	completion([INSpatialEventTriggerResolutionResult notRequired]);
}


- (void)resolveTemporalEventTriggerForSetTaskAttribute:(INSetTaskAttributeIntent *)intent
										withCompletion:(void (^)(INTemporalEventTriggerResolutionResult *resolutionResult))completion {
	INTemporalEventTriggerResolutionResult *result = nil;
	if(intent.temporalEventTrigger) {
		result = [INTemporalEventTriggerResolutionResult successWithResolvedTemporalEventTrigger:intent.temporalEventTrigger];
	} else {
		result = [INTemporalEventTriggerResolutionResult notRequired];
	}
	completion(result);
}


@end
