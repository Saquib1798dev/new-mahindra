class AddServiceItemIdToRatingRule < ActiveRecord::Migration
  def up
    add_column :rating_rules, :service_item_id, :integer unless column_exists?(:rating_rules, :service_item_id)
  end
  def down
    remove_column :rating_rules, :service_item_id if column_exists?(:rating_rules, :service_item_id)  
  end
end
