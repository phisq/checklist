//
//  UpdateSharesOperation.m
//  Easy List
//
//  Created by olive on 12/07/18.
//

#import "UpdateSharesOperation.h"
#import <CloudKit/CloudKit.h>
#import <CoreData/CoreData.h>
#import "DataModelImports.h"
#import "CloudConstants.h"
#import "UserNotificationsManager.h"

@interface UpdateSharesOperation()

@property (nonatomic, strong) NSError *operationError;
@property (nonatomic, strong) NSManagedObjectContext *context;

@end
//--------------------------------------------------------

@implementation UpdateSharesOperation

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context {
	self = [super init];
	if (self) {
		self.context = context;
	}
	return self;
}


- (void)main {
	__weak UpdateSharesOperation *weakSelf = self;
	[self.context performBlock:^{
		NSFetchRequest *request = [MOList fetchRequest];
		NSError *error = nil;
		NSArray *allLists = [request execute:&error];
		if(error) {
			weakSelf.operationError = error;
			[weakSelf finishOperation];
		} else {
			//update shares that were added/modified in the cloud
			CKRecord *listRecord = nil;
			for(MOList *list in allLists) {
				listRecord = [list cloudkitRecord];
				CKReference *shareRef = listRecord.share;
				if(shareRef.recordID) {
					__block CKShare *matchingShare = nil;
					[self.sharesToUpdate enumerateObjectsUsingBlock:^(CKShare * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
						if([obj.recordID isEqual:shareRef.recordID]) {
							matchingShare = obj;
							*stop = YES;
						}
					}];
					if(matchingShare) {
						[list updateWithValuesFromShare:matchingShare];
					}
				}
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
