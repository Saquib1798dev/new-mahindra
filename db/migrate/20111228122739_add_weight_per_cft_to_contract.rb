class AddWeightPerCftToContract < ActiveRecord::Migration
  def self.up
    add_column :contracts, :weight_per_cft, :float
  end

  def self.down
    remove_column :contracts, :weight_per_cft
  end
end
