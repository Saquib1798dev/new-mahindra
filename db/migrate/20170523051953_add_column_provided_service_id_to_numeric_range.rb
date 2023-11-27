class AddColumnProvidedServiceIdToNumericRange < ActiveRecord::Migration
  def self.up
    add_column   :numeric_ranges, :provided_service_id , :integer
  end

  def self.down
    remove_column :numeric_ranges, :provided_service_id
  end
end
