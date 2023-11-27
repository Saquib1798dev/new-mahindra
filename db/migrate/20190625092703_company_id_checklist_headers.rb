class CompanyIdChecklistHeaders < ActiveRecord::Migration
  def up
  	add_column :check_list_headers,:company_id,:integer
  end

  def down
  end
end
