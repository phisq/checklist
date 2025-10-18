//
//  CreateListIntentHandler.m
//  Quick List
//
//  Created by olive on 23/06/18.
//

#import "CreateListIntentHandler.h"
#import "ListManager.h"
#import "DataModelImports.h"
#import "ExtensionUtil.h"

@interface CreateListIntentHandler()

@end

//-----------------------------------------------

@implementation CreateListIntentHandler

#pragma mark - INCreateTaskListIntentHandling
- (void)confirmCreateTaskList:(INCreateTaskListIntent *)intent
				   completion:(void (^)(INCreateTaskListIntentResponse *response))completion {
	//Duplicates task names and invalid task names shall be omitted in "handleCreateTaskList" method
	[[ListManager sharedManager] validateNameForNewList:intent.title.spokenPhrase.capitalizedString completion:^(BOOL valid, NSString *message) {
		INCreateTaskListIntentResponse *response = nil;
		if(valid) {
			response = [[INCreateTaskListIntentResponse alloc] initWithCode:INCreateTaskListIntentResponseCodeSuccess
															   userActivity:nil];
		} else {
			response = [[INCreateTaskListIntentResponse alloc] initWithCode:INCreateTaskListIntentResponseCodeFailure
															   userActivity:nil];
		}
		completion(response);
	}];
}


- (void)handleCreateTaskList:(INCreateTaskListIntent *)intent
				  completion:(void (^)(INCreateTaskListIntentResponse *response))completion {
	//handle the intent, perform the task, return the response as a parameter in the completion block
	NSLog(@"handleCreateTaskList... intent.title.spokenPhrase = %@", intent.title.spokenPhrase);
	NSLog(@"handleCreateTaskList... intent.taskTitles = %@", intent.taskTitles);

	NSArray *itemNames = nil;
	if(intent.taskTitles.count > 0) {
		//ignore duplicate names for task titles
		NSMutableArray *temp = [NSMutableArray arrayWithCapacity:intent.taskTitles.count];
		for(INSpeakableString *speakableText in intent.taskTitles) {
			if(![temp containsObject:speakableText]) {
				[temp addObject:speakableText.spokenPhrase];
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
	[[ListManager sharedManager] createListWithName:intent.title.spokenPhrase iconIndex:0 items:itemNames completion:^(BOOL success, NSError *error, id obj) {
		INCreateTaskListIntentResponse *response = nil;
		if(success) {
			NSLog(@"createListWithName ... completed");
			response = [[INCreateTaskListIntentResponse alloc] initWithCode:INCreateTaskListIntentResponseCodeSuccess userActivity:nil];
			response.createdTaskList = [ExtensionUtil intentTaskListForListWithObjId:obj];
			NSLog(@"sending INCreateTaskListIntentResponseCodeSuccess ...");
		} else {
			response = [[INCreateTaskListIntentResponse alloc] initWithCode:INCreateTaskListIntentResponseCodeFailure userActivity:nil];
			NSLog(@"sending INCreateTaskListIntentResponseCodeFailure ... %@", error.localizedDescription);
		}
		completion(response);
	}];
}


- (void)resolveTitleForCreateTaskList:(INCreateTaskListIntent *)intent
					   withCompletion:(void (^)(INSpeakableStringResolutionResult *resolutionResult))completion {
	INSpeakableStringResolutionResult *resolutionResult = nil;

	if(intent.title.spokenPhrase) {
		NSLog(@"sending needsValue...");
		INSpeakableString *speakableText = [[INSpeakableString alloc]
											initWithSpokenPhrase:intent.title.spokenPhrase.capitalizedString];
		resolutionResult = [INSpeakableStringResolutionResult successWithResolvedString:speakableText];
	} else {
		resolutionResult = [INSpeakableStringResolutionResult needsValue];
	}
	completion(resolutionResult);
}


- (void)resolveTaskTitlesForCreateTaskList:(INCreateTaskListIntent *)intent
							withCompletion:(void (^)(NSArray<INSpeakableStringResolutionResult *> *resolutionResults))completion {
	NSLog(@"resolveTaskTitlesForCreateTaskList ... %@", intent.taskTitles);
	NSMutableArray<INSpeakableStringResolutionResult *> *results = [NSMutableArray array];
	if(intent.taskTitles.count == 0) {
		INSpeakableStringResolutionResult *result = [INSpeakableStringResolutionResult needsValue];
		NSLog(@"resolveTaskTitlesForCreateTaskList ... needsValue");
		[results addObject:result];
	} else {
		for(INSpeakableString *title in intent.taskTitles) {
			INSpeakableStringResolutionResult *result = nil;
			if(title.spokenPhrase) {
				INSpeakableString *resolvedText = [[INSpeakableString alloc]
												   initWithSpokenPhrase:title.spokenPhrase.capitalizedString];
				result = [INSpeakableStringResolutionResult successWithResolvedString:resolvedText];
			} else {
				result = [INSpeakableStringResolutionResult needsValue];
			}
			[results addObject:result];
		}
		NSLog(@"resolveTaskTitlesForCreateTaskList ... %@", results);
	}
	completion(results);
}


//- (void)resolveGroupNameForCreateTaskList:(INCreateTaskListIntent *)intent
//						   withCompletion:(void (^)(INSpeakableStringResolutionResult *resolutionResult))completion {
//
//}


@end
