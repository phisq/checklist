//
//  QuickListExtension.m
//  Quick List
//
//  Created by olive on 22/06/18.
//

#import "QuickListExtension.h"
#import "CreateListIntentHandler.h"
#import "CreateTaskIntentHandler.h"
#import "TaskAttributeIntentHandler.h"
#import "SearchIntentHandler.h"
#import "CoreDataManager.h"

// As an example, this class is set up to handle Message intents.
// You will want to replace this or add other intents as appropriate.
// The intents you wish to handle must be declared in the extension's Info.plist.

// You can test your example integration by saying things to Siri like:
// "Send a message using <myApp>"
// "<myApp> John saying hello"
// "Search for messages in <myApp>"

@interface QuickListExtension ()

@end
//-----------------------------------------------------------

@implementation QuickListExtension

#pragma mark - Overridden
- (id)handlerForIntent:(INIntent *)intent {
    // This is the default implementation. If you want different objects to handle different intents, you can override this and return the handler you want for that particular intent.

	CoreDataManager *sharedManager = [CoreDataManager sharedManager];
	[sharedManager performInitialSetup];

	id handler = nil;
	if([intent isKindOfClass:[INCreateTaskListIntent class]]) {
		handler = [[CreateListIntentHandler alloc] init];
	} else if([intent isKindOfClass:[INAddTasksIntent class]]) {
		handler = [[CreateTaskIntentHandler alloc] init];
	} else if([intent isKindOfClass:[INSetTaskAttributeIntent class]]) {
		handler = [[TaskAttributeIntentHandler alloc] init];
	} else if([intent isKindOfClass:[INSearchForNotebookItemsIntent class]]) {
		handler = [[SearchIntentHandler alloc] init];
	} else {
		handler = self;
	}

    return handler;
}

@end
