class AddWeightToQuotesTable < ActiveRecord::Migration
  def self.up
    add_column :quotes, :weight, :string
    add_column :quotes, :weight_measure, :string, :limit => "10"
  end

  def self.down
    remove_column :quotes, :weight
    remove_column :quotes, :weight_measure
  end
end
