class AddIsDeliveredToLrContents < ActiveRecord::Migration
  def self.up
    add_column :lr_contents, :is_delivered, :boolean
  end

  def self.down
    remove_column :lr_contents, :is_delivered
  end
end
