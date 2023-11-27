class AutodeliveryFlagConsignmentTypeDefaultYes < ActiveRecord::Migration
  def up
  	cct = CategoryCode.find_by_reference_1("POD") 
  	cct.update_attributes!(reference_3: "Y") if cct.present?
  end

  def down
  end
end
