class AddQuoteIdAndStateInLrs < ActiveRecord::Migration
  def self.up
    add_column :lrs, :quote_id, :integer
    add_column :lrs, :state, :string, :limit => 20
  end

  def self.down
    remove_column :lrs, :quote_id
    remove_column :lrs, :state
  end
end
