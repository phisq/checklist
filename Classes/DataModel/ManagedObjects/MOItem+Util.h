//
//  MOItem+Util.h
//  QuickChecklist
//
//  Created by olive on 20/06/18.
//

#import "MOItem+CoreDataClass.h"

@class CKRecord, CKRecordZoneID;

@interface MOItem (Util)

/**
 Call this method within the performBlock or performBlockAndWait method of the context that is being passed in this method's context patameter.

 @param name Name of the item entity.
 @param orderIndex The order index for the item.
 @param date Reminder date for the item, can be nil.
 @param listID The managed object ID of the list entity to which the item belongs.
 @param context Managed object context
 
 @return Inserts a new entity (MOItem) with the provided argments inside the context and returns the same.
 */
+ (MOItem*)insertEntityWithName:(NSString*)name orderIndex:(NSInteger)orderIndex reminder:(NSDate*)date listObjectID:(NSManagedObjectID*)listID context:(NSManagedObjectContext*)context;
+(MOItem*)insertEntityForRecord:(CKRecord*)record context:(NSManagedObjectContext*)context;
- (void)updateWithValuesFromRecord:(CKRecord*)record;

- (NSString*)reminderDateText;

- (CKRecord*)cloudkitRecord;
- (CKRecordZoneID*)recordZoneID;

@end
