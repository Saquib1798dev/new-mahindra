class AddSequenceNumberInChargeLineItems < ActiveRecord::Migration
  def self.up
    add_column :charge_line_items, :sequence_number, :integer
  end

  def self.down
    remove_column :charge_line_items, :sequence_number
  end
end
