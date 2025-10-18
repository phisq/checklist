//
//  QCListAction.m
//  QuickChecklist
//
//  Created by olive on 12/06/18.
//

#import "QCListAction.h"

@interface QCListAction() {
	
}

@property EntityType entity;
@property ListAction action;
@property NSUInteger row;
@property NSUInteger section;

@end
//-------------------------------------------------------------

@implementation QCListAction

#pragma Factory Initialisers
+(QCListAction*)insertListActionAtIndexPath:(NSIndexPath*)indexPath {
	return [[self alloc] initWithAction:Insert onEntity:EntityTypeList atIndexPath:indexPath];
}


+(QCListAction*)editListActionAtIndexPath:(NSIndexPath*)indexPath {
	return [[self alloc] initWithAction:Edit onEntity:EntityTypeList atIndexPath:indexPath];
}


+(QCListAction*)insertItemActionAtIndexPath:(NSIndexPath*)indexPath {
	return [[self alloc] initWithAction:Insert onEntity:EntityTypeItem atIndexPath:indexPath];
}


+(QCListAction*)editItemActionAtIndexPath:(NSIndexPath*)indexPath {
	return [[self alloc] initWithAction:Edit onEntity:EntityTypeItem atIndexPath:indexPath];
}


#pragma mark - Init Method
- (instancetype)initWithAction:(ListAction)action onEntity:(EntityType)entity atIndexPath:(NSIndexPath*)indexPath {
	self = [super init];
	if (self) {
		self.action = action;
		self.entity = entity;
		self.row = indexPath.row;
		self.section = indexPath.section;
	}
	return self;
}


#pragma mark - Public Interface
- (BOOL)isInsertListAction {
	return (self.action == Insert) && (self.entity == EntityTypeList);
}


- (BOOL)isEditListAction {
	return (self.action == Edit) && (self.entity == EntityTypeList);
}


- (BOOL)isInsertItemAction {
	return (self.action == Insert) && (self.entity == EntityTypeItem);
}


- (BOOL)isEditItemAction {
	return (self.action == Edit) && (self.entity == EntityTypeItem);
}


@end
