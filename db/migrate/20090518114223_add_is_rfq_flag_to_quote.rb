class AddIsRfqFlagToQuote < ActiveRecord::Migration
  def self.up
    add_column :quotes, :is_rfq, :boolean
  end

  def self.down
    remove_column :quotes, :is_rfq
  end
end
