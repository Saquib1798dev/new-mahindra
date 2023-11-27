class AddIsSubmittedFlagToQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :is_submitted, :boolean, :default => false
  end

  def self.down
    remove_column :quotes, :is_submitted
  end
end
