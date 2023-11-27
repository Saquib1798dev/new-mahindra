class AddCompanyIdChecklistHeader < ActiveRecord::Migration
  def up
  	add_column :check_list_headers,:is_default,:boolean
  end

  def down
  end
end
