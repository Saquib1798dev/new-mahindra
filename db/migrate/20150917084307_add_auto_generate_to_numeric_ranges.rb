class AddAutoGenerateToNumericRanges < ActiveRecord::Migration
  def change
    add_column :numeric_ranges, :auto_generate, :boolean, default: true
  end
end
