class AddGstNoColumnInFacility < ActiveRecord::Migration
  def up
  	add_column :facilities, :gst_no, :string
  end

  def down
  	remove_column :facilities, :gst_no
  end
end
