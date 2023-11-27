class AddDefaultTypeOptionCheckListDeaderDetails < ActiveRecord::Migration
  def up
  	add_column :check_list_header_details, :default_type_option, :string
  	add_column :manifests, :notes, :string
  end

  def down
  	remove_column :manifests, :notes
  end
end
