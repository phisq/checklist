//
//  MODeletedRecord+Util.m
//  Easy List
//
//  Created by olive on 06/07/18.
//

#import "MODeletedRecord+Util.h"
#import "NSManagedObject+EntityName.h"
#import <CloudKit/CloudKit.h>
#import "MOList+CoreDataClass.h"

@implementation MODeletedRecord (Util)

+ (MODeletedRecord*)insertEntityWithAbstractItem:(MOAbstractItem*)abstractItem timestamp:(NSDate*)date context:(NSManagedObjectContext*)context {
	MODeletedRecord *record = [NSEntityDescription insertNewObjectForEntityForName:[self entityName] inManagedObjectContext:context];
	NSLog(@"abstractItem.uuid = %@", abstractItem.uuid);
	record.uuid = abstractItem.uuid;
	record.timestamp = date;
	record.shared = abstractItem.shared;
	record.archivedRecord = [NSData dataWithData:abstractItem.archivedRecord];

	return record;
}


- (CKRecordID*)cloudkitRecordID {
	__block NSData *data = nil;
	[self.managedObjectContext performBlockAndWait:^{
		data = self.archivedRecord;
	}];

	CKRecord *record = nil;
	if(data) {
		NSKeyedUnarchiver *unarchiver = [[NSKeyedUnarchiver alloc] initForReadingWithData:data];
		unarchiver.requiresSecureCoding = YES;
		record = [[CKRecord alloc] initWithCoder:unarchiver];
		[unarchiver finishDecoding];
	}

	return record.recordID;
}

@end
