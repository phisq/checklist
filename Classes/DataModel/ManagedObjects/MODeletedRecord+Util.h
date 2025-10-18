//
//  MODeletedRecord+Util.h
//  Easy List
//
//  Created by olive on 06/07/18.
//

#import "MODeletedRecord+CoreDataClass.h"

@class CKRecordID, CKRecordZoneID, MOAbstractItem;

@interface MODeletedRecord (Util)

+ (MODeletedRecord*)insertEntityWithAbstractItem:(MOAbstractItem*)abstractItem timestamp:(NSDate*)date context:(NSManagedObjectContext*)context;
- (CKRecordID*)cloudkitRecordID;

@end
