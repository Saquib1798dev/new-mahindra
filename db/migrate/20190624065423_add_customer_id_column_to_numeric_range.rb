class AddCustomerIdColumnToNumericRange < ActiveRecord::Migration
  def self.up
    add_column   :numeric_ranges, :customer_id , :integer
  end

  def self.down
    remove_column :numeric_ranges, :customer_id
  end
end
