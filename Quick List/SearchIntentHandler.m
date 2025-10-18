//
//  SearchIntentHandler.m
//  Quick List
//
//  Created by olive on 25/06/18.
//

#import "SearchIntentHandler.h"
#import "ListManager.h"
#import "DataModelImports.h"
#import "NSDate+Util.h"
#import "ExtensionUtil.h"

@interface SearchIntentHandler()

@end

//-----------------------------------------------

@implementation SearchIntentHandler

#pragma mark - Protocol Implementation

- (void)handleSearchForNotebookItems:(INSearchForNotebookItemsIntent *)intent
						  completion:(void (^)(INSearchForNotebookItemsIntentResponse *response))completion {
	NSLog(@"handleSearchForNotebookItems...");

	__block INSearchForNotebookItemsIntentResponse *response = nil;
	NSString *title = intent.title.spokenPhrase;
	if(intent.title.spokenPhrase) {
		if(intent.itemType == INNotebookItemTypeTaskList) {
			[[ListManager sharedManager] findListsWithName:title exactMatch:NO completion:^(BOOL success, NSError *error, id obj) {
				if(error) {
					response = [[INSearchForNotebookItemsIntentResponse alloc] initWithCode:INSearchForNotebookItemsIntentResponseCodeFailure userActivity:nil];
				} else {
					//task lists found
					NSMutableArray *tempLists = [NSMutableArray array];
					NSArray *listObjIds = obj;
					for(NSManagedObjectID *objId in listObjIds) {
						INTaskList *intentTaskList = [ExtensionUtil intentTaskListForListWithObjId:objId];
						[tempLists addObject:intentTaskList];
					}
					response = [[INSearchForNotebookItemsIntentResponse alloc] initWithCode:INSearchForNotebookItemsIntentResponseCodeSuccess userActivity:nil];
					response.taskLists = [NSArray arrayWithArray:tempLists];
				}
				completion(response);
			}];
		} else if(intent.itemType == INNotebookItemTypeTask) {
			[[ListManager sharedManager] fetchItemsWithName:title exactMatch:NO completion:^(BOOL success, NSError *error, id obj) {
				NSArray *itemObjIds = obj;
				if(!error) {
					response = [[INSearchForNotebookItemsIntentResponse alloc] initWithCode:INSearchForNotebookItemsIntentResponseCodeSuccess userActivity:nil];
					//tasks found
					NSMutableArray *tempItems = [NSMutableArray array];
					for(NSManagedObjectID *objId in itemObjIds) {
						INTask *task = [ExtensionUtil intentTaskForItem:objId];
						[tempItems addObject:task];
					}
					response.tasks = [NSArray arrayWithArray:tempItems];
				} else {
					response = [[INSearchForNotebookItemsIntentResponse alloc] initWithCode:INSearchForNotebookItemsIntentResponseCodeFailure userActivity:nil];
				}
				completion(response);
			}];
		} else {
			response = [[INSearchForNotebookItemsIntentResponse alloc] initWithCode:INSearchForNotebookItemsIntentResponseCodeFailure userActivity:nil];
		}
		completion(response);
	} else {
		INSearchForNotebookItemsIntentResponse *response = nil;
		NSError *error = nil;
		NSArray <NSManagedObjectID*> *listObjIds = [[ListManager sharedManager] fetchAllLists:&error];
		if(error) {
			response = [[INSearchForNotebookItemsIntentResponse alloc] initWithCode:INSearchForNotebookItemsIntentResponseCodeFailure userActivity:nil];
		} else {
			//task lists found
			NSMutableArray *tempLists = [NSMutableArray array];
			for(NSManagedObjectID *objId in listObjIds) {
				INTaskList *intentTaskList = [ExtensionUtil intentTaskListForListWithObjId:objId];
				[tempLists addObject:intentTaskList];
			}
			response = [[INSearchForNotebookItemsIntentResponse alloc] initWithCode:INSearchForNotebookItemsIntentResponseCodeSuccess userActivity:nil];
			response.taskLists = [NSArray arrayWithArray:tempLists];
		}
		completion(response);
	}
}


- (void)resolveItemTypeForSearchForNotebookItems:(INSearchForNotebookItemsIntent *)intent
								  withCompletion:(void (^)(INNotebookItemTypeResolutionResult *resolutionResult))completion {
	INNotebookItemTypeResolutionResult *result = nil;
	if((intent.itemType == INNotebookItemTypeTaskList)||(intent.itemType == INNotebookItemTypeTask)) {
		NSLog(@"INNotebookItemTypeTaskList/INNotebookItemTypeTask ... ");
		result = [INNotebookItemTypeResolutionResult successWithResolvedNotebookItemType:intent.itemType];
	} else {
		NSLog(@"INNotebookItemTypeResolutionResult unsupported ... ");
		result = [INNotebookItemTypeResolutionResult unsupported];
	}
	completion(result);
}


