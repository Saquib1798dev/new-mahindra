class CreateRequestLrInTrip < ActiveRecord::Migration
   def up
  	CompanyPrivilege.create(:name => "create_lr_against_trip_lr_request", :description => "Can create LR against Trip's LR", privilege_classification: "Manifests")
  end

  def down
    CompanyPrivilege.find_by_name("create_lr_against_trip_lr_request").try(:destroy)
  end
end
