class MakeWeightAsFloatInQuote < ActiveRecord::Migration
  def self.up
    remove_column :quotes, :weight
    add_column :quotes, :weight, :float
  end

  def self.down
    remove_column :quotes, :weight
    add_column :quotes, :weight, :string
  end
end
