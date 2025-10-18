//
//  MODeletedRecord+CoreDataProperties.h
//  Easy List
//
//  Created by olive on 17/08/18.
//
//

#import "MODeletedRecord+CoreDataClass.h"


NS_ASSUME_NONNULL_BEGIN

@interface MODeletedRecord (CoreDataProperties)

+ (NSFetchRequest<MODeletedRecord *> *)fetchRequest;

@property (nullable, nonatomic, copy) NSDate *timestamp;
@property (nullable, nonatomic, copy) NSUUID *uuid;
@property (nonatomic) BOOL shared;
@property (nullable, nonatomic, retain) NSObject *attribute;
@property (nullable, nonatomic, retain) NSData *archivedRecord;

@end

NS_ASSUME_NONNULL_END
