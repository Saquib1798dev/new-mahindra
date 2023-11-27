class AddCompanyGroupIdToCoordinatePairs < ActiveRecord::Migration
  def up
  	add_column :coordinate_pairs, :company_group_id, :integer
  end

  def down
  	remove_column :coordinate_pairs, :company_group_id
  end
end
