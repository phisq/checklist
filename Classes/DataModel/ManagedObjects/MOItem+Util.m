//
//  MOItem+Util.m
//  QuickChecklist
//
//  Created by olive on 20/06/18.
//

#import "MOItem+Util.h"
#import "MOList+Util.h"
#import "NSManagedObject+EntityName.h"
#import "MOList+CoreDataClass.h"
#import <CloudKit/CloudKit.h>
#import "CloudConstants.h"
#import "CloudManager.h"

@implementation MOItem (Util)

#pragma mark - Entity Action Methods

+ (MOItem*)insertEntityWithName:(NSString*)name orderIndex:(NSInteger)orderIndex reminder:(NSDate*)date listObjectID:(NSManagedObjectID*)listID context:(NSManagedObjectContext*)context {
	MOItem *item = [NSEntityDescription insertNewObjectForEntityForName:[self entityName] inManagedObjectContext:context];
	item.name = name;
	item.uuid = [NSUUID UUID];
	//item.completed defaults to NO
	if(date) {
		item.reminderDate = date;
	}
	item.orderIndex = orderIndex;
	MOList *list = [context objectWithID:listID];
	item.listUUID = list.uuid;
	[item updateValueForShared];
	return item;
}


+(MOItem*)insertEntityForRecord:(CKRecord*)record context:(NSManagedObjectContext*)context {
	MOItem *item = [NSEntityDescription insertNewObjectForEntityForName:[self entityName] inManagedObjectContext:context];
	item.archivedRecord = [item encodedSystemFieldsOfRecord:record];
	item.name = [record objectForKey:@"name"];

	NSNumber *flagNumber = [record valueForKey:@"completed"];
	item.completed = flagNumber.boolValue;

	NSNumber *orderIndexNumber = [record valueForKey:@"orderIndex"];
	item.orderIndex = orderIndexNumber.integerValue;

	item.reminderDate = [record valueForKey:@"reminder"];

	CKReference *listRef = [record valueForKey:@"list"];
	item.listUUID = [[NSUUID alloc] initWithUUIDString:listRef.recordID.recordName];
	item.uuid = [[NSUUID alloc] initWithUUIDString:record.recordID.recordName]; //@SDK Doc: For automatically created record IDs, the ID name string is based on a UUID and is therefore guaranteed to be unique.

	CloudManager *cloudManager  = [CloudManager sharedManager];
	item.shared = ![record.recordID.zoneID isEqual:cloudManager.listZoneID];
	if(item.shared) {
		NSLog(@"item: <%@> is shared...", item.name);
	} else {
		NSLog(@"item: <%@> is NOT shared...", item.name);
	}

	return item;
}


- (void)updateWithValuesFromRecord:(CKRecord*)record {
	self.archivedRecord = [self encodedSystemFieldsOfRecord:record];

	if([record.allKeys containsObject:@"name"]) {
		self.name = [record valueForKey:@"name"];
	}
	if([record.allKeys containsObject:@"completed"]) {
		NSNumber *number = [record valueForKey:@"completed"];
		self.completed = number.boolValue;
	}
	if([record.allKeys containsObject:@"orderIndex"]) {
		NSNumber *number = [record valueForKey:@"orderIndex"];
		self.orderIndex = number.integerValue;
	}
	if([record.allKeys containsObject:@"reminder"]) {
		self.reminderDate = [record valueForKey:@"reminder"];
	}

	//value of shared property will not change in update record actions

	//Important Note: In this version of the app, there is no functionality to move items between lists, so the list reference of an item will not change during the lifetime of the item. So we do not need to update the list reference here.
}


#pragma mark - Public Methods

- (CKRecord*)cloudkitRecord {
	__block CKRecord *record = nil;
	[self.managedObjectContext performBlockAndWait:^{
		if(self.archivedRecord) {
			record = [self decodedRecordFromArchive:self.archivedRecord];
		} else {
			CKRecordID *recordID = [[CKRecordID alloc] initWithRecordName:self.uuid.UUIDString zoneID:[self recordZoneID]];
			record = [[CKRecord alloc] initWithRecordType:kRecordTypeItem recordID:recordID];
		}
		[record setValue:self.name forKey:@"name"];
		[record setValue:[NSNumber numberWithInteger:self.orderIndex] forKey:@"orderIndex"];
		[record setValue:[NSNumber numberWithBool:self.completed] forKey:@"completed"];
		[record setValue:[NSNumber numberWithBool:self.shared] forKey:@"sharedDB"];
		[record setValue:self.reminderDate forKey:@"reminder"];
		
		/* Set list as aren't reference for sharing the hierarchy of list and its items. Also set list as a separate reference in the item, to enable deleting this item whenever the list itself is deleted (CKReferenceActionDeleteSelf). For parent the action cannot be CKReferenceActionDeleteSelf, it has to be CKReferenceActionNone */
		
		//parent reference (set list as parent)
		CKRecordID *listRecordID = [[CKRecordID alloc] initWithRecordName:self.listUUID.UUIDString zoneID:record.recordID.zoneID];
		CKReference *parent = [[CKReference alloc] initWithRecordID:listRecordID action:CKReferenceActionNone];
		[record setParent:parent];
		
		//		//list reference
		CKReference *listRef = [[CKReference alloc] initWithRecordID:listRecordID action:CKReferenceActionDeleteSelf];
		[record setValue:listRef forKey:@"list"];
		
	}];
	return record;
}


