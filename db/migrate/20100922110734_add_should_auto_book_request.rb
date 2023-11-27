class AddShouldAutoBookRequest < ActiveRecord::Migration
  def self.up
    add_column :companies, :should_auto_book_requests, :boolean
  end

  def self.down
    remove_column :companies, :should_auto_book_requests
  end
end
