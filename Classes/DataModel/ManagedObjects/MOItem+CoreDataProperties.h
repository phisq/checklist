//
//  MOItem+CoreDataProperties.h
//  List
//
//  Created by olive on 16/07/18.
//
//

#import "MOItem+CoreDataClass.h"


NS_ASSUME_NONNULL_BEGIN

@interface MOItem (CoreDataProperties)

+ (NSFetchRequest<MOItem *> *)fetchRequest;

@property (nonatomic) BOOL completed;
@property (nullable, nonatomic, copy) NSString *dateText;
@property (nullable, nonatomic, copy) NSString *name;
@property (nonatomic) int16_t orderIndex;
@property (nullable, nonatomic, copy) NSDate *reminderDate;
@property (nullable, nonatomic, copy) NSUUID *listUUID;

@end

NS_ASSUME_NONNULL_END
