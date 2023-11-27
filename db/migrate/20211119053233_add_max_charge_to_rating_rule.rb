class AddMaxChargeToRatingRule < ActiveRecord::Migration
  def up
    add_column :rating_rules, :max_charges, :decimal, :precision => 12, :scale => 3 unless column_exists?(:rating_rules, :max_charges)
  end

  def down
    remove_column :rating_rules, :max_charges if column_exists?(:rating_rules, :max_charges)
  end
end
