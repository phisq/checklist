//
//  QCItemEditingCell.h
//  QuickChecklist
//
//  Created by olive on 09/06/18.
//

#import <UIKit/UIKit.h>

@class MOItem;
@protocol QCItemEditingCellDelegate;
@interface QCItemEditingCell : UITableViewCell

@property (weak, nonatomic) IBOutlet UITextField *textField;
@property (nonatomic, weak) id<QCItemEditingCellDelegate> delegate;

- (void)resetCell;
- (void)showItem:(MOItem*)item;

@end


@protocol QCItemEditingCellDelegate

@required
- (void)itemEditingCellDidCancel:(QCItemEditingCell*)cell;
- (void)itemEditingCellNeedsReload:(QCItemEditingCell*)cell;
- (void)itemEditingCell:(QCItemEditingCell*)cell didInputItemName:(NSString*)name withReminder:(NSDate *)date addNext:(BOOL)flag;
- (void)itemEditingCell:(QCItemEditingCell*)cell didUpdateItemName:(NSString*)name withReminder:(NSDate*)date;
- (BOOL)itemEditingCell:(QCItemEditingCell*)cell canCreateItemWithName:(NSString*)name validtionMessage:(NSString**)message;

@end
