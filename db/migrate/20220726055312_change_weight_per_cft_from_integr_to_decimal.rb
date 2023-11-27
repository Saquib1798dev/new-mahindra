class ChangeWeightPerCftFromIntegrToDecimal < ActiveRecord::Migration
  def self.up
    change_column :products, :weight_per_cft, :decimal, :precision => 12, :scale => 3
  end

  def self.down
    change_column :products, :weight_per_cft, :decimal
  end
end
