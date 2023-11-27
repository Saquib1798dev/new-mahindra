class AddColumnSequenceNumberGroups < ActiveRecord::Migration
  def self.up    
  	add_column :ct_groups, :sequence_number, :integer
  end

  def self.down
  	remove_column :ct_groups, :sequence_number
  end
end
