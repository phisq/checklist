//
//  MOList+Util.h
//  Easy List
//
//  Created by olive on 05/07/18.
//

#import "MOList+CoreDataClass.h"

@class CKRecord, CKRecordZoneID, CKShare;

@interface MOList (Util)

+(MOList*)insertEntityWithName:(NSString*)name iconIndex:(NSInteger)index orderIndex:(NSInteger)orderIndex  context:(NSManagedObjectContext*)context;
+(MOList*)insertEntityForRecord:(CKRecord*)record context:(NSManagedObjectContext*)context;

- (CKRecord*)cloudkitRecord;
- (void)updateWithValuesFromRecord:(CKRecord*)record;
- (void)updateWithValuesFromShare:(CKShare*)share;
- (CKRecordZoneID*)recordZoneID;

@end
