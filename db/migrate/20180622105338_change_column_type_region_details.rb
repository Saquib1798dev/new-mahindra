class ChangeColumnTypeRegionDetails < ActiveRecord::Migration
  def up
  	if RegionDetail.columns.select{|rd| rd.name == 'pincode' }.first.type == :integer
  		change_column :region_details, :pincode, :string
  	end
  end
end
