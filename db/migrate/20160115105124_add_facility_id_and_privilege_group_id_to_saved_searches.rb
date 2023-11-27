class AddFacilityIdAndPrivilegeGroupIdToSavedSearches < ActiveRecord::Migration
  def change
    add_column  :saved_searches, :privilege_group_id, :integer
    add_column  :saved_searches, :facility_id, :integer 

  
    SavedSearch.where(facility_id: nil, privilege_group_id: nil).each do |ss|
      ss.update_attributes(facility_id: ss.creator.try(:facility_id), privilege_group_id: ss.creator.try(:privilege_group_id))
    end
  end
end
