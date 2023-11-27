class CanEditTruckCategoryWhileProcuring < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(:name => "can_edit_truck_category_while_procure", :description => "Can edit Truck Category while procure")
  end

  def down
    CompanyPrivilege.find_by_name(:name => "can_edit_truck_category_while_procure").try(:destroy)
  end
end

