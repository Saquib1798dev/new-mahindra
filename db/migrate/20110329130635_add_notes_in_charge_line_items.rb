class AddNotesInChargeLineItems < ActiveRecord::Migration
  def self.up
    add_column :charge_line_items, :notes, :string
  end

  def self.down
    remove_column :charge_line_items, :notes
  end
end
