class RenameNewResponseEnteredInQuotes < ActiveRecord::Migration
  def self.up
    rename_column :quotes, :new_response_entered, :new_response_entered_flag
  end

  def self.down
    rename_column :quotes, :new_response_entered_flag, :new_response_entered
  end
end
