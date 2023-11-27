class AddWeightPerCftColumToProduct < ActiveRecord::Migration
    def up
    add_column :products, :weight_per_cft, :decimal  unless column_exists?(:products,:weight_per_cft)
  end

   def down
    remove_column :products, :weight_per_cft if column_exists?(:products,:weight_per_cft)
   end
end
