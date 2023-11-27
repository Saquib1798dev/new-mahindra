class AddDistanceInQuotesTable < ActiveRecord::Migration
  def self.up
    add_column :quotes, :distance, :integer
  end

  def self.down
    remove_column :quotes, :distance
  end
end