- (CKRecordZoneID*)recordZoneID {
	//this method must be called from the context's thread (use "performBlock")
	NSFetchRequest *request = [MOList fetchRequest];
	NSPredicate *predicate = [NSPredicate predicateWithFormat:@"uuid == %@", self.listUUID];
	[request setPredicate:predicate];
	NSArray *results = [self.managedObjectContext executeFetchRequest:request error:nil];
	if(results.count > 0) {
		MOList *parentList = results.firstObject;
		return parentList.recordZoneID;
	}
	return nil;
}


- (NSString*)reminderDateText {
	if(!self.reminderDate) {
		return nil;
	}
	
	NSMutableString *text = nil;
	NSCalendarUnit calendarUnit = NSCalendarUnitYear|NSCalendarUnitMonth|NSCalendarUnitDay;
	
	NSDate *today = [NSDate date];
	NSCalendar *calendar = [NSCalendar currentCalendar];
	
	int i = -2;
	BOOL isNearbyDay = NO;
	for(; i <= 2; i++) {
		NSDateComponents *compNewDay = [calendar components:calendarUnit fromDate:today];
		compNewDay.day += i;	//i-th day's components
		NSDateComponents *compDueDate = [calendar components:calendarUnit fromDate:self.reminderDate];
		
		if((compNewDay.year == compDueDate.year) &&
		   (compNewDay.month == compDueDate.month) &&
		   (compNewDay.day == compDueDate.day)) {
			isNearbyDay = YES;
			break;
		}
	}
	
	if(isNearbyDay) {
		switch(i) {
			case -2: {
				text = [NSMutableString stringWithString: NSLocalizedString(@"Day Before Yesterday", nil)];
				break;
			} case -1: {
				text = [NSMutableString stringWithString: NSLocalizedString(@"Yesterday", nil)];
				break;
			} case 0: {
				text = [NSMutableString stringWithString: NSLocalizedString(@"Today", nil)];
				break;
			} case 1: {
				text = [NSMutableString stringWithString: NSLocalizedString(@"Tomorrow", nil)];
				break;
			} case 2: {
				text = [NSMutableString stringWithString: NSLocalizedString(@"Day after tomorrow", nil)];
				break;
			}
		}
		
		NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
		[dateFormatter setDateFormat:@"hh:mm aaa"];
		[dateFormatter setLocale:[NSLocale currentLocale]];
		
		[text appendString: @"  "];	//whitespaces
		[text appendString:[dateFormatter stringFromDate: self.reminderDate]];
		
		return [NSString stringWithString:text];
	} else {
		NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
		[dateFormatter setDateFormat:@"dd MMM yyyy, hh:mm aaa"];
		[dateFormatter setLocale:[NSLocale currentLocale]];
		return [dateFormatter stringFromDate:self.reminderDate];
	}
}


#pragma mark - Private Methods
- (NSData*)encodedSystemFieldsOfRecord:(CKRecord*)record {
	NSMutableData *data = [NSMutableData data];
	NSKeyedArchiver *archiver = [[NSKeyedArchiver alloc] initForWritingWithMutableData:data];
	archiver.requiresSecureCoding = YES;
	[record encodeSystemFieldsWithCoder:archiver];
	[archiver finishEncoding];
	return [NSData dataWithData:data];
}


- (CKRecord*)decodedRecordFromArchive:(NSData*)data {
	NSKeyedUnarchiver *unarchiver = [[NSKeyedUnarchiver alloc] initForReadingWithData:data];
	unarchiver.requiresSecureCoding = YES;
	CKRecord *record = [[CKRecord alloc] initWithCoder:unarchiver];
	[unarchiver finishDecoding];
	return record;
}


- (void)updateValueForShared {
	//this method must be called from the context's thread (use "performBlock")
	NSFetchRequest *request = [MOList fetchRequest];
	NSPredicate *predicate = [NSPredicate predicateWithFormat:@"uuid == %@", self.listUUID];
	[request setPredicate:predicate];
	NSArray *results = [self.managedObjectContext executeFetchRequest:request error:nil];
	if(results.count > 0) {
		MOList *parentList = results.firstObject;
		self.shared = parentList.shared;
	}
}

@end
