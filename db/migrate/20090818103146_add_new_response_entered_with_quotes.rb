class AddNewResponseEnteredWithQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :new_response_entered, :boolean, :default => false, :null => false
  end

  def self.down
    remove_column :quotes, :new_response_entered
  end
end