- (void)resolveTitleForSearchForNotebookItems:(INSearchForNotebookItemsIntent *)intent
							   withCompletion:(void (^)(INSpeakableStringResolutionResult *resolutionResult))completion {
	NSLog(@"resolveTitleForSearchForNotebookItems ... %@", intent.title.spokenPhrase);
	INSpeakableStringResolutionResult *result = nil;
	if(intent.title.spokenPhrase.length >= 3) { //need atleast 3 chars to search lists and items
		result = [INSpeakableStringResolutionResult successWithResolvedString:intent.title];
		NSLog(@"INSpeakableStringResolutionResult successWithResolvedString...");
	} else {
		result = [INSpeakableStringResolutionResult notRequired];
		NSLog(@"INSpeakableStringResolutionResult notRequired...");
	}
	completion(result);
}


- (void)resolveContentForSearchForNotebookItems:(INSearchForNotebookItemsIntent *)intent
								 withCompletion:(void (^)(INStringResolutionResult *resolutionResult))completion {
	NSLog(@"INStringResolutionResult notRequired");
	completion([INStringResolutionResult notRequired]);
}


- (void)resolveStatusForSearchForNotebookItems:(INSearchForNotebookItemsIntent *)intent
								withCompletion:(void (^)(INTaskStatusResolutionResult *resolutionResult))completion {
	NSLog(@"[INTaskStatusResolutionResult notRequired]");
	completion([INTaskStatusResolutionResult notRequired]);
}


- (void)resolveDateSearchTypeForSearchForNotebookItems:(INSearchForNotebookItemsIntent *)intent
										withCompletion:(void (^)(INDateSearchTypeResolutionResult *resolutionResult))completion {
	INDateSearchTypeResolutionResult *result = nil;
	if(intent.dateSearchType == INDateSearchTypeByDueDate) {
		result = [INDateSearchTypeResolutionResult successWithResolvedDateSearchType:INDateSearchTypeByDueDate];
		NSLog(@"[successWithResolvedDateSearchType:INDateSearchTypeByDueDate]");
	} else if(intent.dateSearchType == INDateSearchTypeUnknown) {
		result = [INDateSearchTypeResolutionResult notRequired];
		NSLog(@"[INDateSearchTypeResolutionResult notRequired]");
	} else {
		result = [INDateSearchTypeResolutionResult unsupported];
		NSLog(@"[INDateSearchTypeResolutionResult unsupported]");
	}

	completion(result);
}


- (void)resolveDateTimeForSearchForNotebookItems:(INSearchForNotebookItemsIntent *)intent
								  withCompletion:(void (^)(INDateComponentsRangeResolutionResult *resolutionResult))completion {
	INDateComponentsRangeResolutionResult *result = nil;
	if(intent.dateSearchType == INDateSearchTypeUnknown) {
		result = [INDateComponentsRangeResolutionResult notRequired];
		NSLog(@"[INDateComponentsRangeResolutionResult notRequired]");
	} else if(intent.dateSearchType == INDateSearchTypeByDueDate) {
		NSLog(@"[INDateComponentsRangeResolutionResult successWithResolvedDateComponentsRange]");
		result = [INDateComponentsRangeResolutionResult successWithResolvedDateComponentsRange:intent.dateTime];
	} else {
		NSLog(@"[INDateComponentsRangeResolutionResult unsupported]");
		result = [INDateComponentsRangeResolutionResult unsupported];
	}
	completion(result);
}


- (void)resolveLocationForSearchForNotebookItems:(INSearchForNotebookItemsIntent *)intent
								  withCompletion:(void (^)(INPlacemarkResolutionResult *resolutionResult))completion {
	INPlacemarkResolutionResult *result = [INPlacemarkResolutionResult notRequired];
	NSLog(@"[INPlacemarkResolutionResult notRequired...]");
	completion(result);
}


- (void)resolveLocationSearchTypeForSearchForNotebookItems:(INSearchForNotebookItemsIntent *)intent
											withCompletion:(void (^)(INLocationSearchTypeResolutionResult *resolutionResult))completion {
	INLocationSearchTypeResolutionResult *result = [INLocationSearchTypeResolutionResult notRequired];
	NSLog(@"[INLocationSearchTypeResolutionResult notRequired...]");
	completion(result);
}


@end
