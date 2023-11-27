class AddOcityIdAndDcityIdToQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :o_city_id, :integer
    add_column :quotes, :d_city_id, :integer
  end

  def self.down
    remove_column :quotes, :o_city_id
    remove_column :quotes, :d_city_id
  end
end
