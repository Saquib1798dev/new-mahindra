class AddSavedByAttributeToQuote < ActiveRecord::Migration
  def self.up
    add_column :quotes, :saved_by_id, :integer
  end

  def self.down
    remove_column :quotes, :saved_by_id
  end
end
