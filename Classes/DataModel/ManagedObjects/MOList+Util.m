//
//  MOList+Util.m
//  Easy List
//
//  Created by olive on 05/07/18.
//
#import "MOList+Util.h"
#import "NSManagedObject+EntityName.h"
#import <CloudKit/CloudKit.h>
#import "CloudConstants.h"
#import "CloudManager.h"

@implementation MOList (Util)

#pragma mark - Entity Action Methods
+(MOList*)insertEntityWithName:(NSString*)name iconIndex:(NSInteger)index orderIndex:(NSInteger)orderIndex
					   context:(NSManagedObjectContext*)context {
	MOList *list = [NSEntityDescription insertNewObjectForEntityForName:[self entityName] inManagedObjectContext:context];
	list.name = name;
	list.iconIndex = index;
	list.orderIndex = orderIndex;
	NSUUID *uuid = [NSUUID UUID];
	NSLog(@"uuid.UUIDString = %@", uuid.UUIDString);
	list.uuid = uuid;
	return list;
}


+(MOList*)insertEntityForRecord:(CKRecord*)record context:(NSManagedObjectContext*)context {
	MOList *list = [NSEntityDescription insertNewObjectForEntityForName:[self entityName] inManagedObjectContext:context];
	list.archivedRecord = [list encodedSystemFieldsOfRecord:record];

	list.name = [record objectForKey:@"name"];
	NSNumber *iconIndexNumber = [record valueForKey:@"iconIndex"];
	list.iconIndex = iconIndexNumber.integerValue;
	NSNumber *orderIndexNumber = [record valueForKey:@"orderIndex"];
	list.orderIndex = orderIndexNumber.integerValue;
	list.uuid = [[NSUUID alloc] initWithUUIDString:record.recordID.recordName];

	return list;
}


- (void)updateWithValuesFromShare:(CKShare*)share {
	self.shared = YES; //IMPORTANT NOTE: In current implementation, shares are fetched only from the shared database, which means all shares instances are shares from other owners, not the current user. Hence, setting list.shared to YES in this method.

	CKUserIdentity *ownerIdentity = share.owner.userIdentity;
	if(ownerIdentity.nameComponents) {
		NSMutableString *name = [[NSMutableString alloc] init];
		if(ownerIdentity.nameComponents.namePrefix) {
			[name appendFormat:@"%@", ownerIdentity.nameComponents.namePrefix];
		}
		if(ownerIdentity.nameComponents.givenName) {
			[name appendFormat:@"%@", ownerIdentity.nameComponents.givenName];
		}
		if(ownerIdentity.nameComponents.middleName) {
			[name appendFormat:@" %@", ownerIdentity.nameComponents.middleName];
		}
		if(ownerIdentity.nameComponents.familyName) {
			[name appendFormat:@" %@", ownerIdentity.nameComponents.familyName];
		}
		if(ownerIdentity.nameComponents.nameSuffix) {
			[name appendFormat:@" %@", ownerIdentity.nameComponents.nameSuffix];
		}
		self.shareOwnerName = [NSString stringWithString:name];
	}
	self.sharePermission = share.currentUserParticipant.permission;
}


- (void)updateWithValuesFromRecord:(CKRecord*)record {
	self.archivedRecord = [self encodedSystemFieldsOfRecord:record];

	if([record.allKeys containsObject:@"name"]) {
		self.name = [record valueForKey:@"name"];
	}
	if([record.allKeys containsObject:@"iconIndex"]) {
		NSNumber *iconIndexNumber = [record valueForKey:@"iconIndex"];
		self.iconIndex = iconIndexNumber.integerValue;
	}
	if([record.allKeys containsObject:@"orderIndex"]) {
		NSNumber *orderIndexNumber = [record valueForKey:@"orderIndex"];
		self.orderIndex = orderIndexNumber.integerValue;
	}
	//value for shared is set to YES for shared lists, and not updated later
}


#pragma mark - Public Methods
- (CKRecord*)cloudkitRecord {
	__block CKRecord *record = nil;
	[self.managedObjectContext performBlockAndWait:^{
		if(self.archivedRecord) {
			record = [self decodedRecordFromSystemFieldsData:self.archivedRecord];
		} else {
			NSLog(@"self.uuid.UUIDString = %@", self.uuid.UUIDString);
			CKRecordID *recordID = [[CKRecordID alloc] initWithRecordName:self.uuid.UUIDString zoneID:[CloudManager sharedManager].listZoneID];
			record = [[CKRecord alloc] initWithRecordType:kRecordTypeList recordID:recordID];
		}
		[record setValue:self.name forKey:@"name"];
		[record setValue:[NSNumber numberWithInteger:self.iconIndex] forKey:@"iconIndex"];
		[record setValue:[NSNumber numberWithInteger:self.orderIndex] forKey:@"orderIndex"];
		[record setValue:[NSNumber numberWithBool:self.shared] forKey:@"sharedDB"];
	}];
	return record;
}


- (CKRecordZoneID*)recordZoneID {
	__block NSData *recordData = nil;
	[self.managedObjectContext performBlockAndWait:^{
		recordData = self.archivedRecord;
	}];
	if(recordData) {
		CKRecord *record = [self decodedRecordFromSystemFieldsData:recordData];
		return record.recordID.zoneID;
	} else {
		return [CloudManager sharedManager].listZoneID;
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


- (CKRecord*)decodedRecordFromSystemFieldsData:(NSData*)data {
	NSKeyedUnarchiver *unarchiver = [[NSKeyedUnarchiver alloc] initForReadingWithData:data];
	unarchiver.requiresSecureCoding = YES;
	CKRecord *record = [[CKRecord alloc] initWithCoder:unarchiver];
	[unarchiver finishDecoding];
	return record;
}

@end
