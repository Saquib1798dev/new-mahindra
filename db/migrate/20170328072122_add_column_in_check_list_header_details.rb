class AddColumnInCheckListHeaderDetails < ActiveRecord::Migration
  def self.up
	add_column :check_list_header_details, :type_option, :string
  end

  def self.down
  	remove_column :check_list_header_details, :type_option
  end
end
