class StraightPrimaryUserAndFacilityAssociationsInCompanies < ActiveRecord::Migration
  def self.up
    add_column :users, :is_primary, :boolean
    add_column :facilities, :is_primary, :boolean

    Company.find(:all).each do |company|
      user = User.find(company.primary_user_id)
      user.update_attribute(:is_primary, true)
    end

    Company.find(:all).each do |company|
      facility = Facility.find(company.primary_facility_id)
      facility.update_attribute(:is_primary, true)
    end

    remove_column :companies, :primary_user_id
    remove_column :companies, :primary_facility_id
  end

  def self.down
    add_column :companies, :primary_user_id, :integer
    add_column :companies, :primary_facility_id, :integer
    remove_column :users, :is_primary
    remove_column :facilities, :is_primary
  end
end
