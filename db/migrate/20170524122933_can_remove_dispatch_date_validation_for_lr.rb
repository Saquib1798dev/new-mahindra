class CanRemoveDispatchDateValidationForLr < ActiveRecord::Migration
    def up
  	CompanyPrivilege.create(:name => "skip_dispatch_date_validation", :description => "Skip Dispatch date validation for Delivery", privilege_classification: "Consignments")
  end

  def down
    CompanyPrivilege.find_by_name("skip_dispatch_date_validation").try(:destroy)
  end
end
